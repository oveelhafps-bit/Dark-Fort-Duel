#!/bin/bash
# Uso: roda_fotos.sh C:/pasta/das/fotos
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
timeout 120 $G --headless --path . --import 2>&1 | grep -iE "error|warn" | grep -v debugger | head
timeout 240 $G --path . --position 6000,6000 --resolution 1280x720 --disable-vsync -s res://testes/fotos.gd -- "$1" > "$1/log.txt" 2>&1
grep -aE "^(certo|ERRO|TELA|quadro)" "$1/log.txt"
grep -a -A2 -E "ERROR|WARNING" "$1/log.txt" | sort | uniq -c | sort -rn | head -20
