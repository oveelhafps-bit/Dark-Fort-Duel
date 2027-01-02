#!/bin/bash
# Vitórias de gente mediana com N níveis só nos itens velhos, só nos novos ou em todos. Uso: roda_forja.sh [pessoas] [reis] ["jeito:níveis ..."]
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
J=${3:-velha:20 nova:20 tudo:20 velha:60 nova:60 tudo:60 velha:90 nova:90 tudo:180}
export G P=${1:-9} R=${2:-8,10,20}
for j in $J; do for k in 0 1; do echo "$j $k"; done; done | xargs -P 14 -I{} bash -c 'set -- {}; nice -n 19 timeout 280 $G --headless --path . -s res://testes/forja_mede.gd -- medio $2 ${1%%:*} ${1##*:} $P $R 2>&1 | grep -aE "^L |SCRIPT ERROR"' | awk '/^L /{k=$2":"$3; j[k]; n[$4]; c[k,$4]++; v[k,$4]+=$5; next}{print} END{for(k in j){l=sprintf("%-14s",k); for(r in n) l=l sprintf("  rei %s: %3d%%",r,100*v[k,r]/c[k,r]); print l}}' | sort
