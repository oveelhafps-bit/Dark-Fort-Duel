#!/bin/bash
# Mede a dificuldade da escada. Uso: roda_carreira.sh [pessoas por processo] [quantos duelos] [duelo em que o rival começa a ter relíquias; -1: ninguém tem]
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
P=${1:-4}; N=${2:-10}
for q in novato medio bom; do for k in 0 1 2 3 4 5; do
	timeout 280 $G --headless --path . -s res://testes/carreira.gd -- $q $N $((k * 1000)) $P $3 2>&1 | grep -aE "^L |SCRIPT ERROR|res://" &
done; done | awk '/^L /{k=$2" "$3; c[k]++; v[k]+=$4; p[k]+=$5; t[k]+=$6; h[k]+=$7; f[k]+=$8; s[k]+=$9; if($3>m)m=$3; next}{print}
END{split("novato medio bom",q," "); for(i=1;i<=3;i++){print q[i]": duelo | de primeira | partidas | travou | chama | forja | duração (pessoas)";
for(n=1;n<=m;n++){k=q[i]" "n; if(c[k]) printf "%4d | %3d%% | %4.1f | %3d%% | %4.1f | %4.1f | %3d s (%d)\n",n,100*p[k]/c[k],v[k]/c[k],100*t[k]/c[k],h[k]/c[k],f[k]/c[k],s[k]/c[k],c[k]}}}'
wait
