extends Node3D

const BoardModelSc = preload("res://scripts/board_model.gd")
const AIPlayerSc = preload("res://scripts/ai_player.gd")
const ConstantsSc = preload("res://scripts/constants.gd")
const Board3DSc = preload("res://scripts/board_3d.gd")
const FxSc = preload("res://scripts/fx_burst.gd")
const MenuSc = preload("res://scripts/menu.gd")
const SplashSc = preload("res://scripts/splash.gd")
const SettingsSc = preload("res://scripts/settings_menu.gd")
const GraphicsSettingsSc = preload("res://scripts/graphics_settings.gd")
const SfxSc = preload("res://scripts/sfx.gd")
const OceanShader = preload("res://shaders/ocean.gdshader")

enum Phase { SPLASH, MENU, PLACE, BATTLE, OVER }

var player_board = BoardModelSc.new()
var enemy_board = BoardModelSc.new()
var ai = AIPlayerSc.new()
var graphics = GraphicsSettingsSc.new()
var sfx

var phase: Phase = Phase.SPLASH
var placing_horizontal := true
var place_index := 0
var player_turn := true

var player_view
var enemy_view
var fx
var camera: Camera3D
var cam_base := Vector3(14.5, 18.0, 22.0)
var cam_shake := 0.0
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var ocean_mesh: MeshInstance3D
var spray_fx: GPUParticles3D

var ui_root: Control
var splash_layer: Control
var menu_layer: Control
var settings_layer: Control
var hud_root: Control
var status_label: Label
var hint_label: Label
var fps_label: Label
var btn_rotate: Button
var btn_random: Button
var btn_reset: Button
var btn_ready: Button
var btn_again: Button
var btn_menu: Button
var btn_settings: Button

func _ready() -> void:
	add_child(graphics)
	sfx = SfxSc.new()
	add_child(sfx)
	graphics.load_settings()
	_build_world()
	_build_ui()
	graphics.apply()
	_show_splash()

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var sway := Vector3.ZERO
	if graphics.camera_sway:
		sway = Vector3(sin(t * 0.2) * 0.35, cos(t * 0.15) * 0.15, cos(t * 0.17) * 0.3)
	var shake := Vector3.ZERO
	if cam_shake > 0.0:
		shake = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * cam_shake
		cam_shake = maxf(cam_shake - delta * 4.0, 0.0)
	camera.position = cam_base + sway + shake
	camera.look_at(Vector3(12.0, 0.0, 8.0))
	if fps_label:
		fps_label.visible = graphics.show_fps
		if graphics.show_fps:
			fps_label.text = "FPS %d  |  %s" % [Engine.get_frames_per_second(), graphics.quality_name()]

func _build_world() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.06, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.32, 0.45)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.1
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.2
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false
	env.volumetric_fog_enabled = false
	env.fog_enabled = true
	env.fog_light_color = Color(0.15, 0.35, 0.55)
	env.fog_density = 0.004
	world_env.environment = env
	add_child(world_env)
	graphics.world_env = world_env

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48, 30, 0)
	sun_light.light_energy = 1.45
	sun_light.light_color = Color(1.0, 0.96, 0.88)
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun_light)
	graphics.sun = sun_light

	var fill := OmniLight3D.new()
	fill.position = Vector3(7, 9, 6)
	fill.light_color = Color(0.4, 0.7, 1.0)
	fill.light_energy = 1.6
	fill.omni_range = 28.0
	fill.shadow_enabled = false
	add_child(fill)
	graphics.fill_light = fill

	ocean_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	plane.subdivide_width = 64
	plane.subdivide_depth = 64
	ocean_mesh.mesh = plane
	ocean_mesh.position = Vector3(12, -0.9, 8)
	var omat := ShaderMaterial.new()
	omat.shader = OceanShader
	ocean_mesh.material_override = omat
	add_child(ocean_mesh)
	graphics.ocean = ocean_mesh

	for i in 10:
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = randf_range(1.5, 3.5)
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 16
		sphere.rings = 8
		rock.mesh = sphere
		var angle := i * TAU / 10.0
		rock.position = Vector3(cos(angle) * 55.0 + 12.0, -1.5, sin(angle) * 55.0 + 8.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.08, 0.11, 0.15)
		rmat.roughness = 0.9
		rock.material_override = rmat
		add_child(rock)

	spray_fx = GPUParticles3D.new()
	spray_fx.position = Vector3(12, 0.4, 8)
	spray_fx.amount = 250
	spray_fx.lifetime = 3.5
	spray_fx.visibility_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 20, 80))
	var smat := ParticleProcessMaterial.new()
	smat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	smat.emission_box_extents = Vector3(35, 0.2, 35)
	smat.direction = Vector3(0, 1, 0)
	smat.spread = 18.0
	smat.initial_velocity_min = 0.15
	smat.initial_velocity_max = 0.8
	smat.gravity = Vector3(0, 0.04, 0)
	smat.scale_min = 0.04
	smat.scale_max = 0.09
	smat.color = Color(0.75, 0.9, 1.0, 0.3)
	spray_fx.process_material = smat
	var sdraw := SphereMesh.new()
	sdraw.radius = 0.07
	sdraw.height = 0.14
	var sdmat := StandardMaterial3D.new()
	sdmat.albedo_color = Color(0.8, 0.95, 1.0, 0.3)
	sdmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sdmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sdraw.material = sdmat
	spray_fx.draw_pass_1 = sdraw
	add_child(spray_fx)
	graphics.spray = spray_fx

	camera = Camera3D.new()
	camera.fov = 48.0
	camera.far = 220.0
	camera.position = cam_base
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_2X
	add_child(camera)
	camera.make_current()

	fx = FxSc.new()
	add_child(fx)
	fx.setup(sfx)

	player_view = Board3DSc.new()
	player_view.position = Vector3(0, 0.2, 0)
	add_child(player_view)
	player_view.setup(player_board, true, "Your fleet")

	enemy_view = Board3DSc.new()
	enemy_view.position = Vector3(14.5, 0.2, 0)
	add_child(enemy_view)
	enemy_view.setup(enemy_board, false, "Enemy waters")

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui_root)

	menu_layer = MenuSc.new()
	menu_layer.setup_audio(sfx)
	menu_layer.play_pressed.connect(_on_menu_play)
	menu_layer.settings_pressed.connect(_on_menu_settings)
	menu_layer.quit_pressed.connect(_on_menu_quit)
	menu_layer.visible = false
	ui_root.add_child(menu_layer)

	settings_layer = SettingsSc.new()
	settings_layer.setup(graphics)
	settings_layer.closed.connect(_on_settings_closed)
	settings_layer.graphics_changed.connect(_on_graphics_changed)
	settings_layer.visible = false
	ui_root.add_child(settings_layer)

	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	ui_root.add_child(hud_root)

	splash_layer = SplashSc.new()
	splash_layer.finished.connect(_on_splash_finished)
	ui_root.add_child(splash_layer)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_top = 16
	top.offset_right = -24
	top.offset_bottom = 70
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(top)

	var title := Label.new()
	title.text = "BATTLESHIP"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	top.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)

	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 26)
	status_label.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	top.add_child(status_label)

	fps_label = Label.new()
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -180
	fps_label.offset_top = 70
	fps_label.offset_right = -24
	fps_label.offset_bottom = 100
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.add_theme_color_override("font_color", Color(0.55, 0.75, 0.9, 0.85))
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(fps_label)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 24
	bottom.offset_top = -130
	bottom.offset_right = -24
	bottom.offset_bottom = -20
	bottom.add_theme_constant_override("separation", 10)
	hud_root.add_child(bottom)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 18)
	hint_label.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	bottom.add_child(hint_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	bottom.add_child(actions)

	btn_rotate = _make_button("Rotate (R)", _on_rotate)
	btn_random = _make_button("Random place", _on_random)
	btn_reset = _make_button("Reset ships", _on_reset_ships)
	btn_ready = _make_button("Ready", _on_ready)
	btn_again = _make_button("Play again", _on_again)
	btn_settings = _make_button("Settings", _on_menu_settings)
	btn_menu = _make_button("Menu", _show_menu)
	for b in [btn_rotate, btn_random, btn_reset, btn_ready, btn_again, btn_settings, btn_menu]:
		actions.add_child(b)

func _make_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(140, 42)
	b.pressed.connect(cb)
	return b

func _show_splash() -> void:
	phase = Phase.SPLASH
	player_turn = false
	menu_layer.visible = false
	hud_root.visible = false
	splash_layer.visible = true
	splash_layer.modulate.a = 1.0
	splash_layer.mouse_filter = Control.MOUSE_FILTER_STOP

func _on_splash_finished() -> void:
	_show_menu()

func _show_menu() -> void:
	phase = Phase.MENU
	player_turn = false
	splash_layer.visible = false
	settings_layer.visible = false
	menu_layer.visible = true
	hud_root.visible = false
	if menu_layer.has_method("set_difficulty_label"):
		menu_layer.set_difficulty_label(graphics.difficulty_name())
	player_view.set_hover(Vector2i(-1, -1))
	enemy_view.set_hover(Vector2i(-1, -1))

func _on_menu_play() -> void:
	menu_layer.visible = false
	settings_layer.visible = false
	hud_root.visible = true
	_start_placement()

func _on_menu_settings() -> void:
	if settings_layer.has_method("refresh"):
		settings_layer.refresh()
	settings_layer.visible = true
	settings_layer.move_to_front()
	if phase == Phase.MENU:
		menu_layer.visible = false

func _on_settings_closed() -> void:
	settings_layer.visible = false
	if phase == Phase.MENU:
		menu_layer.visible = true
		menu_layer.move_to_front()

func _on_graphics_changed() -> void:
	ai.set_difficulty(graphics.difficulty)
	if fps_label:
		fps_label.visible = graphics.show_fps
	if menu_layer and menu_layer.has_method("set_difficulty_label"):
		menu_layer.set_difficulty_label(graphics.difficulty_name())

func _on_menu_quit() -> void:
	get_tree().quit()

func _start_placement() -> void:
	phase = Phase.PLACE
	place_index = 0
	placing_horizontal = true
	player_board.clear()
	enemy_board.clear()
	ai.set_difficulty(graphics.difficulty)
	ai.reset()
	player_view.show_ships = true
	enemy_view.show_ships = false
	player_view.interactive = true
	enemy_view.interactive = false
	btn_rotate.visible = true
	btn_random.visible = true
	btn_reset.visible = true
	btn_ready.visible = true
	btn_ready.disabled = true
	btn_again.visible = false
	btn_menu.visible = true
	_set_status("Place your ships")
	_update_place_hint()
	player_view.refresh()
	enemy_view.refresh()

func _update_place_hint() -> void:
	if place_index >= ConstantsSc.FLEET.size():
		hint_label.text = "All ships placed. Press Ready to battle."
		btn_ready.disabled = false
		return
	var length: int = ConstantsSc.FLEET[place_index]
	var orient := "horizontal" if placing_horizontal else "vertical"
	hint_label.text = "Placing ship %d/%d — length %d (%s). Click your board, R to rotate." % [
		place_index + 1, ConstantsSc.FLEET.size(), length, orient
	]
	btn_ready.disabled = true

func _set_status(text: String) -> void:
	status_label.text = text

func _on_rotate() -> void:
	if phase != Phase.PLACE:
		return
	placing_horizontal = not placing_horizontal
	_update_place_hint()

func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.MENU or phase == Phase.SPLASH:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_on_rotate()
	elif event is InputEventMouseMotion:
		_handle_hover(event.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_click(mb.position)

func _ray_from_screen(screen_pos: Vector2) -> Dictionary:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return {}
	var t := (0.05 - from.y) / dir.y
	if t < 0.0:
		return {}
	return {"position": from + dir * t}

func _handle_hover(screen_pos: Vector2) -> void:
	var hit := _ray_from_screen(screen_pos)
	if hit.is_empty():
		player_view.set_hover(Vector2i(-1, -1))
		enemy_view.set_hover(Vector2i(-1, -1))
		return
	var world: Vector3 = hit["position"]
	if phase == Phase.PLACE:
		var cell: Vector2i = player_view.world_to_cell(world)
		player_view.set_hover(cell)
		enemy_view.set_hover(Vector2i(-1, -1))
	elif phase == Phase.BATTLE and player_turn:
		var cell: Vector2i = enemy_view.world_to_cell(world)
		enemy_view.set_hover(cell)
		player_view.set_hover(Vector2i(-1, -1))
	else:
		player_view.set_hover(Vector2i(-1, -1))
		enemy_view.set_hover(Vector2i(-1, -1))

func _handle_click(screen_pos: Vector2) -> void:
	var hit := _ray_from_screen(screen_pos)
	if hit.is_empty():
		return
	var world: Vector3 = hit["position"]
	if phase == Phase.PLACE:
		var cell: Vector2i = player_view.world_to_cell(world)
		if cell.x < 0 or place_index >= ConstantsSc.FLEET.size():
			return
		var length: int = ConstantsSc.FLEET[place_index]
		if player_board.place_ship(cell, length, placing_horizontal):
			place_index += 1
			player_view.refresh()
			_update_place_hint()
			if sfx:
				sfx.play("place", 0.05, -2.0)
	elif phase == Phase.BATTLE and player_turn:
		var cell: Vector2i = enemy_view.world_to_cell(world)
		if cell.x >= 0:
			_player_fire(cell)

func _on_random() -> void:
	if phase != Phase.PLACE:
		return
	player_board.auto_place_fleet()
	place_index = ConstantsSc.FLEET.size()
	player_view.refresh()
	_update_place_hint()
	if sfx:
		sfx.play("place", 0.04, -1.0)

func _on_reset_ships() -> void:
	if phase != Phase.PLACE:
		return
	player_board.clear()
	place_index = 0
	player_view.refresh()
	_update_place_hint()
	if sfx:
		sfx.play("ui_click", 0.04, -4.0)

func _on_ready() -> void:
	if phase != Phase.PLACE or place_index < ConstantsSc.FLEET.size():
		return
	enemy_board.auto_place_fleet()
	ai.set_difficulty(graphics.difficulty)
	ai.reset()
	phase = Phase.BATTLE
	player_turn = true
	player_view.interactive = false
	enemy_view.interactive = true
	btn_rotate.visible = false
	btn_random.visible = false
	btn_reset.visible = false
	btn_ready.visible = false
	btn_again.visible = false
	_set_status("Your shot · %s" % graphics.difficulty_name())
	hint_label.text = "Watch the shell • peg = miss • X = hit/sunk"
	player_view.refresh()
	enemy_view.refresh()
	if sfx:
		sfx.play("ui_click", 0.02, 0.0)
	_camera_punch(0.15)

func _on_again() -> void:
	_start_placement()

func _player_fire(pos: Vector2i) -> void:
	var result = enemy_board.fire(pos)
	if result == "invalid":
		return
	player_turn = false
	await _animated_shot(enemy_view, pos, result)
	match result:
		"miss":
			_set_status("Miss")
			hint_label.text = "Miss. Enemy is firing..."
			await get_tree().create_timer(0.25).timeout
			await _ai_turn()
		"hit":
			_set_status("Hit!")
			hint_label.text = "Hit! Fire again."
			player_turn = true
			_check_player_win()
		"sunk":
			_set_status("Ship sunk!")
			hint_label.text = "Enemy ship destroyed. Fire again."
			cam_shake = 0.45
			player_turn = true
			_check_player_win()

func _ai_turn() -> void:
	if phase != Phase.BATTLE:
		return
	var keep_firing := true
	while keep_firing and phase == Phase.BATTLE:
		var shot = ai.choose_shot(player_board)
		var result = player_board.fire(shot)
		ai.notify_result(shot, result, player_board)
		await _animated_shot(player_view, shot, result)
		match result:
			"miss":
				_set_status("Your shot")
				hint_label.text = "Enemy missed. Your turn."
				keep_firing = false
				player_turn = true
			"hit":
				_set_status("Enemy hit your ship!")
				hint_label.text = "Enemy keeps firing..."
				cam_shake = 0.3
				if player_board.all_sunk():
					_finish("enemy")
					return
			"sunk":
				_set_status("Enemy sank a ship!")
				hint_label.text = "Enemy keeps firing..."
				cam_shake = 0.55
				if player_board.all_sunk():
					_finish("enemy")
					return
			_:
				keep_firing = false
				player_turn = true

func _animated_shot(board_view, pos: Vector2i, result: String) -> void:
	var local: Vector3 = board_view._cell_world(pos)
	var to: Vector3 = board_view.to_global(local + Vector3(0, 0.4, 0))
	var from: Vector3 = camera.global_position + camera.global_transform.basis.z * -2.0 + Vector3(0, -1.5, 0)
	if board_view == player_view:
		from = enemy_view.global_position + Vector3(5, 4, 5)
	await fx.fire_shell(from, to, result)
	board_view.refresh()
	board_view.punch_cell(pos)
	_play_fx_impact(to, result)
	_camera_punch(0.22 if result != "miss" else 0.1)

func _play_fx_impact(world: Vector3, result: String) -> void:
	match result:
		"hit":
			fx.play_hit(world)
		"sunk":
			fx.play_sunk(world)
		"miss":
			fx.play_miss(world)

func _camera_punch(amount: float) -> void:
	cam_shake = maxf(cam_shake, amount)
	var tw := create_tween()
	var start_fov := camera.fov
	tw.tween_property(camera, "fov", start_fov - 2.5, 0.08)
	tw.tween_property(camera, "fov", start_fov, 0.18)

func _check_player_win() -> void:
	if enemy_board.all_sunk():
		_finish("player")

func _finish(who: String) -> void:
	phase = Phase.OVER
	player_turn = false
	enemy_view.show_ships = true
	enemy_view.refresh()
	btn_again.visible = true
	btn_menu.visible = true
	cam_shake = 0.7
	_camera_punch(0.35)
	if who == "player":
		_set_status("Victory!")
		hint_label.text = "You destroyed the enemy fleet."
		if sfx:
			sfx.play("victory", 0.0, 0.0)
	else:
		_set_status("Defeat")
		hint_label.text = "Your fleet is gone. Try again."
		if sfx:
			sfx.play("defeat", 0.0, 0.0)
