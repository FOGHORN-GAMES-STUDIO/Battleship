extends Object

static func texture() -> Texture2D:
	# Prefer adapted (transparent) logo for overlays / splash
	for path in [
		"res://assets/ui/foghorn_logo_adapted.png",
		"res://assets/ui/foghorn_logo.png",
	]:
		var abs_path := ProjectSettings.globalize_path(path)
		if not FileAccess.file_exists(abs_path):
			continue
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	push_warning("Foghorn logo failed to load")
	return null
