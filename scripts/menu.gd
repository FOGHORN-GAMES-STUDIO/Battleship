extends Control

signal play_pressed
signal settings_pressed
signal quit_pressed

const LogoUtilSc = preload("res://scripts/logo_util.gd")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.06, 0.12, 0.82)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 14)
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)

	var logo := TextureRect.new()
	logo.texture = LogoUtilSc.texture()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(160, 160)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(logo)

	var title := Label.new()
	title.text = "BATTLESHIP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	panel.add_child(title)

	var sub := Label.new()
	sub.text = "Sea Battle vs AI"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.65, 0.82, 0.95))
	panel.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	panel.add_child(spacer)

	var play := _btn("Play")
	play.pressed.connect(func() -> void: play_pressed.emit())
	panel.add_child(play)

	var settings := _btn("Settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	panel.add_child(settings)

	var quit := _btn("Quit")
	quit.pressed.connect(func() -> void: quit_pressed.emit())
	panel.add_child(quit)

func _btn(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 22)
	return b
