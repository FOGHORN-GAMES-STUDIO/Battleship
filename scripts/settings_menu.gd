extends Control

signal closed
signal graphics_changed

const GraphicsSettingsSc = preload("res://scripts/graphics_settings.gd")

var _graphics
var _quality_label: Label
var _fps_check: CheckButton

func setup(graphics) -> void:
	_graphics = graphics
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.12, 0.2, 0.96)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	box.add_child(title)

	var gfx_title := Label.new()
	gfx_title.text = "Graphics quality"
	gfx_title.add_theme_font_size_override("font_size", 18)
	gfx_title.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	box.add_child(gfx_title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)

	var prev := _btn("<", _cycle_quality.bind(-1))
	row.add_child(prev)

	_quality_label = Label.new()
	_quality_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quality_label.add_theme_font_size_override("font_size", 22)
	_quality_label.add_theme_color_override("font_color", Color(1, 1, 1))
	row.add_child(_quality_label)

	var next := _btn(">", _cycle_quality.bind(1))
	row.add_child(next)

	_fps_check = CheckButton.new()
	_fps_check.text = "Show FPS"
	_fps_check.button_pressed = _graphics.show_fps if _graphics else true
	_fps_check.toggled.connect(_on_fps_toggled)
	box.add_child(_fps_check)

	var tip := Label.new()
	tip.text = "Low — weak PCs   •   Medium — default   •   High — stronger GPUs"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(0.55, 0.7, 0.85))
	box.add_child(tip)

	var back := _btn("Back", func() -> void: closed.emit())
	back.custom_minimum_size = Vector2(0, 44)
	box.add_child(back)

	_refresh_quality_label()

func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(48, 40)
	b.pressed.connect(cb)
	return b

func _cycle_quality(dir: int) -> void:
	if _graphics == null:
		return
	_graphics.quality = wrapi(_graphics.quality + dir, 0, 3)
	_graphics.apply()
	_refresh_quality_label()
	graphics_changed.emit()

func _on_fps_toggled(on: bool) -> void:
	if _graphics == null:
		return
	_graphics.show_fps = on
	_graphics.save_settings()
	graphics_changed.emit()

func _refresh_quality_label() -> void:
	if _graphics == null or _quality_label == null:
		return
	_quality_label.text = _graphics.quality_name()
