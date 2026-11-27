extends Object

static func texture() -> Texture2D:
	# Prefer adapted (transparent) logo for overlays / splash.
	# Must use ResourceLoader / load() so it works inside exported .pck builds.
	for path in [
		"res://assets/ui/foghorn_logo_adapted.png",
		"res://assets/ui/foghorn_logo.png",
	]:
		if ResourceLoader.exists(path):
			var tex = load(path)
			if tex is Texture2D:
				return tex
	push_warning("Foghorn logo failed to load")
	return null
