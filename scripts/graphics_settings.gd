extends Node
## Persisted game settings: graphics, display, audio.

enum Quality { LOW, MEDIUM, HIGH }
enum WindowMode { WINDOWED, BORDERLESS, FULLSCREEN }
enum Difficulty { EASY, MEDIUM, HARD }

const SAVE_PATH := "user://settings.cfg"

var quality: int = Quality.MEDIUM
var window_mode: int = WindowMode.WINDOWED
var vsync_enabled := true
var show_fps := false
var master_volume := 0.85
var music_volume := 0.7
var sfx_volume := 0.85
var camera_sway := true
var difficulty: int = Difficulty.MEDIUM

var world_env: WorldEnvironment
var sun: DirectionalLight3D
var ocean: MeshInstance3D
var spray: GPUParticles3D
var fill_light: OmniLight3D

func _ready() -> void:
	_ensure_audio_buses()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	quality = int(cfg.get_value("graphics", "quality", Quality.MEDIUM))
	window_mode = int(cfg.get_value("display", "window_mode", WindowMode.WINDOWED))
	vsync_enabled = bool(cfg.get_value("display", "vsync", true))
	show_fps = bool(cfg.get_value("graphics", "show_fps", false))
	master_volume = float(cfg.get_value("audio", "master", 0.85))
	music_volume = float(cfg.get_value("audio", "music", 0.7))
	sfx_volume = float(cfg.get_value("audio", "sfx", 0.85))
	camera_sway = bool(cfg.get_value("gameplay", "camera_sway", true))
	difficulty = int(cfg.get_value("gameplay", "difficulty", Difficulty.MEDIUM))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.set_value("display", "window_mode", window_mode)
	cfg.set_value("display", "vsync", vsync_enabled)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("gameplay", "camera_sway", camera_sway)
	cfg.set_value("gameplay", "difficulty", difficulty)
	cfg.save(SAVE_PATH)

func apply() -> void:
	_apply_display()
	_apply_graphics()
	_apply_audio()
	save_settings()

func reset_defaults() -> void:
	quality = Quality.MEDIUM
	window_mode = WindowMode.WINDOWED
	vsync_enabled = true
	show_fps = false
	master_volume = 0.85
	music_volume = 0.7
	sfx_volume = 0.85
	camera_sway = true
	difficulty = Difficulty.MEDIUM
	apply()

func difficulty_name() -> String:
	match difficulty:
		Difficulty.EASY:
			return "Easy"
		Difficulty.HARD:
			return "Hard"
		_:
			return "Medium"

func renderer_info() -> String:
	var device := RenderingServer.get_video_adapter_name()
	return "Vulkan · Forward+ · %s" % device

func quality_name() -> String:
	match quality:
		Quality.LOW:
			return "Low"
		Quality.HIGH:
			return "High"
		_:
			return "Medium"

func window_mode_name() -> String:
	match window_mode:
		WindowMode.WINDOWED:
			return "Windowed"
		WindowMode.FULLSCREEN:
			return "Fullscreen"
		_:
			return "Borderless"

func _apply_display() -> void:
	match window_mode:
		WindowMode.WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(1600, 900))
		WindowMode.BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		WindowMode.FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)

func _apply_graphics() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	match quality:
		Quality.LOW:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.85
			_apply_env(false, 0.0, false, 0.0)
			_apply_ocean(40)
			_apply_spray(0)
			if sun:
				sun.shadow_enabled = false
			if fill_light:
				fill_light.light_energy = 1.1
		Quality.MEDIUM:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0
			_apply_env(true, 0.22, true, 1.1)
			_apply_ocean(64)
			_apply_spray(180)
			if sun:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			if fill_light:
				fill_light.light_energy = 1.6
		Quality.HIGH:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
			_apply_env(true, 0.38, true, 1.7)
			_apply_ocean(96)
			_apply_spray(350)
			if sun:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			if fill_light:
				fill_light.light_energy = 1.9

func _apply_env(glow_on: bool, glow_i: float, ssao_on: bool, ssao_i: float) -> void:
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	env.glow_enabled = glow_on
	env.glow_intensity = glow_i
	env.glow_bloom = glow_i * 0.35
	env.ssao_enabled = ssao_on
	env.ssao_intensity = ssao_i

func _apply_ocean(subdiv: int) -> void:
	if ocean == null:
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	plane.subdivide_width = subdiv
	plane.subdivide_depth = subdiv
	ocean.mesh = plane

func _apply_spray(amount: int) -> void:
	if spray == null:
		return
	spray.amount = maxi(amount, 1)
	spray.emitting = amount > 0
	if amount <= 0:
		spray.visible = false
	else:
		spray.visible = true

func _ensure_audio_buses() -> void:
	# Master exists by default. Add Music/SFX if missing.
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

func _apply_audio() -> void:
	_ensure_audio_buses()
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)

func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(idx, v <= 0.001)
