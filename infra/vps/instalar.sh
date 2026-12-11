#!/usr/bin/env bash
# Backup de hora em hora do CPE – Sistema MR na VPS (cenário econômico da blindagem, aprovado em 11/12/2026).
# Rodar UMA vez como root:   bash instalar.sh
# - cria o usuário de sistema mrbkp (sem login) e a pasta /var/backups/mr (só root e mrbkp);
# - instala o cliente PostgreSQL 17 e o GnuPG (gratuitos);
# - gera um token próprio desta VPS e MOSTRA na tela para o Renato colar no Supabase (MR_VPS_BACKUP_TOKEN);
# - agenda: cópia a cada hora (minuto 23) e limpeza do que tiver mais de 48 h (cópias horárias) / 5 semanas (semanais);
# - faz o diagnóstico da VPS para o estudo da réplica contínua (IPv6 até o banco, CPU, memória, disco).
# Não mexe em nenhum outro serviço da VPS (robôs do MR e da RF continuam como estão).
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Rode como root (sudo bash instalar.sh)"; exit 1; }
BASE=/opt/mr-backup; DADOS=/var/backups/mr; REF=btbxqbozmrbbhjjpajbv
echo "== 1/5 Pacotes"
if ! command -v pg_dump >/dev/null || ! pg_dump --version | grep -q " 17\."; then
  install -d /usr/share/postgresql-common/pgdg
  curl -fsSL -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc https://www.postgresql.org/media/keys/ACCC4CF8.asc
  . /etc/os-release
  echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://apt.postgresql.org/pub/repos/apt ${VERSION_CODENAME}-pgdg main" > /etc/apt/sources.list.d/pgdg.list
  apt-get update -qq
fi
apt-get install -y -qq postgresql-client-17 gnupg curl jq e2fsprogs >/dev/null
echo "== 2/5 Usuário e pastas"
id mrbkp >/dev/null 2>&1 || useradd --system --home "$BASE" --shell /usr/sbin/nologin mrbkp
install -d -o root -g mrbkp -m 0750 "$BASE"
install -d -o mrbkp -g mrbkp -m 0700 "$DADOS" "$DADOS/hora" "$DADOS/semana"
echo "== 3/5 Token desta VPS"
if [ ! -f "$BASE/.env" ]; then
  TOKEN=$(openssl rand -hex 32)
  printf 'MR_API=https://%s.supabase.co/functions/v1/mr-backup\nMR_VPS_TOKEN=%s\n' "$REF" "$TOKEN" > "$BASE/.env"
  chown root:mrbkp "$BASE/.env"; chmod 0640 "$BASE/.env"
else TOKEN=$(grep MR_VPS_TOKEN "$BASE/.env" | cut -d= -f2); fi
install -o root -g mrbkp -m 0750 "$(dirname "$0")/backup-hora.sh" "$BASE/backup-hora.sh"
install -o root -g root -m 0750 "$(dirname "$0")/limpeza.sh" "$BASE/limpeza.sh"
echo "== 4/5 Agendamento (systemd)"
cat > /etc/systemd/system/mr-backup-hora.service <<EOF
[Unit]
Description=Backup de hora em hora do Sistema MR (criptografado)
After=network-online.target
[Service]
Type=oneshot
User=mrbkp
Group=mrbkp
EnvironmentFile=$BASE/.env
ExecStart=$BASE/backup-hora.sh
ExecStartPost=+/bin/sh -c 'for f in $DADOS/hora/*.dump.gpg $DADOS/semana/*.dump.gpg; do [ -f "\$f" ] && chattr +i "\$f"; done; true'
Nice=19
IOSchedulingClass=idle
CPUQuota=50%
MemoryMax=600M
TimeoutStartSec=50min
NoNewPrivileges=yes
ProtectSystem=strict
ReadWritePaths=$DADOS
PrivateTmp=yes
EOF
cat > /etc/systemd/system/mr-backup-hora.timer <<EOF
[Unit]
Description=Backup do Sistema MR a cada hora (minuto 23)
[Timer]
OnCalendar=*-*-* *:23:00
Persistent=true
[Install]
WantedBy=timers.target
EOF
cat > /etc/systemd/system/mr-backup-limpeza.service <<EOF
[Unit]
Description=Limpeza das cópias antigas do Sistema MR (horárias > 48 h, semanais > 5 semanas)
[Service]
Type=oneshot
ExecStart=$BASE/limpeza.sh
EOF
cat > /etc/systemd/system/mr-backup-limpeza.timer <<EOF
[Unit]
Description=Limpeza diária das cópias do Sistema MR
[Timer]
OnCalendar=*-*-* 05:41:00
Persistent=true
[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload
systemctl enable --now mr-backup-hora.timer mr-backup-limpeza.timer >/dev/null
echo "== 5/5 Diagnóstico da VPS (para o estudo da réplica contínua)"
{
  echo "data: $(date -Is)"; echo "cpu: $(nproc) núcleos"; free -m | awk '/Mem:/{print "memoria_mb_total: "$2"  livre: "$7}'
  df -h / | awk 'NR==2{print "disco: "$2" total, "$4" livre ("$5" usado)"}'
  echo -n "ipv6_da_vps: "; ip -6 addr show scope global | grep -q inet6 && echo "sim" || echo "NAO"
  V6=$(getent ahostsv6 db.$REF.supabase.co | awk 'NR==1{print $1}')
  echo -n "conexao_direta_ipv6_ao_banco (porta 5432): "
  if [ -n "$V6" ] && timeout 6 bash -c "cat < /dev/null > /dev/tcp/$V6/5432" 2>/dev/null; then echo "OK"; else echo "NAO"; fi
  echo "servicos: $(systemctl list-units --type=service --state=running --no-legend | awk '{print $1}' | grep -E 'vini|mr-|rf-|ravi|estudio|navegador' | tr '\n' ' ')"
} | tee "$BASE/diagnostico.txt"
echo
echo "================================================================================"
echo " PRONTO. Falta 1 passo: copie a linha abaixo e cole no Supabase quando o Claude"
echo " pedir o segredo MR_VPS_BACKUP_TOKEN (é a senha desta VPS para o backup)."
echo
echo "   $TOKEN"
echo
echo " Depois, mande ao Claude uma foto ou cópia do DIAGNÓSTICO acima (não tem senha)."
echo "================================================================================"
