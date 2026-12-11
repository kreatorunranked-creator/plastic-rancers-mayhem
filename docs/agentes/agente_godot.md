# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** Sistema modular de Pilotos, Passivas e Banner de Pilotos implementado.

## O que foi feito
1. **Ficha de Dados (`res://scripts/resources/pilot_data.gd`)**:
   - Criada a classe `PilotData` (`Resource`) com `pilot_name`, `rarity`, `helmet_color`, `visor_color`, `passive_name`, `passive_description` e `passive_type` (`FAST_DRIFT`, `FAST_RELOAD`, `APEX_OVERDRIVE`).
   - Criados 3 recursos em `res://resources/pilots/`: `rookie_brick.tres` (R), `captain_nitro.tres` (SR) e `commander_apex.tres` (SSR).
2. **Integração no Carrinho (`res://scripts/toy_car.gd`, `res://scripts/weapon_controller.gd`, `res://scripts/test_track.gd`)**:
   - `ToyCar` aplica `pilot_data` nas cores do `PilotSocket` (`Head` e `Torso`) e ativa a passiva correspondente (`+25%` drift charge, `-30%` cooldown da arma, ou `+15%` velocidade máxima e `-50%` knockback/stun).
3. **Estado Global (`res://scripts/autoload/game_manager.gd`)**:
   - Adicionados `all_pilots`, `unlocked_pilots` (iniciando com `Rookie Brick`), `equipped_pilot` e `pull_pilot_gacha(amount)` (70% R, 25% SR, 5% SSR, +50 fichas por duplicata).
4. **Garagem & Gacha (`res://scenes/garage_menu.tscn`, `res://scripts/garage_menu.gd`)**:
   - Aba `Pilotos` ativada com listagem, descrição da passiva e botão `Equipar` atualizando o piloto no pedestal 3D.
   - Aba `Invocacao` com seletor entre `Banner Carros` e `Banner Pilotos`.
- Corrigida a tipagem de `_get_rarity_name(rarity: int)` e `_get_rarity_color(rarity: int)` em `garage_menu.gd` para aceitar tanto `CarData.Rarity` quanto `PilotData.Rarity`.

## Próximo passo imediato
- Testar no editor Godot 4 a invocação de pilotos, troca de piloto no pedestal 3D e os efeitos das passivas em corrida.
