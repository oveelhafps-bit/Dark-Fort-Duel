#!/bin/bash
# Espera o GitHub publicar o último envio (no máximo 12 min) e diz o resultado.
cd "$(dirname "$0")/.."
H=$(git rev-parse HEAD); U="https://api.github.com/repos/oveelhafps-bit/Dark-Fort-Duel/actions/runs?head_sha=$H"
for i in $(seq 1 36); do
  R=$(curl -s "$U" | grep -m1 '"conclusion"')
  case "$R" in *success*|*failure*|*cancelled*) break;; esac
  sleep 20
done
echo "resultado: $R ($H)"
curl -sI https://oveelhafps-bit.github.io/Dark-Fort-Duel/index.pck | grep -iE "HTTP|last-mod|content-length"
