# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** mapeamento de áudio trocado para os 5 WAV definitivos (`batida`, `tiro`, `mina`, `chegada`, `ssrreconpensa`); placeholders substituídos removidos. `AudioManager` com fallback em memória (nunca mudo).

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
- **Impactos** (`toy_car.gd`): `_handle_car_collisions()` chama `_bump_feedback()` em colisão com rival ou `StaticBody3D` (paredes, barreiras, rampa, `MovingGate`); piso é ignorado pela normal (`absf(normal.y) >= 0,7`). Burst de faíscas sempre; som e shake só no carro do jogador. Cooldown de 0,35 s por carro evita spam.
- **Volta** (`test_track.gd`): `pulse_lap()` + `hud.flash()` azul + `lap`.
- **Fim de corrida**: `hud.flash()` dourado + `finish`, além da animação de entrada do painel.
- **HUD** (`hud.gd`): `flash(color, duration)` usa um `ColorRect` full-rect (ignore mouse) com fade; `pulse_lap()` dá um pulo na label de volta.

### 4. Gacha / Garagem (`garage_menu.gd`)
- `_do_gacha()`: labels coloridos por raridade, SSR pisca em `Color(2,2,2)` e volta à cor da raridade; popup surge com `TRANS_BACK` e fica dourado (`self_modulate`) quando há SSR.
- Sons: `gacha` sempre; `gacha_ssr` se veio SSR; `level_up` se houve duplicata (subiu nível).
- **Equipar** carro ou piloto: `equip` + `_pulse_control()` no botão (escala 1.08 e volta).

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
- Rodar uma corrida + uma invocação: conferir `tiro`, `batida` (rival/parede), `mina` (soltar e detonar), `chegada` no fim e `ssrreconpensa` no SSR. Os 5 arquivos já estão importados; o fallback cobre qualquer falha de carregamento.
- Ajustar volumes/pitch se necessário nos `AudioManager.play(...)` (eventos frequentes já usam -2 a -6 dB; a detonação da mina usa `pitch_base = 0.8`).
