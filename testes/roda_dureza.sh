#!/bin/bash
# Quanto cada rei é vencido de primeira por gente mediana, em várias durezas. Uso: roda_dureza.sh [pessoas por processo] [durezas com vírgula] [primeiro duelo, 1 ou 11]
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
D=${3:-1}
for n in $(seq $D $((D + 9))); do for k in 0 1; do
	timeout 280 $G --headless --path . -s res://testes/acha_dureza.gd -- $n $k ${2:-1.0,1.3,1.6,2.0,2.4} ${1:-9} 2>&1 | grep -aE "^L |SCRIPT ERROR|res://" &
done; done | awk '/^L /{k=$2" "$3; if(!($3 in o)){o[$3]=1; d[++m]=$3} c[k]++; v[k]+=$4; s[k]+=$5; next}{print}
END{n=asort(d); for(i='$D';i<'$D'+10;i++){l=sprintf("%2d:",i); for(j=1;j<=n;j++){k=i" "d[j]; l=l sprintf("  x%s %3d%%",d[j],100*v[k]/c[k])} print l}}'
wait
