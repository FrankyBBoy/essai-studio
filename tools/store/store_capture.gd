extends Node
## Outil (exclu de l'export) : génère les captures d'écran de la fiche Play Store.
## Joue une partie scriptée, sans toucher à la sauvegarde du joueur.
##
## Lancement (pas en headless : il faut un vrai rendu) :
##   godot --path . res://tools/store/store_capture.tscn -- --locale=fr
##   godot --path . res://tools/store/store_capture.tscn -- --locale=en
## Les PNG (1080×1920) sont écrits dans build/store_screenshots/<langue>/ (français par défaut).

const MENU_SCENE: PackedScene = preload("res://scenes/ui/main_menu.tscn")
const GAME_SCENE: PackedScene = preload("res://scenes/game/game.tscn")
const OUTPUT_DIR: String = "res://build/store_screenshots"
## Taille des captures (format 9:16 accepté par le Play Store) et taille logique du jeu.
const SHOT_SIZE: Vector2i = Vector2i(1080, 1920)
const LOGICAL_SIZE: Vector2i = Vector2i(720, 1280)
const DEFAULT_LOCALE: String = "fr"
## Temps laissé aux animations avant chaque capture.
const SETTLE_SECONDS: float = 1.2
const SHOWN_BEST_SCORE: int = 480

var _viewport: SubViewport
var _game: Control
var _output_dir: String


func _ready() -> void:
	# La sauvegarde n'est modifiée qu'en mémoire : rien n'est écrit sur le disque.
	Profile.data.sound_enabled = true
	Profile.data.vibration_enabled = true
	Profile.data.best_score = SHOWN_BEST_SCORE
	var locale: String = _locale_from_args()
	TranslationServer.set_locale(locale)
	_output_dir = OUTPUT_DIR.path_join(locale)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_output_dir))

	_viewport = SubViewport.new()
	_viewport.size = SHOT_SIZE
	_viewport.size_2d_override = LOGICAL_SIZE
	_viewport.size_2d_override_stretch = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	await _capture_menu()
	# Silence pendant la partie scriptée (le menu montre les options activées).
	Profile.data.sound_enabled = false
	Profile.data.vibration_enabled = false
	await _capture_run()
	print("Captures écrites dans ", ProjectSettings.globalize_path(_output_dir))
	get_tree().quit()


func _capture_menu() -> void:
	var menu: Control = MENU_SCENE.instantiate() as Control
	_viewport.add_child(menu)
	await _shot("01_menu")
	menu.queue_free()
	await get_tree().process_frame


## Partie scriptée du jeu d'exemple : à adapter au vrai jeu (une capture par moment fort).
func _capture_run() -> void:
	_game = GAME_SCENE.instantiate() as Control
	_viewport.add_child(_game)
	await get_tree().process_frame
	var session: GameSession = _game.get("_session") as GameSession
	for i: int in 7:
		_game.call("_on_cell_pressed", session.target)
	await _shot("02_partie")

	# Écran de fin avec nouveau record (affiché seulement, rien n'est enregistré).
	(_game.get("_game_over") as GameOverPanel).show_result(SHOWN_BEST_SCORE + 120, SHOWN_BEST_SCORE, true)
	await _shot("03_fin")


func _shot(file_name: String) -> void:
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	var path: String = "%s/%s.png" % [ProjectSettings.globalize_path(_output_dir), file_name]
	image.save_png(path)
	print("Capture : ", path)


## Langue des captures : argument « --locale=xx » après « -- », français sinon.
func _locale_from_args() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--locale="):
			return arg.trim_prefix("--locale=")
	return DEFAULT_LOCALE
