# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** Corrigido fluxo de seleção, equipamento na Garagem e carregamento do combo na pista.

## O que foi feito
1. **`res://scripts/toy_car.gd` e `res://scripts/test_track.gd`**:
   - Adicionado `apply_loadout(new_car: CarData, new_pilot: PilotData)` em `ToyCar` para aplicar atributos, cores, arma 3D e passiva do piloto de forma limpa sem duplicar multiplicadores.
   - `test_track.gd` chama `player_car.apply_loadout(GameManager.equipped_car, GameManager.equipped_pilot)` no `_ready()`.
2. **`res://scenes/garage_menu.tscn` e `res://scripts/garage_menu.gd`**:
   - Botões `EQUIPAR` / `EQUIPADO` / `BLOQUEADO` nas abas `Garagem` e `Pilotos` salvam imediatamente em `GameManager` e atualizam o pedestal 3D.
   - Adicionado `EquippedSummaryLabel` fixo na barra inferior exibindo `Carro Equipado: X | Piloto Equipado: Y`.

## Próximo passo imediato
- Testar no editor Godot 4: desbloquear carro/piloto no Gacha, clicar em `EQUIPAR`, confirmar o resumo fixo e iniciar a corrida verificando o combo equipado na pista.
