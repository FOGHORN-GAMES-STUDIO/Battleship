extends Node3D

signal impact_done(kind: String)

var sfx

func setup(audio) -> void:
	sfx = audio

func play_hit(world_pos: Vector3) -> void:
	_spawn_particles(world_pos, Color(0.95, 0.45, 0.15), 22, 2.4, 0.55)
	_spawn_light_flash(world_pos, Color(1.0, 0.45, 0.12), 2.4)
	_spawn_float_text(world_pos, "HIT", Color(1.0, 0.78, 0.35))
	_shockwave(world_pos, Color(1.0, 0.45, 0.1), 1.4)
	if sfx:
		sfx.play("hit", 0.05, 0.0)

func play_sunk(world_pos: Vector3) -> void:
	_spawn_particles(world_pos, Color(0.9, 0.25, 0.1), 36, 3.0, 0.8)
	_spawn_light_flash(world_pos, Color(0.95, 0.25, 0.08), 3.4)
	_spawn_float_text(world_pos, "SUNK", Color(1.0, 0.45, 0.3))
	_shockwave(world_pos, Color(1.0, 0.2, 0.05), 2.2)
	if sfx:
		sfx.play("sunk", 0.03, 1.0)

func play_miss(world_pos: Vector3) -> void:
	_spawn_particles(world_pos, Color(0.7, 0.85, 1.0), 22, 2.0, 0.55)
	_spawn_water_plume(world_pos)
	_spawn_light_flash(world_pos, Color(0.55, 0.75, 1.0), 1.4)
	_spawn_float_text(world_pos, "MISS", Color(0.8, 0.9, 1.0))
	_shockwave(world_pos, Color(0.6, 0.85, 1.0), 1.2)
	if sfx:
		sfx.play("miss", 0.05, -1.0)

func fire_shell(from: Vector3, to: Vector3, kind: String, on_done: Callable = Callable()) -> void:
	if sfx:
		sfx.play("fire", 0.06, -2.0)
	var shell := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.36
	shell.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.15)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shell.material_override = mat
	shell.position = from
	add_child(shell)

	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.25)
	glow.light_energy = 2.2
	glow.omni_range = 3.0
	shell.add_child(glow)

	var trail := GPUParticles3D.new()
	trail.amount = 36
	trail.lifetime = 0.32
	trail.emitting = true
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 0)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0, -1.2, 0)
	pm.scale_min = 0.04
	pm.scale_max = 0.12
	pm.color = Color(1.0, 0.7, 0.2, 0.85)
	trail.process_material = pm
	var tm := SphereMesh.new()
	tm.radius = 0.05
	tm.height = 0.1
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(1.0, 0.6, 0.15)
	tmat.emission_enabled = true
	tmat.emission = Color(1.0, 0.5, 0.1)
	tmat.emission_energy_multiplier = 2.4
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = tmat
	trail.draw_pass_1 = tm
	shell.add_child(trail)

	var mid := from.lerp(to, 0.5) + Vector3(0, 4.2, 0)
	var state := {"prev": from}
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(v: float) -> void:
		var a := from.lerp(mid, v)
		var b := mid.lerp(to, v)
		var p: Vector3 = a.lerp(b, v)
		var dir: Vector3 = p - state["prev"]
		if dir.length_squared() > 0.0001:
			_orient_shell(shell, dir.normalized())
		shell.position = p
		state["prev"] = p
	, 0.0, 1.0, 0.48)
	await tw.finished
	if is_instance_valid(shell):
		shell.queue_free()
	if on_done.is_valid():
		on_done.call(kind)

func _orient_shell(shell: Node3D, dir: Vector3) -> void:
	# Capsule points along +Y; aim +Y along flight without look_at (breaks near vertical).
	var axis := Vector3.UP.cross(dir)
	if axis.length_squared() < 0.0001:
		shell.rotation = Vector3.ZERO if dir.y >= 0.0 else Vector3(PI, 0, 0)
		return
	axis = axis.normalized()
	var angle := Vector3.UP.angle_to(dir)
	shell.transform.basis = Basis(axis, angle)

func _spawn_water_plume(pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.position = pos + Vector3(0, 0.1, 0)
	p.amount = 28
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 28.0
	mat.initial_velocity_min = 2.2
	mat.initial_velocity_max = 4.4
	mat.gravity = Vector3(0, -9.0, 0)
	mat.scale_min = 0.06
	mat.scale_max = 0.16
	mat.color = Color(0.75, 0.9, 1.0, 0.9)
	p.process_material = mat
	var draw := SphereMesh.new()
	draw.radius = 0.08
	draw.height = 0.16
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.8, 0.92, 1.0)
	dmat.emission_enabled = true
	dmat.emission = Color(0.55, 0.75, 1.0)
	dmat.emission_energy_multiplier = 0.8
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw.material = dmat
	p.draw_pass_1 = draw
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func _shockwave(pos: Vector3, color: Color, size: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.05
	torus.outer_radius = 0.18
	torus.rings = 12
	torus.ring_segments = 24
	ring.mesh = torus
	ring.position = pos + Vector3(0, 0.15, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	add_child(ring)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * size, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)

func _spawn_float_text(pos: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 72
	label.pixel_size = 0.012
	label.modulate = color
	label.outline_size = 8
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos + Vector3(0, 0.8, 0)
	label.scale = Vector3(0.2, 0.2, 0.2)
	add_child(label)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "position:y", pos.y + 2.6, 0.85).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.85).set_delay(0.25)
	tw.chain().tween_callback(label.queue_free)

func _spawn_particles(pos: Vector3, color: Color, amount: int, speed: float, lifetime: float) -> void:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.92
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 60.0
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
	dmat.emission_energy_multiplier = 1.4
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
	light.omni_range = 5.5
	light.shadow_enabled = false
	add_child(light)
	var tw := create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(light.queue_free)
