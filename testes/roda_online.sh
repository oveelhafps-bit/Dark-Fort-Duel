#!/bin/bash
# Testa o online inteiro neste PC, sem internet. Uso: roda_online.sh C:/pasta/das/fotos [porta] [online_guerra]
cd "$(dirname "$0")/.."
P=${2:-8791}
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
node servidor/teste.js 2>&1 | grep -v -i warning
node servidor/local.js $P rapido > "$1/servidor.txt" 2>&1 &
S=$!
trap "kill $S" EXIT
nice -n 19 timeout 170 $G --audio-driver Dummy --path . --position 6000,6000 --resolution 1280x720 --disable-vsync -s res://testes/${3:-online}.gd -- "$1" http://127.0.0.1:$P > "$1/online.txt" 2>&1
grep -aE "^(certo|ERRO|FALHA|TELA|ONLINE|fim:)|SCRIPT ERROR|res://(jogo|regras|testes)" "$1/online.txt"
grep -i error "$1/servidor.txt"
