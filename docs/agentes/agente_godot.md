# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** física de peso/suspensão aplicada (centro de massa, apoio por raycast, tombo lateral, rotação aérea em 3 eixos e pouso com atrito) e vitrine do Gacha corrigida para carro+piloto no Destaque, carro central em Carros e piloto SSR central em Pilotos.

## Polimento de Áudio e Feedback Visual

### 1. `AudioManager` (autoload)
- `res://scripts/autoload/audio_manager.gd`, registrado em `project.godot` como `AudioManager`.
- **Mapeamento atual** (`SFX_FILES`):
  - `shoot` → `tiro.wav` (disparo)
  - `hit` e `bump` → `batida.wav` (colisão/impacto)
  - `mine` e `explosion` → `mina.wav` (soltar e detonar; detonação toca com `pitch_base = 0.8`)
  - `finish` → `chegada.wav` (chegada/fim de corrida)
  - `gacha_ssr` → `ssrreconpensa.wav` (prêmio SSR)
  - **Placeholders mantidos** (sem arquivo novo): `shockwave` → `shockwave.wav`, `lap` → `lap.wav`, `gacha` → `gacha.wav`, `level_up` → `level_up.wav`, `equip` → `equip.wav`.
- **Placeholders substituídos e removidos**: `bump.wav`, `hit.wav`, `finish.wav`, `mine.wav`, `shoot.wav`, `explosion.wav`, `gacha_ssr.wav` (junto dos `.import`).
- Carrega os `.wav` no `_ready()` e guarda em cache; o `play()` chama `_try_load()` de novo, então um arquivo que passe a existir/importar depois ainda é carregado sem reiniciar.
- **Fallback garantido**: se o arquivo não existir, estiver vazio ou falhar no import, tenta ler o PCM direto do disco (`_read_wav_file`, RIFF 16 bits, mono ou estéreo) e, se ainda assim falhar, `_make_fallback()` gera um bipe `AudioStreamWAV` em memória — o evento nunca fica mudo. O fallback não é cacheado.
- `AudioManager.play("nome", pitch_variation = 0.06, volume_db = 0.0, pitch_base = 1.0)`: cria um `AudioStreamPlayer` novo por disparo (máx. 24 simultâneos), aplica variação leve de pitch em cima do `pitch_base` e dá `queue_free` no `finished`.
- `AudioManager.has_sfx("nome")` para checar disponibilidade.
- Lista de chaves/arquivos e durações em `audio/sfx/README.md`. Para trocar sons, sobrescreva o `.wav` com o mesmo nome.

### 2. `ImpactFX` (partículas leves)
- `res://scripts/impact_fx.gd` (`class_name ImpactFX`), sem GPU particles/shader: `ImpactFX.burst(parent, world_position, color, count, spread, lifetime)`.
- Cria esferas `SphereMesh` com material emissivo unshaded e anima posição/escala por `Tween`, apagando o nó no fim.

### 3. Ganchos na corrida
- **Armas** (`weapon_controller.gd`): som + burst ao disparar dardo (`shoot`), onda de choque (`shockwave`, com shake de câmera do jogador via `ToyCar.add_camera_shake`) e ao soltar mina (`mine`).
- **Projéteis** (`foam_dart.gd`): acerto em rival → `hit` + burst laranja; acerto em parede/obstáculo → `bump` + burst menor.
- **Minas** (`brick_mine.gd`): explosão → `explosion` + burst vermelho.
- **Impactos** (`toy_car.gd`): `_handle_car_collisions()` chama `_bump_feedback()` em colisão com rival ou `StaticBody3D` (paredes, barreiras, rampa, `MovingGate`); piso é ignorado pela normal (`absf(normal.y) >= 0,7`). Faíscas sempre; som só no carro do jogador. Cooldown de 0,35 s por carro evita spam.
- **Volta** (`test_track.gd`): `pulse_lap()` + `hud.flash()` azul + `lap`.
- **Fim de corrida**: `hud.flash()` dourado + `finish`, além da animação de entrada do painel.
- **HUD** (`hud.gd`): `flash(color, duration)` usa um `ColorRect` full-rect (ignore mouse) com fade; `pulse_lap()` dá um pulo na label de volta.

### 4. Gacha / Garagem (`garage_menu.gd`)
- `_do_gacha()`: labels coloridos por raridade, SSR pisca em `Color(2,2,2)` e volta à cor da raridade; popup surge com `TRANS_BACK` e fica dourado (`self_modulate`) quando há SSR.
- Sons: `gacha` sempre; `gacha_ssr` se veio SSR; `level_up` se houve duplicata (subiu nível).
- **Equipar** carro ou piloto: `equip` + `_pulse_control()` no botão (escala 1.08 e volta).

## Polimento Visual e HUD

### 1. Plástico e iluminação
- `scenes/toy_car.tscn`: `Mat_Body`/`Mat_Accent` com metallic 0.15–0.25, roughness 0.12–0.14 e `clearcoat`; capacete com clearcoat 1.0; pneus seguem foscos (0.55).
- `toy_car.gd`: `_apply_body_color()` e `_apply_pilot_data()` criam os mesmos materiais em runtime, então o override do chassi não perde o brilho de plástico.
- `weapon_controller.gd`: base das armas com metallic 0.2/roughness 0.14 e mina de bloco com clearcoat.
- `second_track.tscn`: paredes teal/coral glossy, piso com leve reflexo, rampa amarela emissiva e `MovingGate` com emissão mais forte; `Environment` em ACES (`tonemap_mode = 3`) + glow leve; sol de energia 1.3 + `FillLight` azul 0.35 (sem sombra).
- `test_track.tscn`: ambiente em ACES + glow leve, piso de madeira um pouco mais polido, sol 1.25 + `FillLight` 0.3.

### 2. Câmera e sensação de velocidade
- `ToyCar` exporta `base_fov = 68`, `speed_fov_gain = 5`, `boost_fov = 78`, `spring_length_base = 6.2`, `spring_length_boost = 7.0`.
- `_update_camera(delta)` (só no jogador) interpola FOV e comprimento do `SpringArm3D` conforme velocidade e boost.
- Tremor de câmera (`_shake_timer`) só em dano forte: `apply_hit_impulse`, `apply_spin_out`, onda de choque e batidas fortes em parede/rival. Batida leve toca som/faísca sem tremer.

### 3. HUD (`hud.tscn` / `hud.gd`)
- Topo-esquerdo em painel com barra dourada: posição (32 px) + "VOLTA N" compactos.
- Inferior-direito em painel translúcido: velocímetro grande (42 px), "BOOST!" ciano quando ativo, barra de drift (verde quando a carga passa de 0.45), arma com "DARDO PRONTO [ESPACO]" em verde e barra de recarga.
- Contagem regressiva com outline grosso e pulo `TRANS_BACK`; painel de chegada mantém a animação de entrada.
- Layout só nos cantos, sem cobrir a pista. Caminhos novos no script: `MarginContainer/BottomRight/VBox/...`.

## Sensação de Impacto, Dano e IA

### 1. Rebote físico (`toy_car.gd`)
- `_handle_car_collisions()` agora recebe a velocidade de antes do `move_and_slide()` e usa a normal da colisão.
- **Parede/barreira/lateral de rampa/`MovingGate`**: acima de `bounce_min_speed = 6 m/s` contra a normal, aplica impulso de recuo (`bounce_impulse = 9`) e corta a velocidade para 45–100% conforme a força; o jogador ganha shake proporcional.
- **Carro x carro**: usa a normal e a velocidade relativa; empurra os dois, reduz a velocidade de ambos e inclina cada chassi. Massa maior empurra mais e sofre menos.
- `_rock_chassis()` converte a normal para o espaço local e alimenta `_impact_roll`/`_impact_pitch`, aplicados em `rotation.x/z` do `CarVisual` e decaídos em `_update_visuals()`.
- `bounce_min_speed`, `bounce_impulse` e `damage_penalty_duration` são exports para ajuste rápido.

### 2. Penalidade de dano
- `apply_hit_impulse()` e `apply_spin_out()` chamam `_trigger_hit_feedback(penalty_duration)`: dardo/onda = 2,5 s; mina = 3,1 s. A duração não é reduzida por `_hit_resistance` (que continua valendo só para o empurrão).
- Enquanto `_damage_timer > 0`: velocidade máxima cai até 55% e aceleração até 35%, com recuperação linear — o carro "engasga" e volta ao ritmo aos poucos.
- Visual: flash vermelho curto no impacto e piscada escura no chassi durante a penalidade. Sem peças quebradas (fica para os modelos finais).
- `_slow_timer` da onda de choque continua como multiplicador extra de 0,8.

### 3. IA competitiva (`ai_driver.gd`)
- `pace_multiplier = 1.12`: no primeiro tick a IA espelha pelo menos 90–102% do `max_speed` do jogador (conforme `speed_multiplier`) e aceleração mínima de `max_speed * 1.2`, então upgrades do jogador não deixam os bots para trás.
- Rubber band leve pela pontuação de volta/checkpoint: +0,08 de throttle quando atrás, -0,06 quando à frente.
- Armas por tipo: dardo em alvo à frente até 16 m; onda de choque com rival até 9,5 m; mina quando há rival atrás até 12 m (ou muito perto, < 6 m). Usa `can_fire()`/cooldown normal.
- `weapon_controller.get_weapon_type()` exposto para a IA escolher a regra.

### 4. Vitrine da Garagem (`garage_menu.gd`)
- `_current_tab` controla o preview: aba Carros mostra o `ToyCar`; aba Pilotos mostra `PilotPreview`, um boneco de formas 3D simples.
- `_build_pilot_figure()` monta botas/pernas, tronco, braços, luvas, capacete esférico, viseira emissiva e detalhe no peito. Cores vêm de `helmet_color`/`visor_color`; materiais usam o mesmo plástico com clearcoat.
- `_update_pilot_preview()` remove o carro; `_update_3d_preview()` remove o boneco. `_switch_tab()` chama `_refresh_preview()`, então trocar de aba devolve o modelo correto.
- `_preview_nodes` guarda todos os modelos ativos e `_preview_key` evita reconstruir a mesma combinação duas vezes seguidas.
- **Banner Destaque:** `_show_banner_combo()` coloca o carro SSR e o piloto SSR na mesma base, lado a lado; o piloto usa escala 0.5 (mini boneco) ao lado do carro.
- **Banner de Carros:** `_update_3d_preview()` mostra só o carro SSR, centralizado.
- **Banner de Pilotos:** `_update_pilot_preview()` mostra só o piloto SSR, centralizado, sem duplicar figuras.

### 5. Peso, suspensão e ar (`toy_car.gd`)
- `center_of_mass_height = 0.45` (abaixo do centro do corpo) define o fator de alavanca usado no tombo; `max_ground_tilt = 1.05` limita a inclinação de apoio.
- `_probe_ground_support()` solta 4 raios curtos sob as rodas (frente/trás, esquerda/direita). O resultado vira `_support_roll`/`_support_pitch`: se um lado perde apoio, o alvo de roll/pitch puxa aquele lado para baixo imediatamente.
- No chão, `_update_ground_balance()` alinha o chassi à normal do piso (`get_floor_normal()`) e aplica mola/amortecedor (`tip_spring`, `tip_damping`) para o carro inclinar, tombar ou se recuperar sem teleporte visual.
- Com o carro muito inclinado, a velocidade sofre atrito de raspagem e a direção perde resposta (`tilt_ratio`).
- No ar, `_on_takeoff()` usa a inclinação da rampa, a velocidade e o desequilíbrio de apoio para gerar `_body_roll_vel`, `_body_pitch_vel` e `_air_yaw_vel`; `_update_air_rotation()` integra os 3 eixos sem travar o roll e aplica `air_pitch_torque` para o nariz cair no fim do salto.
- `_on_landing()` mede inclinação e velocidade vertical: aplica perda de velocidade, shake, faísca e `_landing_lock`; pouso de lado pode capotar/raspar e depois volta ao equilíbrio pela mola.

### 6. Câmera de olhar para trás
- Ação `look_back` registrada em `project.godot` com **C** e **V**.
- `ToyCar.is_look_back_active()` retorna verdadeiro só para o jogador com controles habilitados e a tecla/ação pressionada.
- `_look_back_blend` vai de 0→1 ao segurar e 1→0 ao soltar com `move_toward(delta / 0.18)` (~0,18 s), e `smoothstep` suaviza entrada/saída.
- `SpringArm3D.rotation.y = -PI * eased`: a câmera gira 180° para a frente do carro olhando para trás, mostrando o carro e os perseguidores; o retorno percorre o mesmo caminho, sem giro completo nem corte seco.
- HUD inferior-direito ganhou a dica discreta `C segurar: olhar para tras`.

## Banners de Invocação (`garage_menu.gd` / `garage_menu.tscn`)

- `_build_banners()` define 3 banners com `mode`, itens em destaque e texto de pool:
  - **Destaque SSR** — `mode = "both"`; vitrine mostra **Brick Tank** (carro SSR) e **Commander Apex** (piloto SSR) juntos, com o piloto em escala 0.5; o pool inclui os dois.
  - **Carros em Destaque** — `mode = "car"`; vitrine mostra apenas **Brick Tank**, centralizado no carro, e o pool de carros inclui o SSR.
  - **Pilotos Serie 1** — `mode = "pilot"`; vitrine mostra apenas **Commander Apex** (SSR), centralizado, sem figuras duplicadas.
- O card (`BannerCard/VBox`) mostra nome, tema, itens em destaque e o texto `Pool: ...`; a borda do painel usa a maior raridade do banner (R azul, SR roxo, SSR dourado) via `StyleBoxFlat` aplicado em runtime.
- `_set_banner(idx)` atualiza card, pool, pity, botões (o ativo fica dourado) e, se a aba Invocação estiver aberta, a vitrine.
- `_update_banner_preview()` escolhe o preview: `_show_banner_combo()` (carro + piloto mini), `_update_3d_preview()` (carro) ou `_update_pilot_preview()` (piloto).
- `_switch_tab(2)` chama `_refresh_preview()` → `_update_banner_preview()`, então a vitrine nunca fica vazia nem presa na aba anterior.
- `_do_gacha()` usa `_banner_mode`: `both` divide as invocações entre carros e pilotos (metade arredondada para cima no pool de carros) e lê o resultado pela chave `pilot` ou `car`; `car` e `pilot` seguem o pool do banner. O pity do banner `both` mostra os dois contadores.


## Pista 2 (correções anteriores, mantidas)

### Rampa
- `Transform3D(0.978148, 0.207912, 0, -0.207912, 0.978148, 0, 0, 0, 1, 14, 0.73, 32)`, 12°, subindo no sentido da corrida (-X).
- Godot serializa a basis em **linhas** (não colunas) — foi a causa da rampa invertida original.
- Entrada em `x=18,95` com `y=-0,016` (sem degrau), saída em `x=9,17` com `y=2,06`; queda livre pousa perto de `x=-0,8`. Largura 12 em Z (`z 26..38`).

### `MovingGate`
- `AnimatableBody3D` com `sync_to_physics = true` e `moving_obstacle.gd` (Tween em loop, modo física, 3 s/trecho, `TRANS_SINE`).
- `travel = Vector3(8, 0, 0)` em `(22, 1.2, 2)` → varre `x 20,5..31,5` (31% da largura útil): vaivém **lateral**, bem visível.
- Folgas: ilha `x=17` → 3,5; parede leste `x=43` → 11,5; linha da IA `x=35,56` → 4,06 (3,31 líquidos).

### IA
- `waypoint_reach_distance = 4.0` nos 3 `AIDriver`; rampa alinhada com `z=32` (`WP5 → WP6`) e portão fora da linha da IA.
- `test_track.gd` intocado em regras: 4 corredores, checkpoints 0→1→2, 3 voltas, recompensa 250/150.

## Próximo passo imediato
- Rodar as duas pistas: sentir o rebote em parede/portão/rival, confirmar a recuperação após dardo/mina em ~2,5–3 s e ver a IA disputando posição e usando armas.
- Testar rampa em cheio, de lado e em baixa velocidade: o carro deve alinhar ao piso, puxar o lado sem apoio, cair com pitch/roll e pousar com perda de velocidade. Ajustar `max_ground_tilt`, `tip_spring`/`tip_damping` e `air_pitch_torque` se estiver exagerado.
- Segurar **C/V** durante a corrida: confirmar a transição suave da câmera (~0,18 s) ao olhar para trás e ao voltar.
- Na Invocação, alternar os 3 banners e conferir a vitrine: carro + piloto mini no Destaque, só Brick Tank em Carros e só Commander Apex em Pilotos. Ajustar escala/posição em `_show_banner_combo()` se o mini boneco ficar desproporcional.
- Ajustar se necessário: `bounce_min_speed`/`bounce_impulse` (peso do quique), `pace_multiplier`/`rubber_band_*` (dificuldade) e alcances de arma no topo de `ai_driver.gd`.
- Na Garagem, conferir o enquadramento do `PilotPreview` no SubViewport e o tamanho do boneco em relação ao carro.
- Ajustar volumes/pitch dos SFX se necessário (`AudioManager.play(...)`; detonação da mina usa `pitch_base = 0.8`).
- Se o HUD precisar de mais identidade, próximos candidatos: fonte arcade custom e mini-mapa/indicador de checkpoint.
