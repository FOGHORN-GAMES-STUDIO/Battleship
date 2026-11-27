extends Node
## Lightweight SFX player on the SFX bus.

const PATHS := {
	"ui_click": "res://assets/sfx/ui_click.wav",
	"place": "res://assets/sfx/place_ship.wav",
	"fire": "res://assets/sfx/shot_fire.wav",
	"miss": "res://assets/sfx/shot_miss.wav",
	"hit": "res://assets/sfx/shot_hit.wav",
	"sunk": "res://assets/sfx/shot_sunk.wav",
	"victory": "res://assets/sfx/victory.wav",
	"defeat": "res://assets/sfx/defeat.wav",
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []

func _ready() -> void:
	_ensure_bus()
	for key in PATHS.keys():
		var stream = load(PATHS[key])
		if stream == null:
			stream = _load_wav(PATHS[key])
		if stream != null:
			if stream is AudioStreamWAV:
				stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
			_streams[key] = stream
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)

func play(id: String, pitch_jitter := 0.04, volume_db := 0.0) -> void:
	if not _streams.has(id):
		return
	var player: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _players[0]
	player.stream = _streams[id]
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.volume_db = volume_db
	player.play()

func _ensure_bus() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

func _load_wav(res_path: String) -> AudioStreamWAV:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		push_warning("Missing SFX: %s" % abs_path)
		return null
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return null
	var data := f.get_buffer(f.get_length())
	f.close()
	if data.size() < 44:
		return null
	# Minimal PCM16 mono WAV reader
	var channels := data.decode_u16(22)
	var rate := data.decode_u32(24)
	var bits := data.decode_u16(34)
	var data_ofs := 44
	# Find data chunk if not at 44
	var i := 12
	while i + 8 < data.size():
		var chunk := data.slice(i, i + 4).get_string_from_ascii()
		var size := data.decode_u32(i + 4)
		if chunk == "data":
			data_ofs = i + 8
			break
		i += 8 + size
	var pcm := data.slice(data_ofs)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = channels > 1
	stream.data = pcm
	return stream
