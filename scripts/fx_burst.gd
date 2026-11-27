extends Node3D

func play_hit(world_pos: Vector3) -> void:
	_spawn_particles(world_pos, Color(0.95, 0.45, 0.15), 18, 2.2, 0.55)
	_spawn_light_flash(world_pos, Color(1.0, 0.45, 0.12), 2.2)
	_spawn_float_text(world_pos, "HIT", Color(1.0, 0.78, 0.35))

func play_sunk(world_pos: Vector3) -> void:
	_spawn_particles(world_pos, Color(0.9, 0.25, 0.1), 28, 2.8, 0.7)
	_spawn_light_flash(world_pos, Color(0.95, 0.25, 0.08), 3.0)
	_spawn_float_text(world_pos, "SUNK", Color(1.0, 0.45, 0.3))

func play_miss(world_pos: Vector3) -> void:
	_spawn_particles(world_pos, Color(0.7, 0.85, 1.0), 12, 1.4, 0.45)
	_spawn_light_flash(world_pos, Color(0.55, 0.75, 1.0), 1.2)
	_spawn_float_text(world_pos, "MISS", Color(0.8, 0.9, 1.0))

func _spawn_float_text(pos: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.012
	label.modulate = color
	label.outline_size = 6
	label.outline_modulate = Color(0, 0, 0, 0.75)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos + Vector3(0, 1.0, 0)
	add_child(label)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "position:y", pos.y + 2.4, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.2)
	tw.chain().tween_callback(label.queue_free)

func _spawn_particles(pos: Vector3, color: Color, amount: int, speed: float, lifetime: float) -> void:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.9
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 55.0
	mat.initial_velocity_min = speed * 0.5
	mat.initial_velocity_max = speed
	mat.gravity = Vector3(0, -4.0, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.18
	mat.color = color
	p.process_material = mat
	var draw := SphereMesh.new()
	draw.radius = 0.1
	draw.height = 0.2
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = color
	dmat.emission_enabled = true
	dmat.emission = color
	dmat.emission_energy_multiplier = 1.2
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw.material = dmat
	p.draw_pass_1 = draw
	add_child(p)
	p.emitting = true
	get_tree().create_timer(lifetime + 0.3).timeout.connect(p.queue_free)

func _spawn_light_flash(pos: Vector3, color: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 0.9, 0)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 5.0
	light.shadow_enabled = false
	add_child(light)
	var tw := create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(light.queue_free)
