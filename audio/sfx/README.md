# SFX

Mapeamento atual (`SFX_FILES` em `res://scripts/autoload/audio_manager.gd`).
Sons definitivos: `batida`, `tiro`, `mina`, `chegada` e `ssrreconpensa`.
Os demais sao placeholders antigos (22050 Hz, mono) mantidos para eventos sem arquivo novo.

| Chave      | Arquivo            | Uso                              | Duracao |
|------------|--------------------|----------------------------------|---------|
| shoot      | tiro.wav           | disparo do dardo de espuma       | 332 ms  |
| shockwave  | shockwave.wav      | onda de choque (placeholder)     | 400 ms  |
| mine       | mina.wav           | soltar mina de bloco             | 739 ms  |
| explosion  | mina.wav           | detonacao da mina (pitch 0.8)    | 739 ms  |
| hit        | batida.wav         | dardo acertando outro carro      | 533 ms  |
| bump       | batida.wav         | pancada em parede/obstaculo      | 533 ms  |
| lap        | lap.wav            | fim de volta (placeholder)       | 340 ms  |
| finish     | chegada.wav        | fim de corrida                   | 2,28 s  |
| gacha      | gacha.wav          | abrir invocacao (placeholder)    | 360 ms  |
| gacha_ssr  | ssrreconpensa.wav  | invocacao com SSR / premio       | 8,00 s  |
| level_up   | level_up.wav       | duplicata subiu de nivel (placeholder) | 400 ms |
| equip      | equip.wav          | equipar carro/piloto (placeholder)     | 160 ms |

O pitch recebe variacao leve automatica; `AudioManager.play(nome, var, db, pitch_base)`
permite baixar/levantar o tom por evento (a detonacao usa `pitch_base = 0.8`).
Se um arquivo faltar ou falhar no import, o `AudioManager` le o PCM direto do `.wav`
(RIFF 16 bits, mono ou estereo) e, em ultimo caso, gera um bipe em memoria.
