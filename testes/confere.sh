#!/bin/bash
# Só confere se os programas do jogo abrem (uns 5 segundos). Falha se achar erro: rode antes dos testes de tela.
cd "$(dirname "$0")/.."
R=$(for f in regras/guerra.gd regras/semfim.gd regras/torre.gd regras/desafio.gd jogo/partida3d.gd jogo/progresso.gd jogo/ficha.gd jogo/atualiza.gd jogo/principal.gd testes/fotos.gd testes/telas.gd testes/fotos_caminhos.gd testes/fotos_modos.gd testes/seguidas.gd testes/macaco.gd testes/pente.gd testes/custo.gd testes/regras_novas.gd testes/evoluido.gd testes/acha_dureza.gd testes/torre_mede.gd testes/fotos_armas.gd testes/semfim.gd testes/fotos_novas.gd testes/online_guerra.gd testes/online.gd testes/crescente.gd testes/carreira.gd testes/builds.gd; do
	timeout 40 /c/Godot/Godot_v4.8-stable_win64_console.exe --headless --path . --check-only -s res://$f 2>&1 | grep -aE "Parse Error|at: GDScript" &
done; wait)
[ -z "$R" ] && echo CONFERIDO || { echo "$R"; exit 1; }
