#!/bin/bash
# Esculpe tudo, grava as malhas e fotografa. Uso: refaz_bonecos.sh C:/pasta/das/fotos
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
for q in esqueleto cavaleiro coveiro rei cao corvo heroi; do node testes/esculpe.js $q | grep -a AVISO & done; wait
timeout 90 $G --headless --path . -s res://testes/faz_bonecos.gd 2>&1 | grep -aE "BONECOS|ERR"
timeout 60 $G --path . --position 6000,6000 -s res://testes/poses.gd -- "$1" 2>&1 | grep -aE "POSES|ERROR|at:" | head -20
