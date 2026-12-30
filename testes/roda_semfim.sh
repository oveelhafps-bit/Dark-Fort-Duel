#!/bin/bash
# Mede o Sem Fim, a Torre ou o Desafio. Uso: roda_semfim.sh [forja] [pessoas por mapa] [semfim|torre|desafio] [mapas ou dias]. Mostra em que onda acaba e a maior perda de chama numa onda só.
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
for m in ${4:-0 1 2 3 4 5 7}; do for q in medio bom; do timeout 110 $G --headless --path . -s res://testes/semfim.gd -- $q $m ${2:-3} ${1:-25} ${3:-semfim} 2>&1 | grep -aE "^L |ERROR" & done; done |
awk '/ERROR/{print;next}{q=$2; o=$6; split($0,p,"|"); n=split(p[2],w," "); ant=-1; pior=0; for(i=1;i<=n;i++){split(w[i],x,":"); if(ant>=0&&ant-x[2]>pior){pior=ant-x[2]} ant=x[2]} l[q]=l[q]" "o"(-"pior")"; s[q]+=o; c[q]++}
END{for(q in l) printf "%s: média %.1f | onda final (maior perda) %s\n",q,s[q]/c[q],l[q]}'
wait
