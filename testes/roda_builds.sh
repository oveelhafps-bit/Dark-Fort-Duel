#!/bin/bash
# Compara Builds no Sem Fim. Uso: roda_builds.sh arma|selo|torres [partidas de cada, até 21]
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
for q in medio bom; do for s in $(seq 0 $((${2:-10} - 1))); do
	timeout 280 $G --headless --path . -s res://testes/builds.gd -- $1 $s $q 2>&1 | grep -aE "^L |SCRIPT ERROR|Parse|res://" &
done; done | awk '/^L /{k=$2; if(!(k in o)){o[k]=++n;nome[n]=k} c[k" "$3]++; v[k" "$3]+=$4; next}{print}
END{for(i=1;i<=n;i++){k=nome[i]; printf "%-26s medio %.1f  bom %.1f\n",k,v[k" medio"]/c[k" medio"],v[k" bom"]/c[k" bom"]}}'
wait
