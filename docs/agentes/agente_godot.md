# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** Protótipo inicial jogável criado.

## O que foi feito
1. `.gitignore` atualizado na raiz ignorando `.godot/` e `*.import`.
2. Criada a cena `res://scenes/toy_car.tscn` com `res://scripts/toy_car.gd` (`CharacterBody3D` arcade):
   - Aceleração, ré, esterçamento responsivo e gravidade.
   - Sistema de drift (segurando `Space`/`Shift` em curva) que carrega um mini-turbo ao soltar.
   - `PilotSocket` (`Node3D`) no banco do motorista com bonequinho blocado provisório que inclina nas curvas.
   - Câmera `SpringArm3D` + `Camera3D` seguindo o carrinho.
3. Criada a cena `res://scenes/test_track.tscn` com `res://scripts/test_track.gd` e `res://scripts/checkpoint.gd`:
   - Piso plano, paredes delimitadoras estilo blocos/livros, ilha central, uma rampa e 3 checkpoints de volta (`Area3D`).
4. Criada a HUD minimalista (`res://scenes/hud.tscn` e `res://scripts/hud.gd`) em tema escuro flat com velocímetro, contador de voltas e barra de carga do drift.
5. `res://scenes/test_track.tscn` configurada como cena principal em `project.godot`.

## Próximo passo imediato
- Abrir o projeto no editor Godot 4 e testar a dirigibilidade, o drift/mini-turbo e a contagem de voltas na pista `test_track.tscn`.
