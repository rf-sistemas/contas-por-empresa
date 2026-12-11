#!/usr/bin/env bash
# Cópia de hora em hora do banco do Sistema MR (roda como mrbkp, agendado pelo systemd).
# Proteções de desempenho do banco em produção:
#  - 1 conexão só, pelo pooler, com prioridade mínima de CPU e disco nesta VPS;
#  - pula a rodada se o banco estiver com muitas consultas ativas (pico de atendimento);
#  - na cópia de hora em hora ficam de fora só os DADOS das tabelas históricas que quase não mudam
#    (cópias do Smart, smart_*, histórico importado idad_historico) e da auditoria (cpe_auditoria):
#    elas vão inteiras na cópia semanal desta VPS (domingo 04h23) e na diária do GitHub;
#  - mede quanto o banco demorou para responder antes e durante a cópia (evidência de impacto).
# Cada arquivo sai criptografado (AES-256) e fica IMUTÁVEL (chattr +i, aplicado pelo systemd como root): nem o próprio serviço apaga; só a limpeza (root).
set -euo pipefail
umask 077
API="$MR_API"; TK="$MR_VPS_TOKEN"; D=/var/backups/mr
ini=$(date +%s); quando=$(date -u +%Y-%m-%d_%H%M)
export GNUPGHOME=$(mktemp -d)
HDR=$(mktemp); printf 'x-backup-vps: %s\nContent-Type: application/json\n' "$TK" > "$HDR"   # token fora da linha de comando (não aparece no ps)
json(){ curl -fsS -m 60 -X POST "$API" -H @"$HDR" -d "$1"; }
# conecta sem senha na linha de comando: a URL vira variáveis de ambiente (só o próprio usuário lê)
usa_url(){ local re='^postgresql://([^:]+):([^@]+)@([^:/]+):([0-9]+)/([^?]+)'; [[ "$1" =~ $re ]] || return 1
  export PGUSER="${BASH_REMATCH[1]}" PGPASSWORD="${BASH_REMATCH[2]}" PGHOST="${BASH_REMATCH[3]}" PGPORT="${BASH_REMATCH[4]}" PGDATABASE="${BASH_REMATCH[5]}" PGSSLMODE=require PGCONNECT_TIMEOUT=20; }
cred=$(json '{"acao":"credenciais"}')
SENHA=$(echo "$cred" | jq -r .senha); mapfile -t URLS < <(echo "$cred" | jq -r '.db_urls[]')
OK=""; for u in "${URLS[@]}"; do usa_url "$u" && psql -Atqc "select 1" >/dev/null 2>&1 && { OK=1; break; }; done
[ -n "$OK" ] || { json '{"acao":"registrar","etapa":"vps-falha","ok":false,"resumo":{"erro":"não conectou no banco"}}' >/dev/null; exit 1; }
lat(){ local t0=$(date +%s%N); psql -Atqc "select count(*) from public.agenda where data = current_date" >/dev/null; echo $(( ($(date +%s%N)-t0)/1000000 )); }
ativos=$(psql -Atqc "select count(*) from pg_stat_activity where state='active' and backend_type='client backend'")
semana=$([ "$(date +%u%H)" = "704" ] && echo 1 || echo 0)
if [ "$ativos" -gt 20 ] && [ "$semana" = 0 ]; then
  json "{\"acao\":\"registrar\",\"etapa\":\"vps-pulou\",\"ok\":true,\"resumo\":{\"motivo\":\"banco ocupado\",\"consultas_ativas\":$ativos}}" >/dev/null; exit 0
fi
antes=$(lat)
destino="$D/hora/$quando.dump.gpg"; EXC=(--exclude-table-data='public.smart_*' --exclude-table-data=public.idad_historico --exclude-table-data=public.cpe_auditoria)
[ "$semana" = 1 ] && { destino="$D/semana/$quando.completo.dump.gpg"; EXC=(); }
( pg_dump -Fc -Z 6 -n public -n auth -n storage -n supabase_migrations "${EXC[@]}" --no-subscriptions --no-publications \
  | gpg --batch --yes --pinentry-mode loopback --passphrase-fd 3 --symmetric --cipher-algo AES256 --s2k-digest-algo SHA512 -o "$destino.parcial" ) 3<<<"$SENHA" &
pid=$!; sleep 20; durante=$(lat || echo -1); wait $pid
mv "$destino.parcial" "$destino"; sha=$(sha256sum "$destino" | cut -d' ' -f1); tam=$(stat -c%s "$destino")
fim=$(date +%s)
json "{\"acao\":\"registrar\",\"etapa\":\"vps-$([ "$semana" = 1 ] && echo semana || echo hora)\",\"ok\":true,\"resumo\":{\"arquivo\":\"$(basename "$destino")\",\"bytes\":$tam,\"sha256\":\"$sha\",\"segundos\":$((fim-ini)),\"consultas_ativas\":$ativos,\"latencia_ms_antes\":$antes,\"latencia_ms_durante\":$durante}}" >/dev/null
echo "ok $(basename "$destino") $tam bytes em $((fim-ini)) s · banco: ${antes} ms antes, ${durante} ms durante"
