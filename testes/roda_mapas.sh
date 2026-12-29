#!/bin/bash
# Fotos dos quatro mapas ao mesmo tempo. Uso: roda_mapas.sh C:/pasta [1 2 3 4]
cd "$(dirname "$0")/.."
G=/c/Godot/Godot_v4.8-stable_win64_console.exe
P=$1; shift
timeout 100 $G --headless --path . --import 2>&1 | grep -iE "error" | grep -v debugger | head
for n in ${@:-1 2 3 4}; do
	timeout 90 $G --path . --position 6000,6000 --resolution 1280x720 --disable-vsync -s res://testes/mapas.gd -- "$P" $n > "$P/m$n.txt" 2>&1 &
done
wait
grep -ahE "^(mapa|trocar)|ERROR|error" "$P"/m[0-9]*.txt | sort | uniq -c
