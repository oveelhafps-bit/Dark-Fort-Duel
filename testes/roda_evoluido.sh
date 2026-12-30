#!/bin/bash
# O mesmo rei contra quem evoluiu menos (-8), o esperado (0) e bem mais (12, 30) que o comum. Uso: roda_evoluido.sh [pessoas por processo]
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
for q in medio bom; do for m in -8 0 12 30; do for k in 0 1 2; do
	timeout 200 $G --headless --path . -s res://testes/evoluido.gd -- $q $k $m ${1:-8} 2>&1 | grep -aE "^L |SCRIPT ERROR|res://" &
done; done; done | awk '/^L /{k=$2" "$3" "$4; c[k]++; v[k]+=$5; next}{print}
END{split("medio bom",q," "); split("-8 0 12 30",m," "); split("3 6 8 10",d," "); for(i=1;i<=2;i++) for(j=1;j<=4;j++){l=q[i]" rei "d[j]":"; for(x=1;x<=4;x++){k=q[i]" "d[j]" "m[x]; if(c[k]) l=l sprintf("  %+d: %3d%%",m[x],100*v[k]/c[k])} print l}}'
wait
