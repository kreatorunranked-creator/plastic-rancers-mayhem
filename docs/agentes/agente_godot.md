# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** Sistema de persistência local (`SaveSystem`) em JSON implementado.

## O que foi feito
1. **Persistência (`res://scripts/autoload/save_system.gd`)**:
   - Registrado como Autoload `SaveSystem` antes de `GameManager` em `project.godot`.
   - Salva, carrega e apaga `user://savegame.json` com `coins`, `unlocked_car_ids`, `equipped_car_id`, `unlocked_pilot_ids` e `equipped_pilot_id`.
2. **Integração (`res://scripts/autoload/game_manager.gd`)**:
   - Carrega o save automaticamente no `_ready()`.
   - Salva automaticamente após giros de Gacha (carros e pilotos), troca de item equipado e recompensa de fichas ao fim da corrida.
   - Adicionado `reset_progress()` para restaurar o estado inicial (usando `.clear()` e `.append()` para manter a tipagem estrita de `Array[CarData]` e `Array[PilotData]`).
3. **Botão de Reset (`res://scenes/garage_menu.tscn`, `res://scripts/garage_menu.gd`)**:
   - Adicionado botão `Resetar Save` na barra superior da Garagem, atualizando toda a interface na hora.

## Próximo passo imediato
- Testar no editor Godot 4: desbloquear itens, equipar, fechar e reabrir o jogo para confirmar o carregamento automático, e testar o botão `Resetar Save`.
