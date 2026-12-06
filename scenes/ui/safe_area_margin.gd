class_name SafeAreaMargin
extends MarginContainer
## Marge plein écran qui garde son contenu hors de l'encoche, de la caméra
## et des barres système (safe area), plus une marge fixe.

const SCREEN_MARGIN: int = 16


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


func _apply_safe_area() -> void:
	var insets: Dictionary = {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if OS.has_feature("mobile"):
		var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var visible_size: Vector2 = get_viewport().get_visible_rect().size
		if window_size.x > 0.0 and window_size.y > 0.0 and safe.size.x > 0.0 and safe.size.y > 0.0:
			var scale_factor: Vector2 = visible_size / window_size
			insets["left"] = maxf(0.0, safe.position.x) * scale_factor.x
			insets["top"] = maxf(0.0, safe.position.y) * scale_factor.y
			insets["right"] = maxf(0.0, window_size.x - safe.end.x) * scale_factor.x
			insets["bottom"] = maxf(0.0, window_size.y - safe.end.y) * scale_factor.y
	for side: String in insets:
		add_theme_constant_override("margin_" + side, SCREEN_MARGIN + ceili(float(insets[side])))
