# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** `second_track.tscn`: rampa reorientada (subida no sentido da corrida, base flush com o piso) e `MovingGate` agora com vaivém **lateral** (eixo X) por Tween, com folga garantida para a IA.

## O que foi feito

### 1. Rampa no sentido certo (`Ramp`)
- Bug: a `Transform3D` da rampa estava com a basis transposta, então ela subia para `+X`, contra o sentido da corrida (reta sul anda em `-X`) — o carro batia numa face vertical de ~2,6.
- Transform corrigida (12°): `Transform3D(0.978148, 0.207912, 0, -0.207912, 0.978148, 0, 0, 0, 1, 14, 0.73, 32)`.
- Lembrete: Godot serializa a basis em **linhas**; os valores acima não são as colunas.
- Medições conferidas: entrada em `x=18,95` com `y=-0,016` (2 cm abaixo do piso, sem degrau/beirada que prenda o `CharacterBody3D`), saída em `x=9,17` com `y=2,06` (12,3°).
- Largura aumentada de 8 para 12 em Z (`z 26..38`), centrada na linha da IA, para absorver o vaivém lateral do carro.
- Entrada pelo lado do sentido de corrida; saída é queda livre de ~2,1 (carro pousa perto de `x=-0,8`, longe da parede oeste em `x=-43`).

### 2. `MovingGate` com movimento lateral
- `res://scripts/moving_obstacle.gd` usa `Tween` em loop, modo física, 3 s por trecho (ciclo de 6 s) com `TRANS_SINE`, então freia nas pontas e é previsível.
- Eixo trocado para **X** (transversal ao sentido de corrida da reta leste): nó parte de `(22, 1.2, 2)` e `travel = Vector3(8, 0, 0)` → bloco varre `x 20,5..31,5`, 31% da largura jogável da pista.
- `sync_to_physics = true` explícito no `AnimatableBody3D` (é o modo correto para mover com Tween; escrever `position` na mão no `_physics_process` brigava com o sync do servidor de física e deixava o bloco parado).
- Segurança: ilha em `x=17` (folga 3,5), parede leste em `x=43` (folga 11,5) e linha da IA em `x=35,56` na faixa do portão (folga 4,06, líquida 3,31).

### 3. IA sem travar
- Portão varre `x 20,5..31,5`; a linha da IA na faixa dele fica em `x=35,56` → folga de 4,06 (3,31 descontando o meio-carro de 0,75). Nenhum bot encosta.
- Como o portão se move só em X, no pior caso ele encosta no carro de lado e o empurra para dentro da pista; a folga de 3,5 até a ilha evita prensar contra ela.
- Rampa alinhada com `z=32` (mesma linha de `WP5 → WP6`), base sem degrau, 12°: o `CharacterBody3D` (que mantém `velocity.y = -0.5` no chão) sobe, cai e pousa na reta, sem borda para enroscar.
- `waypoint_reach_distance = 4.0` nos 3 `AIDriver` mantido: nenhum bot corta a chicana a ponto de raspar nas `Barrier1/2`.

### 4. Fluxo de corrida (inalterado)
- `test_track.gd` continua dono da lógica: 4 corredores, checkpoints 0→1→2, 3 voltas, `_finish_race()` e recompensa 250/150 fichas.
- Cena validada: 30 recursos definidos, 30 referenciados, sem órfãos, `load_steps=31`, sem BOM.

## Próximo passo imediato
- Rodar uma corrida completa: confirmar o vaivém visível do `MovingGate`, que nenhum bot aciona `_unstuck_timer` na rampa/portão e que o pouso da rampa cai antes de `WP6`.
