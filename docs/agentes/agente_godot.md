# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** Sistema de Pity SSR e Upgrade de Duplicatas implementado.

## O que foi feito
1. **Níveis e Pity (`res://scripts/autoload/game_manager.gd`)**:
   - Adicionados `car_levels`, `pilot_levels`, `car_pity`, `pilot_pity` e `PITY_MAX = 15`, todos persistidos via `SaveSystem`.
   - Duplicatas no Gacha agora sobem o nível do carro/piloto (`+1`) e concedem `+25` fichas de bônus.
   - Ajustados custos do Gacha para `1x (150)` e `10x (1500)`, taxas para `R (70%)`, `SR (29%)`, `SSR (1%)`, e fichas iniciais/debug para `3000` (permitindo testar 20 pulls seguidos com `PITY_MAX = 15`).
2. **Bônus de Nível em Corrida (`res://scripts/toy_car.gd`, `res://scripts/test_track.gd`)**:
   - `apply_loadout(new_car, new_pilot, car_lvl, pilot_lvl)` aplica `+5%` por nível acima de 1 nos atributos do carro e na eficácia da passiva do piloto.
3. **UI da Garagem e Invocação (`res://scenes/garage_menu.tscn`, `res://scripts/garage_menu.gd`)**:
   - Exibe `Lv.X` na lista e detalhes de carros e pilotos.
   - Exibe `Pity SSR: X / 15` na aba `Invocacao` e o novo nível no pop-up de resultados.

## Próximo passo imediato
- Testar no editor Godot 4 o upgrade de duplicatas, o disparo do Pity SSR em 15 giros e a persistência após reiniciar.
