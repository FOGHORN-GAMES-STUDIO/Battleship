extends Node
## Global graphics presets for mid-range friendly defaults.

enum Quality { LOW, MEDIUM, HIGH }

const SAVE_PATH := "user://settings.cfg"

var quality: int = Quality.MEDIUM
var show_fps := true
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var ocean: MeshInstance3D
var spray: GPUParticles3D
var fill_light: OmniLight3D

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		quality = int(cfg.get_value("graphics", "quality", Quality.MEDIUM))
		show_fps = bool(cfg.get_value("graphics", "show_fps", true))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.save(SAVE_PATH)

func apply() -> void:
	var vp := get_viewport()
	match quality:
		Quality.LOW:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.85
			_apply_env(false, 0.0, false, 0.0)
			_apply_ocean(48)
			_apply_spray(80)
			if sun:
				sun.shadow_enabled = false
		Quality.MEDIUM:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0
			_apply_env(true, 0.25, true, 1.2)
			_apply_ocean(64)
			_apply_spray(200)
			if sun:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		Quality.HIGH:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
			_apply_env(true, 0.4, true, 1.8)
			_apply_ocean(96)
			_apply_spray(400)
			if sun:
				sun.shadow_enabled = true
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	save_settings()

func _apply_env(glow_on: bool, glow_i: float, ssao_on: bool, ssao_i: float) -> void:
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment
	env.glow_enabled = glow_on
	env.glow_intensity = glow_i
	env.glow_bloom = glow_i * 0.4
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
	spray.amount = amount
	spray.emitting = amount > 0

func quality_name() -> String:
	match quality:
		Quality.LOW:
			return "Low"
		Quality.HIGH:
			return "High"
		_:
			return "Medium"
