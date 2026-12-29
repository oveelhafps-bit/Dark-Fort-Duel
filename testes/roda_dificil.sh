#!/bin/bash
# Mede o modo Difícil. Uso: roda_dificil.sh [níveis de forja a mais] [pessoas por processo] [normal: mede os mesmos duelos no normal]
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
for q in novato medio bom; do for k in 0 1 2 3; do
	timeout 200 $G --headless --path . -s res://testes/dificil.gd -- $q $k ${1:-0} ${2:-5} $3 2>&1 | grep -aE "^L |SCRIPT ERROR|res://" &
done; done | awk '/^L /{k=$2" "$3; c[k]++; v[k]+=$4; h[k]+=$5; s[k]+=$6; next}{print}
END{split("novato medio bom",q," "); for(n=1;n<=10;n++){l=n":"; for(i=1;i<=3;i++){k=q[i]" "n; if(c[k]) l=l sprintf("  %s %3d%% chama %4.1f",q[i],100*v[k]/c[k],h[k]/c[k])} print l}}'
wait
