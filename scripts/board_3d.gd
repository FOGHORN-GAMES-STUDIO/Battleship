extends Node3D

signal cell_clicked(pos: Vector2i)

const C = preload("res://scripts/constants.gd")
const CELL_SHADER = preload("res://shaders/cell.gdshader")
const ShipMeshSc = preload("res://scripts/ship_mesh.gd")

const CELL_SIZE := 1.05
const CELL_GAP := 0.08
const STEP := CELL_SIZE + CELL_GAP

var model
var show_ships := false
var interactive := false
var title := ""

var _cells: Dictionary = {} # Vector2i -> MeshInstance3D
var _markers: Dictionary = {} # Vector2i -> Node3D
var _ships_root: Node3D
var _markers_root: Node3D
var _hover: MeshInstance3D
var _hover_pos := Vector2i(-1, -1)
var _label: Label3D
var _ship_nodes: Array[Node3D] = []
var _bob_t := 0.0

func setup(p_model, p_show_ships: bool, p_title: String) -> void:
	model = p_model
	show_ships = p_show_ships
	title = p_title
	_build()
	refresh()

func _build() -> void:
	for child in get_children():
		child.queue_free()
	_cells.clear()
	_markers.clear()
	_ship_nodes.clear()

	_label = Label3D.new()
	_label.text = title
	_label.font_size = 72
	_label.pixel_size = 0.012
	_label.modulate = Color(0.92, 0.97, 1.0)
	_label.outline_modulate = Color(0, 0, 0, 0.8)
	_label.outline_size = 8
	_label.position = Vector3(board_width() * 0.5 - STEP * 0.5, 2.0, -1.35)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_label)

	var frame := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(board_width() + 0.7, 0.28, board_width() + 0.7)
	frame.mesh = box
	frame.position = Vector3(board_width() * 0.5 - STEP * 0.5, -0.22, board_width() * 0.5 - STEP * 0.5)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.1, 0.14, 0.2)
	frame_mat.metallic = 0.65
	frame_mat.roughness = 0.4
	frame.material_override = frame_mat
	add_child(frame)

	for y in C.GRID_SIZE:
		for x in C.GRID_SIZE:
			var pos := Vector2i(x, y)
			var cell := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(CELL_SIZE, 0.22, CELL_SIZE)
			cell.mesh = mesh
			cell.position = _cell_world(pos)
			var mat := ShaderMaterial.new()
			mat.shader = CELL_SHADER
			cell.material_override = mat
			add_child(cell)
			_cells[pos] = cell

			if y == 0:
				var letter := Label3D.new()
				letter.text = String.chr(65 + x)
				letter.font_size = 48
				letter.pixel_size = 0.01
				letter.position = _cell_world(pos) + Vector3(0, 0.4, -0.78)
				letter.modulate = Color(0.85, 0.95, 1.0)
				letter.outline_size = 4
				add_child(letter)
			if x == 0:
				var num := Label3D.new()
				num.text = str(y + 1)
				num.font_size = 48
				num.pixel_size = 0.01
				num.position = _cell_world(pos) + Vector3(-0.82, 0.4, 0)
				num.modulate = Color(0.85, 0.95, 1.0)
				num.outline_size = 4
				add_child(num)

	_ships_root = Node3D.new()
	_ships_root.name = "Ships"
	add_child(_ships_root)

	_markers_root = Node3D.new()
	_markers_root.name = "Markers"
	add_child(_markers_root)

	_hover = MeshInstance3D.new()
	var hmesh := BoxMesh.new()
	hmesh.size = Vector3(CELL_SIZE * 1.08, 0.1, CELL_SIZE * 1.08)
	_hover.mesh = hmesh
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1, 1, 1, 0.4)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.emission_enabled = true
	hmat.emission = Color(0.7, 0.95, 1.0)
	hmat.emission_energy_multiplier = 2.5
	_hover.material_override = hmat
	_hover.visible = false
	add_child(_hover)

func _process(delta: float) -> void:
	_bob_t += delta
	for i in _ship_nodes.size():
		var ship := _ship_nodes[i]
		if not is_instance_valid(ship):
			continue
		if bool(ship.get_meta("sunk", false)):
			continue
		var base_y := float(ship.get_meta("base_y", ship.position.y))
		ship.position.y = base_y + sin(_bob_t * 1.6 + i * 0.7) * 0.035
		ship.rotation_degrees.z = sin(_bob_t * 1.2 + i) * 1.8
		ship.rotation_degrees.x = cos(_bob_t * 1.05 + i * 0.5) * 1.2

func board_width() -> float:
	return C.GRID_SIZE * STEP - CELL_GAP

func _cell_world(pos: Vector2i) -> Vector3:
	return Vector3(pos.x * STEP, 0.05, pos.y * STEP)

func punch_cell(pos: Vector2i) -> void:
	if not _cells.has(pos):
		return
	var cell: MeshInstance3D = _cells[pos]
	var tw := create_tween()
	tw.tween_property(cell, "scale", Vector3(1.18, 1.35, 1.18), 0.08).set_trans(Tween.TRANS_BACK)
	tw.tween_property(cell, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_SINE)

func refresh() -> void:
	if model == null:
		return
	for pos in _cells.keys():
		var value: int = model.get_cell(pos)
		_paint_cell(pos, value)
		_sync_marker(pos, value)
	_rebuild_ships()

func _paint_cell(pos: Vector2i, value: int) -> void:
	var cell: MeshInstance3D = _cells[pos]
	var mat: ShaderMaterial = cell.material_override
	var checker := (pos.x + pos.y) % 2 == 0
	var base := Color(0.1, 0.34, 0.5) if checker else Color(0.07, 0.26, 0.42)
	match value:
		C.CELL_SHIP:
			if show_ships:
				mat.set_shader_parameter("albedo_color", Color(0.35, 0.45, 0.55))
				mat.set_shader_parameter("emission_energy", 0.0)
			else:
				mat.set_shader_parameter("albedo_color", base)
				mat.set_shader_parameter("emission_energy", 0.0)
			mat.set_shader_parameter("pulse_speed", 0.0)
		C.CELL_MISS:
			mat.set_shader_parameter("albedo_color", Color(0.28, 0.42, 0.55))
			mat.set_shader_parameter("emission_color", Color(0.45, 0.65, 0.85))
			mat.set_shader_parameter("emission_energy", 0.35)
			mat.set_shader_parameter("pulse_speed", 0.0)
		C.CELL_HIT:
			mat.set_shader_parameter("albedo_color", Color(0.75, 0.32, 0.12))
			mat.set_shader_parameter("emission_color", Color(0.9, 0.35, 0.08))
			mat.set_shader_parameter("emission_energy", 1.1)
			mat.set_shader_parameter("pulse_speed", 0.0)
		C.CELL_SUNK:
			mat.set_shader_parameter("albedo_color", Color(0.55, 0.12, 0.12))
			mat.set_shader_parameter("emission_color", Color(0.7, 0.12, 0.08))
			mat.set_shader_parameter("emission_energy", 1.4)
			mat.set_shader_parameter("pulse_speed", 0.0)
		_:
			mat.set_shader_parameter("albedo_color", base)
			mat.set_shader_parameter("emission_energy", 0.0)
			mat.set_shader_parameter("pulse_speed", 0.0)

func _sync_marker(pos: Vector2i, value: int) -> void:
	var need := value == C.CELL_MISS or value == C.CELL_HIT or value == C.CELL_SUNK
	if _markers.has(pos):
		var existing: Node3D = _markers[pos]
		if existing.get_meta("kind", -1) == value:
			return
		existing.queue_free()
		_markers.erase(pos)
	if not need:
		return
	var marker := _make_marker(value)
	marker.position = _cell_world(pos) + Vector3(0, 0.35, 0)
	marker.set_meta("kind", value)
	marker.scale = Vector3(0.05, 0.05, 0.05)
	_markers_root.add_child(marker)
	_markers[pos] = marker
	var tw := create_tween()
	tw.tween_property(marker, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if value == C.CELL_HIT or value == C.CELL_SUNK:
		tw.parallel().tween_property(marker, "position:y", marker.position.y + 0.15, 0.12)
		tw.tween_property(marker, "position:y", _cell_world(pos).y + 0.35, 0.16)

func _make_marker(value: int) -> Node3D:
	var root := Node3D.new()
	match value:
		C.CELL_MISS:
			var peg := MeshInstance3D.new()
			var peg_mesh := CylinderMesh.new()
			peg_mesh.top_radius = 0.1
			peg_mesh.bottom_radius = 0.12
			peg_mesh.height = 0.42
			peg_mesh.radial_segments = 10
			peg.mesh = peg_mesh
			peg.position = Vector3(0, 0.24, 0)
			var peg_mat := StandardMaterial3D.new()
			peg_mat.albedo_color = Color(0.82, 0.88, 0.95)
			peg_mat.emission_enabled = true
			peg_mat.emission = Color(0.55, 0.7, 0.85)
			peg_mat.emission_energy_multiplier = 0.35
			peg.material_override = peg_mat
			root.add_child(peg)
		C.CELL_HIT, C.CELL_SUNK:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.85, 0.28, 0.12) if value == C.CELL_HIT else Color(0.65, 0.1, 0.1)
			mat.emission_enabled = true
			mat.emission = Color(0.8, 0.25, 0.08)
			mat.emission_energy_multiplier = 0.7 if value == C.CELL_HIT else 0.9
			mat.roughness = 0.45
			for angle in [45.0, -45.0]:
				var bar := MeshInstance3D.new()
				var bar_mesh := BoxMesh.new()
				bar_mesh.size = Vector3(0.78, 0.1, 0.12)
				bar.mesh = bar_mesh
				bar.rotation_degrees = Vector3(0, angle, 0)
				bar.position = Vector3(0, 0.3, 0)
				bar.material_override = mat
				root.add_child(bar)
	return root

func _rebuild_ships() -> void:
	if not show_ships or model == null:
		for child in _ships_root.get_children():
			child.queue_free()
		_ship_nodes.clear()
		return
	var fingerprint := ""
	for ship in model.ships:
		var cells: Array = ship["cells"]
		if cells.is_empty():
			continue
		fingerprint += "%s:%s;" % [str(cells), str(ship["sunk"])]
	if fingerprint == str(get_meta("ships_fp", "")) and not _ship_nodes.is_empty():
		return
	set_meta("ships_fp", fingerprint)
	for child in _ships_root.get_children():
		child.queue_free()
	_ship_nodes.clear()
	for ship in model.ships:
		var cells: Array = ship["cells"]
		if cells.is_empty():
			continue
		_spawn_ship_mesh(cells, bool(ship["sunk"]))

func _spawn_ship_mesh(cells: Array, sunk: bool) -> void:
	var min_p: Vector2i = cells[0]
	var max_p: Vector2i = cells[0]
	for c in cells:
		min_p = Vector2i(mini(min_p.x, c.x), mini(min_p.y, c.y))
		max_p = Vector2i(maxi(max_p.x, c.x), maxi(max_p.y, c.y))
	var horizontal := max_p.x != min_p.x
	var length := cells.size()
	var ship: Node3D = ShipMeshSc.create(length, horizontal, sunk, STEP, CELL_SIZE)
	var center := (Vector3(min_p.x, 0, min_p.y) + Vector3(max_p.x, 0, max_p.y)) * 0.5
	var y := 0.42
	ship.position = Vector3(center.x * STEP, y, center.z * STEP)
	ship.set_meta("base_y", y if not sunk else -0.9)
	ship.set_meta("sunk", sunk)
	ship.scale = Vector3(0.01, 0.01, 0.01)
	_ships_root.add_child(ship)
	_ship_nodes.append(ship)
	var tw := create_tween()
	tw.tween_property(ship, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if sunk:
		ship.rotation_degrees.z = 0.0
		tw.parallel().tween_property(ship, "position:y", -0.9, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(ship, "rotation_degrees:z", 28.0 if horizontal else -22.0, 0.85)

func set_hover(pos: Vector2i) -> void:
	_hover_pos = pos
	if pos.x < 0:
		_hover.visible = false
		return
	_hover.visible = true
	_hover.position = _cell_world(pos) + Vector3(0, 0.22, 0)

func world_to_cell(world: Vector3) -> Vector2i:
	var local := to_local(world)
	var x := int(floor((local.x + CELL_SIZE * 0.5) / STEP))
	var y := int(floor((local.z + CELL_SIZE * 0.5) / STEP))
	if x < 0 or y < 0 or x >= C.GRID_SIZE or y >= C.GRID_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(x, y)
