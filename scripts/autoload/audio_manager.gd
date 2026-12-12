extends Node

## Gerenciador central de SFX. Nunca fica mudo: se o arquivo faltar/estiver vazio,
## gera um bipe curto em memoria para o disparo ainda ser audivel.

const SFX_DIR: String = "res://audio/sfx/"
const MAX_PLAYERS: int = 24
const FALLBACK_RATE: int = 22050
const SFX_FILES: Dictionary = {
	"shoot": "tiro.wav",
	"shockwave": "shockwave.wav",
	"mine": "mina.wav",
	"hit": "batida.wav",
	"bump": "batida.wav",
	"explosion": "mina.wav",
	"lap": "lap.wav",
	"finish": "chegada.wav",
	"gacha": "gacha.wav",
	"gacha_ssr": "ssrreconpensa.wav",
	"level_up": "level_up.wav",
	"equip": "equip.wav",
}
const FALLBACK_HZ: Dictionary = {
	"shoot": 880.0,
	"shockwave": 320.0,
	"mine": 520.0,
	"hit": 440.0,
	"bump": 180.0,
	"explosion": 120.0,
	"lap": 660.0,
	"finish": 784.0,
	"gacha": 740.0,
	"gacha_ssr": 1046.0,
	"level_up": 620.0,
	"equip": 560.0,
}

var _cache: Dictionary = {}
var _files_loaded: Dictionary = {}


func _ready() -> void:
	for key: String in SFX_FILES:
		_try_load(key)


func has_sfx(sfx: String) -> bool:
	return _cache.has(sfx)


func play(sfx: String, pitch_variation: float = 0.06, volume_db: float = 0.0, pitch_base: float = 1.0) -> void:
	var stream: AudioStream = _get_stream(sfx)
	if stream == null or get_child_count() >= MAX_PLAYERS:
		return

	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_base + randf_range(-absf(pitch_variation), absf(pitch_variation))
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _get_stream(sfx: String) -> AudioStream:
	_try_load(sfx)
	if _cache.has(sfx):
		return _cache[sfx]
	return _make_fallback(float(FALLBACK_HZ.get(sfx, 440.0)))


func _try_load(key: String) -> void:
	if _files_loaded.has(key) or not SFX_FILES.has(key):
		return
	var path: String = SFX_DIR + str(SFX_FILES[key])

	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is AudioStream and (res as AudioStream).get_length() > 0.0:
			_cache[key] = res
			_files_loaded[key] = true
			return

	var raw: AudioStreamWAV = _read_wav_file(path)
	if raw != null:
		_cache[key] = raw
		_files_loaded[key] = true


func _read_wav_file(path: String) -> AudioStreamWAV:
	if not FileAccess.file_exists(path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null

	var channels: int = 1
	var mix_rate: int = FALLBACK_RATE
	var fmt_ok: bool = false
	var data_start: int = -1
	var data_size: int = 0
	var pos: int = 12
	while pos + 8 <= bytes.size():
		var chunk_id: String = bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size: int = bytes.decode_s32(pos + 4)
		if chunk_size < 0:
			return null
		var body: int = pos + 8
		if chunk_id == "fmt ":
			channels = bytes.decode_u16(body + 2)
			mix_rate = bytes.decode_s32(body + 4)
			fmt_ok = bytes.decode_u16(body) == 1 and bytes.decode_u16(body + 14) == 16 and channels >= 1
		elif chunk_id == "data":
			data_start = body
			data_size = chunk_size
			break
		pos = body + chunk_size + (chunk_size & 1)

	if not fmt_ok or data_start < 0:
		return null
	var pcm: PackedByteArray = bytes.slice(data_start, mini(data_start + data_size, bytes.size()))
	if pcm.is_empty():
		return null

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = channels == 2
	stream.data = pcm
	return stream


func _make_fallback(hz: float) -> AudioStreamWAV:
	var duration: float = 0.14
	var frames: int = int(FALLBACK_RATE * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frames * 2)
	for i: int in frames:
		var t: float = float(i) / float(FALLBACK_RATE)
		var env: float = pow(1.0 - float(i) / float(frames), 2.0)
		var value: int = int(sin(TAU * hz * t) * env * 0.5 * 32767.0)
		data[i * 2] = value & 0xFF
		data[i * 2 + 1] = (value >> 8) & 0xFF

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = FALLBACK_RATE
	wav.stereo = false
	wav.data = data
	return wav
