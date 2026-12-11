#!/usr/bin/env bash
# Limpeza das cópias do Sistema MR (roda como root, 1x por dia). Só ela pode apagar (os arquivos são imutáveis).
# Horárias: mantém 48 h. Semanais completas: mantém 5 semanas. Restos ".parcial" de rodada interrompida: apaga após 2 h.
set -euo pipefail
D=/var/backups/mr
apaga(){ chattr -i "$1" 2>/dev/null || true; rm -f -- "$1"; }
find "$D/hora" -name '*.dump.gpg' -mmin +2880 -print0 | while IFS= read -r -d '' f; do apaga "$f"; done
find "$D/semana" -name '*.dump.gpg' -mtime +35 -print0 | while IFS= read -r -d '' f; do apaga "$f"; done
find "$D" -name '*.parcial' -mmin +120 -print0 | while IFS= read -r -d '' f; do apaga "$f"; done
