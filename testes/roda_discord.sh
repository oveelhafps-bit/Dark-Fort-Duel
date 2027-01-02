#!/bin/bash
# Testa o módulo do Discord com um Discord de mentira. Uso: bash testes/roda_discord.sh (~20 s, só Windows)
cd "$(dirname "$0")/.."
G=${GODOT:-/c/Godot/Godot_v4.8-stable_win64_console.exe}
node testes/discord_falso.js & P=$!
sleep 1
timeout 40 "$G" --headless --path . -s res://testes/discord.gd 2>&1 | grep -aE "FALHA|SCRIPT|DISCORD:|ERROR" -A2
wait $P
