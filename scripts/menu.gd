extends Control

signal play_pressed
signal settings_pressed
signal quit_pressed

const LogoUtilSc = preload("res://scripts/logo_util.gd")

var sfx
var _panel: VBoxContainer
var _diff_label: Label

func setup_audio(audio) -> void:
	sfx = audio

func set_difficulty_label(name: String) -> void:
	if _diff_label:
		_diff_label.text = "Difficulty: %s" % name

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	modulate.a = 0.0
	scale = Vector2(0.96, 0.96)
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.45)
	tw.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.06, 0.12, 0.82)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override("separation", 14)
	_panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(_panel)

	var logo := TextureRect.new()
	logo.texture = LogoUtilSc.texture()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(160, 160)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.add_child(logo)

	var title := Label.new()
	title.text = "BATTLESHIP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	_panel.add_child(title)

	var sub := Label.new()
	sub.text = "Sea Battle vs AI"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.65, 0.82, 0.95))
	_panel.add_child(sub)

	_diff_label = Label.new()
	_diff_label.text = "Difficulty: Medium"
	_diff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_label.add_theme_font_size_override("font_size", 15)
	_diff_label.add_theme_color_override("font_color", Color(0.77, 0.62, 0.29))
	_panel.add_child(_diff_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	_panel.add_child(spacer)

	_panel.add_child(_anim_btn("Play", func() -> void: play_pressed.emit()))
	_panel.add_child(_anim_btn("Settings", func() -> void: settings_pressed.emit()))
	_panel.add_child(_anim_btn("Quit", func() -> void: quit_pressed.emit()))

func _anim_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 22)
	b.mouse_entered.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.12).set_trans(Tween.TRANS_SINE)
		if sfx:
			sfx.play("ui_click", 0.08, -10.0)
	)
	b.mouse_exited.connect(func() -> void:
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)
	)
	b.pressed.connect(func() -> void:
		if sfx:
			sfx.play("ui_click", 0.03, -2.0)
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector2(0.96, 0.96), 0.06)
		tw.tween_property(b, "scale", Vector2.ONE, 0.1)
		cb.call()
	)
	b.resized.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
	)
	return b
