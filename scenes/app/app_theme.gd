class_name AppTheme
extends RefCounted
## Thème visuel commun : police, couleurs, boutons et panneaux.
## Appliqué à la racine de chaque écran (menu, jeu) ; les écrans superposés en héritent.

const FONT_FILE: FontFile = preload("res://assets/fonts/Fredoka.ttf")
const REGULAR_WEIGHT: int = 500
const BOLD_WEIGHT: int = 650

const COLOR_BG_TOP: Color = Color("252c44")
const COLOR_BG_BOTTOM: Color = Color("141826")
const COLOR_TEXT: Color = Color("e9e4d6")
const COLOR_TEXT_DIM: Color = Color("a9b0c6")
const COLOR_ACCENT: Color = Color("e0475b")
const COLOR_GOLD: Color = Color("f5c542")
const COLOR_SHIELD: Color = Color("6fb3ff")
const COLOR_BUTTON: Color = Color("3d4a70")
const COLOR_BUTTON_EDGE: Color = Color("272f4a")
const COLOR_BUTTON_PRESSED: Color = Color("323d5e")
const COLOR_PANEL: Color = Color("222941")
const COLOR_PANEL_EDGE: Color = Color("3d4a70")

const BUTTON_RADIUS: int = 18
const BUTTON_EDGE: int = 6
const DEFAULT_FONT_SIZE: int = 32

static var _theme: Theme
static var _bold: FontVariation


## Thème partagé (créé une seule fois).
static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


## Police grasse pour les titres et les chiffres de la grille.
static func bold_font() -> FontVariation:
	if _bold == null:
		_bold = _font(BOLD_WEIGHT)
	return _bold


## Fond dégradé plein écran.
static func make_background() -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, COLOR_BG_TOP)
	gradient.set_color(1, COLOR_BG_BOTTOM)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect


## Style de bouton « en relief » : bord inférieur plus sombre, qui s'aplatit quand on appuie.
static func button_style(color: Color, edge: Color, pressed: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(BUTTON_RADIUS)
	style.border_color = edge
	style.border_width_bottom = 2 if pressed else BUTTON_EDGE
	style.border_width_top = BUTTON_EDGE - 2 if pressed else 0
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


static func _font(weight: int) -> FontVariation:
	var font: FontVariation = FontVariation.new()
	font.base_font = FONT_FILE
	var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	font.variation_opentype = {tag: weight}
	return font


static func _build() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = _font(REGULAR_WEIGHT)
	theme.default_font_size = DEFAULT_FONT_SIZE

	theme.set_color("font_color", "Label", COLOR_TEXT)

	var normal: StyleBoxFlat = button_style(COLOR_BUTTON, COLOR_BUTTON_EDGE, false)
	var pressed: StyleBoxFlat = button_style(COLOR_BUTTON_PRESSED, COLOR_BUTTON_EDGE, true)
	var disabled: StyleBoxFlat = button_style(COLOR_BUTTON.darkened(0.3), COLOR_BUTTON_EDGE, false)
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", normal)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("hover_pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", disabled)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(color_name, "Button", COLOR_TEXT)
	theme.set_color("font_disabled_color", "Button", COLOR_TEXT_DIM)
	theme.set_constant("h_separation", "Button", 14)

	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = COLOR_PANEL
	panel.set_corner_radius_all(28)
	panel.border_color = COLOR_PANEL_EDGE
	panel.set_border_width_all(3)
	theme.set_stylebox("panel", "PanelContainer", panel)
	return theme
