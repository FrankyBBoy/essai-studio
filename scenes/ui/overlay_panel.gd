class_name OverlayPanel
extends Control
## Base des écrans superposés : fond assombri, panneau centré, contenu vertical.

const TITLE_FONT_SIZE: int = 40
const BODY_FONT_SIZE: int = 30
const BUTTON_HEIGHT: int = 120
const FADE_SECONDS: float = 0.18

var content: VBoxContainer
var _panel: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(600, 0)
	center.add_child(_panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 32)
	_panel.add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	margin.add_child(content)
	hide()
	visibility_changed.connect(_on_visibility_changed)


## Apparition en fondu, le panneau grossit légèrement.
func _on_visibility_changed() -> void:
	if not visible:
		return
	modulate = Color(1, 1, 1, 0)
	_panel.pivot_offset = _panel.size / 2.0
	_panel.scale = Vector2(0.92, 0.92)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate", Color.WHITE, FADE_SECONDS)
	tween.tween_property(_panel, "scale", Vector2.ONE, FADE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func clear_content() -> void:
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()


func add_title(text_value: String) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	label.add_theme_font_override("font", AppTheme.bold_font())
	content.add_child(label)
	return label


func add_text(text_value: String) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(540, 0)
	label.add_theme_font_size_override("font_size", BODY_FONT_SIZE)
	content.add_child(label)
	return label


## with_click : joue le son de clic (désactivé quand l'écran joue son propre son).
func add_button(text_value: String, with_click: bool = true) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	button.add_theme_font_size_override("font_size", BODY_FONT_SIZE)
	button.focus_mode = Control.FOCUS_NONE
	if with_click:
		button.pressed.connect(Sfx.play.bind(&"click"))
	content.add_child(button)
	return button
