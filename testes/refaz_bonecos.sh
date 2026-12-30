#!/bin/bash
# Esculpe tudo, grava as malhas e fotografa. Uso: refaz_bonecos.sh C:/pasta/das/fotos
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
for q in esqueleto cavaleiro coveiro rei cao corvo heroi inchado fantasma bruxa dragao armas1 armas2 armas3; do node testes/esculpe.js $q | grep -a AVISO & done; wait
T=$(for t in arqueiros braseiro sino balista obelisco caldeirao; do for n in 0 1 2; do echo $t$n; done; done)
echo $T forte0 forte1 forte2 circulo seca lapide0 lapide1 lapide2 cruz0 cruz1 pedra0 pedra1 pedra2 | tr " " "\n" | xargs -P 6 -I{} node testes/esculpe.js {} | grep -a AVISO
timeout 60 $G --headless --path . -s res://testes/faz_plantas.gd 2>&1 | grep -a ERR
timeout 90 $G --headless --path . -s res://testes/faz_bonecos.gd 2>&1 | grep -aE "BONECOS|ERR"
timeout 60 $G --path . --position 6000,6000 -s res://testes/poses.gd -- "$1" 2>&1 | grep -aE "POSES|ERROR|at:" | head -20
timeout 60 $G --path . --position 6000,6000 -s res://testes/torres.gd -- "$1" 2>&1 | grep -aE "TORRES|ERROR|at:" | head -20
