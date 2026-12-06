extends Control
## Menu principal : titre, record, bouton Jouer et options (son, vibrations, confidentialité des pubs).

const GAME_SCENE_PATH: String = "res://scenes/game/game.tscn"
const LOGO_ICON: Texture2D = preload("res://assets/sprites/logo.svg")
const TITLE_FONT_SIZE: int = 84
const BODY_FONT_SIZE: int = 32
const BUTTON_FONT_SIZE: int = 38
const OPTION_FONT_SIZE: int = 30
const BUTTON_HEIGHT: int = 130
const OPTION_HEIGHT: int = 96
const LOGO_SIZE: int = 180
const LOGO_BEAT_SECONDS: float = 0.9

var _sound_button: Button
var _vibration_button: Button
var _privacy_button: Button


func _ready() -> void:
	theme = AppTheme.get_theme()
	add_child(AppTheme.make_background())

	var margin: SafeAreaMargin = SafeAreaMargin.new()
	add_child(margin)
	var center: CenterContainer = CenterContainer.new()
	margin.add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(540, 0)
	column.add_theme_constant_override("separation", 28)
	center.add_child(column)

	var logo: TextureRect = TextureRect.new()
	logo.texture = LOGO_ICON
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(LOGO_SIZE, LOGO_SIZE)
	column.add_child(logo)
	_animate_logo(logo)

	var title: Label = _add_label(column, String(ProjectSettings.get_setting("application/config/name")), TITLE_FONT_SIZE, AppTheme.COLOR_TEXT)
	title.add_theme_font_override("font", AppTheme.bold_font())
	var data: SaveData = Profile.data
	if data.runs_played > 0:
		_add_label(column, tr("Best score: %d") % data.best_score, BODY_FONT_SIZE, AppTheme.COLOR_GOLD)

	var play: Button = _add_button(column, tr("Play"), BUTTON_HEIGHT, BUTTON_FONT_SIZE)
	play.add_theme_font_override("font", AppTheme.bold_font())
	var play_style: StyleBoxFlat = AppTheme.button_style(AppTheme.COLOR_ACCENT, AppTheme.COLOR_ACCENT.darkened(0.35), false)
	play.add_theme_stylebox_override("normal", play_style)
	play.add_theme_stylebox_override("hover", play_style)
	var play_pressed: StyleBoxFlat = AppTheme.button_style(AppTheme.COLOR_ACCENT.darkened(0.1), AppTheme.COLOR_ACCENT.darkened(0.35), true)
	play.add_theme_stylebox_override("pressed", play_pressed)
	play.add_theme_stylebox_override("hover_pressed", play_pressed)
	play.pressed.connect(_on_play_pressed)

	var options: HBoxContainer = HBoxContainer.new()
	options.add_theme_constant_override("separation", 16)
	column.add_child(options)
	_sound_button = _add_button(options, "", OPTION_HEIGHT, OPTION_FONT_SIZE)
	_sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_button.pressed.connect(_on_sound_pressed)
	_vibration_button = _add_button(options, "", OPTION_HEIGHT, OPTION_FONT_SIZE)
	_vibration_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vibration_button.pressed.connect(_on_vibration_pressed)
	_refresh_options()
	# Exigé par le RGPD : permettre de revoir ses choix de consentement aux pubs.
	# La réponse de consentement peut arriver après l'affichage du menu : on suit ses mises à jour.
	_privacy_button = _add_button(column, tr("Ad privacy"), OPTION_HEIGHT, OPTION_FONT_SIZE)
	_privacy_button.pressed.connect(Ads.show_privacy_options)
	_refresh_privacy_button()
	Ads.consent_updated.connect(_refresh_privacy_button)


## Bouton retour d'Android : quitte le jeu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)


func _on_sound_pressed() -> void:
	Profile.set_sound_enabled(not Profile.data.sound_enabled)
	_refresh_options()


func _on_vibration_pressed() -> void:
	Profile.set_vibration_enabled(not Profile.data.vibration_enabled)
	_refresh_options()
	Sfx.vibrate(60)


func _refresh_options() -> void:
	_sound_button.text = tr("Sound: on") if Profile.data.sound_enabled else tr("Sound: off")
	_vibration_button.text = tr("Vibration: on") if Profile.data.vibration_enabled else tr("Vibration: off")


## Le logo bat doucement.
func _animate_logo(logo: TextureRect) -> void:
	logo.pivot_offset = Vector2(LOGO_SIZE, LOGO_SIZE) / 2.0
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(logo, "scale", Vector2(1.08, 1.08), LOGO_BEAT_SECONDS / 2.0).set_trans(Tween.TRANS_SINE)
	tween.tween_property(logo, "scale", Vector2.ONE, LOGO_BEAT_SECONDS / 2.0).set_trans(Tween.TRANS_SINE)


func _add_label(parent: Container, text_value: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_button(parent: Container, text_value: String, height: int, font_size: int) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, height)
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(Sfx.play.bind(&"click"))
	parent.add_child(button)
	return button


func _refresh_privacy_button() -> void:
	_privacy_button.visible = Ads.is_privacy_options_required()
