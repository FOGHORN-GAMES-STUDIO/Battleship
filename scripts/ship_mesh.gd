extends Node3D
## Loads Blender GLB ships when present; otherwise builds a solid procedural fallback.

const SHIP_SHADER = preload("res://shaders/ship.gdshader")
const GLB_PATHS := {
	1: "res://assets/ships/ship_1.glb",
	2: "res://assets/ships/ship_2.glb",
	3: "res://assets/ships/ship_3.glb",
	4: "res://assets/ships/ship_4.glb",
}

static func create(length: int, horizontal: bool, sunk: bool, step: float, cell_size: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Ship_%d" % length

	var packed: PackedScene = _try_load_glb(length)
	if packed != null:
		var inst := packed.instantiate() as Node3D
		if inst != null:
			_normalize_glb(inst, length, step, cell_size)
			if sunk:
				_tint_sunk(inst)
				inst.rotation_degrees.z += 8.0
				inst.position.y -= 0.04
			if not horizontal:
				root.rotation_degrees.y = 90.0
			root.add_child(inst)
			return root

	# Procedural fallback
	var procedural: Node3D = _build_procedural(length, sunk, step, cell_size)
	if not horizontal:
		procedural.rotation_degrees.y = 90.0
	root.add_child(procedural)
	return root

static func _try_load_glb(length: int) -> PackedScene:
	var path: String = GLB_PATHS.get(clampi(length, 1, 4), "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is PackedScene:
		return res as PackedScene
	return null

static func _normalize_glb(node: Node3D, length: int, step: float, cell_size: float) -> void:
	# Fit model into the grid footprint and sit ON the board (not under it).
	var target_len := length * step - step * 0.22
	var target_beam := cell_size * 0.55
	var sx := target_len / maxf(float(length) * 0.95, 0.1)
	var sy := target_beam / 0.52
	var s := minf(sx, sy)
	node.scale = Vector3(s, s, s)
	node.position = Vector3.ZERO
	var aabb := _mesh_aabb(node)
	# After scale, lift so the keel rests on the deck surface.
	var min_y := aabb.position.y * s
	node.position.y = -min_y + 0.02

static func _mesh_aabb(node: Node) -> AABB:
	var result := AABB()
	var has := false
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			result = mi.mesh.get_aabb()
			has = true
	for child in node.get_children():
		var child_aabb := _mesh_aabb(child)
		if child_aabb.size != Vector3.ZERO or child_aabb.position != Vector3.ZERO:
			if child is Node3D:
				var xf: Transform3D = (child as Node3D).transform
				child_aabb = xf * child_aabb
			if has:
				result = result.merge(child_aabb)
			else:
				result = child_aabb
				has = true
	return result

static func _tint_sunk(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.32, 0.08, 0.08)
		mat.metallic = 0.45
		mat.roughness = 0.6
		mat.emission_enabled = true
		mat.emission = Color(0.45, 0.05, 0.02)
		mat.emission_energy_multiplier = 0.4
		mi.material_override = mat
	for child in node.get_children():
		_tint_sunk(child)

static func _build_procedural(length: int, sunk: bool, step: float, cell_size: float) -> Node3D:
	var root := Node3D.new()
	var hull_mat := ShaderMaterial.new()
	hull_mat.shader = SHIP_SHADER
	if sunk:
		hull_mat.set_shader_parameter("hull_color", Color(0.28, 0.07, 0.07))
		hull_mat.set_shader_parameter("accent_color", Color(0.55, 0.12, 0.08))
	else:
		hull_mat.set_shader_parameter("hull_color", Color(0.78, 0.82, 0.88))
		hull_mat.set_shader_parameter("accent_color", Color(0.12, 0.38, 0.62))

	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color(0.18, 0.22, 0.28) if not sunk else Color(0.25, 0.08, 0.08)
	deck_mat.metallic = 0.55
	deck_mat.roughness = 0.4

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.15, 0.45, 0.75) if not sunk else Color(0.45, 0.1, 0.08)
	accent_mat.metallic = 0.7
	accent_mat.roughness = 0.3

	var span := length * step - step * 0.18
	var beam := cell_size * 0.55
	var hull_h := 0.38

	var hull := MeshInstance3D.new()
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(span * 0.86, hull_h, beam)
	hull.mesh = hull_mesh
	hull.position = Vector3(0, hull_h * 0.5, 0)
	hull.material_override = hull_mat
	root.add_child(hull)

	var bow := MeshInstance3D.new()
	var bow_mesh := BoxMesh.new()
	bow_mesh.size = Vector3(span * 0.18, hull_h * 0.85, beam * 0.72)
	bow.mesh = bow_mesh
	bow.position = Vector3(span * 0.42, hull_h * 0.42, 0)
	bow.rotation_degrees = Vector3(0, 0, -12)
	bow.material_override = hull_mat
	root.add_child(bow)

	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(span * 0.78, 0.06, beam * 0.82)
	deck.mesh = deck_mesh
	deck.position = Vector3(0, hull_h + 0.02, 0)
	deck.material_override = deck_mat
	root.add_child(deck)

	if length >= 2:
		var bridge := MeshInstance3D.new()
		var bridge_mesh := BoxMesh.new()
		bridge_mesh.size = Vector3(minf(0.55, span * 0.28), 0.42, beam * 0.55)
		bridge.mesh = bridge_mesh
		bridge.position = Vector3(-span * 0.12, hull_h + 0.28, 0)
		bridge.material_override = accent_mat
		root.add_child(bridge)

	if length >= 3:
		var funnel := MeshInstance3D.new()
		var funnel_mesh := CylinderMesh.new()
		funnel_mesh.top_radius = 0.08
		funnel_mesh.bottom_radius = 0.11
		funnel_mesh.height = 0.55
		funnel.mesh = funnel_mesh
		funnel.position = Vector3(-span * 0.02, hull_h + 0.55, 0)
		funnel.material_override = accent_mat
		root.add_child(funnel)

	var turret_count := clampi(length, 1, 3)
	for i in turret_count:
		var t := MeshInstance3D.new()
		var tmesh := CylinderMesh.new()
		tmesh.top_radius = 0.14
		tmesh.bottom_radius = 0.16
		tmesh.height = 0.14
		t.mesh = tmesh
		var x_off := span * (0.25 - i * 0.25)
		t.position = Vector3(x_off, hull_h + 0.14, 0)
		t.material_override = deck_mat
		root.add_child(t)
		var barrel := MeshInstance3D.new()
		var bmesh := CylinderMesh.new()
		bmesh.top_radius = 0.03
		bmesh.bottom_radius = 0.04
		bmesh.height = 0.4
		barrel.mesh = bmesh
		barrel.rotation_degrees = Vector3(0, 0, 90)
		barrel.position = t.position + Vector3(0.22, 0.02, 0)
		barrel.material_override = accent_mat
		root.add_child(barrel)

	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(span * 0.84, 0.05, beam * 1.02)
	stripe.mesh = stripe_mesh
	stripe.position = Vector3(0, 0.12, 0)
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.85, 0.55, 0.12) if not sunk else Color(0.4, 0.15, 0.05)
	stripe.material_override = stripe_mat
	root.add_child(stripe)

	if sunk:
		root.rotation_degrees.z += 8.0
		root.position.y -= 0.03
	return root
