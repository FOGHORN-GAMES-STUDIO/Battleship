extends Control

signal closed
signal graphics_changed

var _graphics
var _quality_opt: OptionButton
var _window_opt: OptionButton
var _diff_opt: OptionButton
var _vsync_check: CheckButton
var _fps_check: CheckButton
var _sway_check: CheckButton
var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _master_val: Label
var _music_val: Label
var _sfx_val: Label

func setup(graphics) -> void:
	_graphics = graphics
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	_build()
	_sync_from_settings()

func _build() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			closed.emit()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.11, 0.18, 0.98)
	style.border_color = Color(0.2, 0.4, 0.55, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	box.add_child(title)

	box.add_child(_section("Gameplay"))
	_diff_opt = OptionButton.new()
	_diff_opt.add_item("Easy — forgiving AI", 0)
	_diff_opt.add_item("Medium — hunt & target", 1)
	_diff_opt.add_item("Hard — probability hunt", 2)
	_diff_opt.item_selected.connect(_on_difficulty_selected)
	box.add_child(_labeled_row("Difficulty", _diff_opt))

	box.add_child(_section("Display"))
	_window_opt = OptionButton.new()
	_window_opt.add_item("Windowed", 0)
	_window_opt.add_item("Borderless", 1)
	_window_opt.add_item("Fullscreen", 2)
	_window_opt.item_selected.connect(_on_window_selected)
	box.add_child(_labeled_row("Window mode", _window_opt))

	_vsync_check = CheckButton.new()
	_vsync_check.text = "VSync"
	_vsync_check.toggled.connect(_on_vsync)
	box.add_child(_vsync_check)

	box.add_child(_section("Graphics"))
	var vulkan := Label.new()
	vulkan.text = _graphics.renderer_info() if _graphics else "Vulkan · Forward+"
	vulkan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vulkan.add_theme_font_size_override("font_size", 13)
	vulkan.add_theme_color_override("font_color", Color(0.55, 0.85, 0.7))
	box.add_child(vulkan)

	_quality_opt = OptionButton.new()
	_quality_opt.add_item("Low — weak PCs", 0)
	_quality_opt.add_item("Medium — recommended", 1)
	_quality_opt.add_item("High — stronger GPUs", 2)
	_quality_opt.item_selected.connect(_on_quality_selected)
	box.add_child(_labeled_row("Quality", _quality_opt))

	_fps_check = CheckButton.new()
	_fps_check.text = "Show FPS"
	_fps_check.toggled.connect(_on_fps)
	box.add_child(_fps_check)

	_sway_check = CheckButton.new()
	_sway_check.text = "Camera sway"
	_sway_check.toggled.connect(_on_sway)
	box.add_child(_sway_check)

	box.add_child(_section("Audio"))
	var master_row := _slider_row("Master", _on_master)
	_master_slider = master_row["slider"]
	_master_val = master_row["value"]
	box.add_child(master_row["row"])

	var music_row := _slider_row("Music", _on_music)
	_music_slider = music_row["slider"]
	_music_val = music_row["value"]
	box.add_child(music_row["row"])

	var sfx_row := _slider_row("SFX", _on_sfx)
	_sfx_slider = sfx_row["slider"]
	_sfx_val = sfx_row["value"]
	box.add_child(sfx_row["row"])

	var tip := Label.new()
	tip.text = "Settings are saved automatically."
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 13)
	tip.add_theme_color_override("font_color", Color(0.55, 0.7, 0.82))
	box.add_child(tip)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(actions)

	var reset := _btn("Reset defaults", _on_reset)
	reset.custom_minimum_size = Vector2(160, 42)
	actions.add_child(reset)

	var back := _btn("Back", func() -> void: closed.emit())
	back.custom_minimum_size = Vector2(140, 42)
	actions.add_child(back)

func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.77, 0.62, 0.29))
	return l

func _labeled_row(label_text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(140, 0)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row

func _slider_row(label_text: String, cb: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(80, 0)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	row.add_child(l)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(180, 24)
	slider.value_changed.connect(cb)
	row.add_child(slider)
	var val := Label.new()
	val.custom_minimum_size = Vector2(48, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 15)
	val.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	row.add_child(val)
	return {"row": row, "slider": slider, "value": val}

func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b

func _sync_from_settings() -> void:
	if _graphics == null:
		return
	_quality_opt.select(_graphics.quality)
	_window_opt.select(_graphics.window_mode)
	_diff_opt.select(_graphics.difficulty)
	_vsync_check.button_pressed = _graphics.vsync_enabled
	_fps_check.button_pressed = _graphics.show_fps
	_sway_check.button_pressed = _graphics.camera_sway
	_master_slider.value = _graphics.master_volume
	_music_slider.value = _graphics.music_volume
	_sfx_slider.value = _graphics.sfx_volume
	_set_pct(_master_val, _graphics.master_volume)
	_set_pct(_music_val, _graphics.music_volume)
	_set_pct(_sfx_val, _graphics.sfx_volume)

func _set_pct(label: Label, v: float) -> void:
	label.text = "%d%%" % int(round(v * 100.0))

func _apply_and_notify() -> void:
	_graphics.apply()
	graphics_changed.emit()

func _on_quality_selected(idx: int) -> void:
	_graphics.quality = idx
	_apply_and_notify()

func _on_difficulty_selected(idx: int) -> void:
	_graphics.difficulty = idx
	_apply_and_notify()

func _on_window_selected(idx: int) -> void:
	_graphics.window_mode = idx
	_apply_and_notify()

func _on_vsync(on: bool) -> void:
	_graphics.vsync_enabled = on
	_apply_and_notify()

func _on_fps(on: bool) -> void:
	_graphics.show_fps = on
	_apply_and_notify()

func _on_sway(on: bool) -> void:
	_graphics.camera_sway = on
	_apply_and_notify()

func _on_master(v: float) -> void:
	_graphics.master_volume = v
	_set_pct(_master_val, v)
	_apply_and_notify()

func _on_music(v: float) -> void:
	_graphics.music_volume = v
	_set_pct(_music_val, v)
	_apply_and_notify()

func _on_sfx(v: float) -> void:
	_graphics.sfx_volume = v
	_set_pct(_sfx_val, v)
	_apply_and_notify()

func _on_reset() -> void:
	_graphics.reset_defaults()
	_sync_from_settings()
	graphics_changed.emit()

func refresh() -> void:
	_sync_from_settings()
