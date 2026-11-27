extends Control
## Two-step intro: Godot Engine card → adapted Foghorn logo → menu.

signal finished

const LogoUtilSc = preload("res://scripts/logo_util.gd")

var _bg: ColorRect
var _godot_card: Control
var _foghorn_card: Control
var _done := false
var _tween: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_play()

func _build() -> void:
	_bg = ColorRect.new()
	_bg.color = Color(0.09, 0.10, 0.12)
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_godot_card = _make_godot_card()
	add_child(_godot_card)

	_foghorn_card = _make_foghorn_card()
	_foghorn_card.modulate.a = 0.0
	_foghorn_card.visible = false
	add_child(_foghorn_card)

	var hint := Label.new()
	hint.name = "Hint"
	hint.text = "Click to skip"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(PRESET_BOTTOM_WIDE)
	hint.offset_top = -56
	hint.offset_bottom = -22
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

func _make_godot_card() -> Control:
	var root := CenterContainer.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(box)

	# Simple Godot-like robot mark (vector-ish with panels)
	var icon := Panel.new()
	icon.custom_minimum_size = Vector2(120, 120)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.27, 0.55, 0.88)
	style.corner_radius_top_left = 28
	style.corner_radius_top_right = 28
	style.corner_radius_bottom_left = 28
	style.corner_radius_bottom_right = 28
	icon.add_theme_stylebox_override("panel", style)
	box.add_child(icon)

	var eyes := HBoxContainer.new()
	eyes.alignment = BoxContainer.ALIGNMENT_CENTER
	eyes.add_theme_constant_override("separation", 28)
	eyes.set_anchors_preset(PRESET_CENTER)
	eyes.position = Vector2(28, 42)
	eyes.size = Vector2(64, 24)
	icon.add_child(eyes)
	for _i in 2:
		var eye := ColorRect.new()
		eye.custom_minimum_size = Vector2(18, 18)
		eye.color = Color(0.95, 0.97, 1.0)
		eyes.add_child(eye)

	var title := Label.new()
	title.text = "Godot Engine"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.9, 0.93, 0.98))
	box.add_child(title)

	var sub := Label.new()
	sub.text = "Made with Godot"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.55, 0.7, 0.9))
	box.add_child(sub)
	return root

func _make_foghorn_card() -> Control:
	var root := CenterContainer.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(box)

	var logo := TextureRect.new()
	logo.texture = LogoUtilSc.texture()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(420, 420)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(logo)

	var presents := Label.new()
	presents.text = "presents"
	presents.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	presents.add_theme_font_size_override("font_size", 18)
	presents.add_theme_color_override("font_color", Color(0.77, 0.62, 0.29, 0.9))
	box.add_child(presents)
	return root

func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and event.pressed:
		_end_now()
	elif event is InputEventKey and event.pressed:
		_end_now()

func _play() -> void:
	# Phase 1: Godot card on dark gray
	_bg.color = Color(0.09, 0.10, 0.12)
	_godot_card.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_godot_card, "modulate:a", 1.0, 0.55)
	_tween.tween_interval(1.25)
	_tween.tween_property(_godot_card, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(_switch_to_foghorn)
	_tween.tween_property(_foghorn_card, "modulate:a", 1.0, 0.65)
	_tween.tween_interval(1.45)
	_tween.tween_property(_foghorn_card, "modulate:a", 0.0, 0.5)
	_tween.tween_property(_bg, "modulate:a", 0.0, 0.35)
	_tween.tween_callback(_emit_finished)

func _switch_to_foghorn() -> void:
	_godot_card.visible = false
	_foghorn_card.visible = true
	_bg.color = Color(0.004, 0.082, 0.188)

func _end_now() -> void:
	if _done:
		return
	if _tween:
		_tween.kill()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(_emit_finished)

func _emit_finished() -> void:
	if _done:
		return
	_done = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()
