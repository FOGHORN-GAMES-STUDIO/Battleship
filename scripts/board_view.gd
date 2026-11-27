class_name BoardView
extends Control

signal cell_pressed(pos: Vector2i)
signal cell_hovered(pos: Vector2i)

const C = preload("res://scripts/constants.gd")
const CELL := 36
const GAP := 2
const LABEL := 22

var model
var show_ships := false
var interactive := false
var hover_pos := Vector2i(-1, -1)
var preview_cells: Array[Vector2i] = []
var preview_valid := false
var title_text := ""

var _title: Label
var _grid_origin := Vector2(LABEL, LABEL + 8)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(
		LABEL + C.GRID_SIZE * (CELL + GAP) + 8,
		LABEL + 28 + C.GRID_SIZE * (CELL + GAP) + 8
	)
	_title = Label.new()
	_title.position = Vector2(LABEL, 0)
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", Color(0.85, 0.93, 1.0))
	add_child(_title)
	_update_title()

func setup(p_model, p_show_ships: bool, p_title: String) -> void:
	model = p_model
	show_ships = p_show_ships
	title_text = p_title
	_update_title()
	queue_redraw()

func set_preview(cells: Array[Vector2i], valid: bool) -> void:
	preview_cells = cells
	preview_valid = valid
	queue_redraw()

func clear_preview() -> void:
	preview_cells.clear()
	queue_redraw()

func refresh() -> void:
	_update_title()
	queue_redraw()

func _update_title() -> void:
	if _title:
		_title.text = title_text

func _cell_rect(pos: Vector2i) -> Rect2:
	var o := _grid_origin
	return Rect2(
		o.x + pos.x * (CELL + GAP),
		o.y + pos.y * (CELL + GAP),
		CELL,
		CELL
	)

func _pos_from_mouse(local: Vector2) -> Vector2i:
	var rel := local - _grid_origin
	if rel.x < 0 or rel.y < 0:
		return Vector2i(-1, -1)
	var x := int(rel.x / (CELL + GAP))
	var y := int(rel.y / (CELL + GAP))
	if x < 0 or y < 0 or x >= C.GRID_SIZE or y >= C.GRID_SIZE:
		return Vector2i(-1, -1)
	var in_cell_x := fmod(rel.x, CELL + GAP) <= CELL
	var in_cell_y := fmod(rel.y, CELL + GAP) <= CELL
	if not in_cell_x or not in_cell_y:
		return Vector2i(-1, -1)
	return Vector2i(x, y)

func _draw() -> void:
	if model == null:
		return

	var font := ThemeDB.fallback_font
	for i in C.GRID_SIZE:
		var letter := String.chr(65 + i)
		var col_x := _grid_origin.x + i * (CELL + GAP) + CELL * 0.35
		draw_string(font, Vector2(col_x, _grid_origin.y - 6), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.85, 1.0, 0.85))
		var row_y := _grid_origin.y + i * (CELL + GAP) + CELL * 0.7
		draw_string(font, Vector2(4, row_y), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.85, 1.0, 0.85))

	for y in C.GRID_SIZE:
		for x in C.GRID_SIZE:
			var pos := Vector2i(x, y)
			var rect := _cell_rect(pos)
			var value: int = model.get_cell(pos)
			var color := _color_for(value, pos)
			draw_rect(rect, color)
			draw_rect(rect, Color(0.15, 0.35, 0.55, 0.9), false, 1.0)

	for pos in preview_cells:
		if not model.in_bounds(pos):
			continue
		var rect := _cell_rect(pos)
		var c := Color(0.3, 0.9, 0.45, 0.45) if preview_valid else Color(0.95, 0.25, 0.25, 0.45)
		draw_rect(rect, c)

	if hover_pos.x >= 0:
		draw_rect(_cell_rect(hover_pos), Color(1, 1, 1, 0.85), false, 2.0)

func _color_for(value: int, pos: Vector2i) -> Color:
	var base := Color(0.08, 0.28, 0.45) if (pos.x + pos.y) % 2 == 0 else Color(0.07, 0.24, 0.40)
	match value:
		C.CELL_SHIP:
			if show_ships:
				return Color(0.72, 0.78, 0.86)
			return base
		C.CELL_MISS:
			return Color(0.12, 0.18, 0.28)
		C.CELL_HIT:
			return Color(0.85, 0.45, 0.18)
		C.CELL_SUNK:
			return Color(0.75, 0.15, 0.18)
		_:
			return base

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var pos := _pos_from_mouse((event as InputEventMouseMotion).position)
		if pos != hover_pos:
			hover_pos = pos
			cell_hovered.emit(pos)
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and interactive:
			var pos := _pos_from_mouse(mb.position)
			if pos.x >= 0:
				cell_pressed.emit(pos)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		hover_pos = Vector2i(-1, -1)
		cell_hovered.emit(hover_pos)
		queue_redraw()
