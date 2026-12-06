extends Control
## Écran de jeu d'exemple : affiche GameSession et lui transmet les entrées.
## Montre le câblage type : logique dans core/, signaux, fin de partie avec pub récompensée
## (continuer) puis interstitielle selon AdPolicy, record sauvegardé, statistiques.

const GAME_OVER_SCENE: PackedScene = preload("res://scenes/ui/game_over_panel.tscn")
const MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const HUD_FONT_SIZE: int = 40
const CELL_GAP: int = 12
const MISS_VIBRATION_MS: int = 120

var _session: GameSession
var _lives_label: Label
var _score_label: Label
var _cells: Array[Button] = []
var _game_over: GameOverPanel
var _result_pending: bool = false
var _watched_rewarded: bool = false


func _ready() -> void:
	theme = AppTheme.get_theme()
	add_child(AppTheme.make_background())
	var margin: SafeAreaMargin = SafeAreaMargin.new()
	add_child(margin)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 24)
	margin.add_child(layout)

	var hud: HBoxContainer = HBoxContainer.new()
	layout.add_child(hud)
	_lives_label = _add_hud_label(hud)
	_score_label = _add_hud_label(hud)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var grid: GridContainer = GridContainer.new()
	grid.columns = GameConfig.GRID_COLUMNS
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", CELL_GAP)
	grid.add_theme_constant_override("v_separation", CELL_GAP)
	layout.add_child(grid)
	for y: int in GameConfig.GRID_ROWS:
		for x: int in GameConfig.GRID_COLUMNS:
			var cell: Button = Button.new()
			cell.focus_mode = Control.FOCUS_NONE
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cell.pressed.connect(_on_cell_pressed.bind(Vector2i(x, y)))
			grid.add_child(cell)
			_cells.append(cell)

	_game_over = GAME_OVER_SCENE.instantiate() as GameOverPanel
	add_child(_game_over)
	_game_over.continue_requested.connect(_on_continue_requested)
	_game_over.restart_requested.connect(_leave_finished_game.bind(_start_new_game))
	_game_over.menu_requested.connect(_leave_finished_game.bind(_go_to_menu))
	_start_new_game()


func _process(delta: float) -> void:
	if _session != null and not _game_over.visible:
		_session.tick(delta)


## Bouton retour d'Android : retour au menu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _game_over.visible:
		_go_to_menu()


func _start_new_game() -> void:
	_session = GameSession.new(int(Time.get_unix_time_from_system()))
	_session.target_moved.connect(_on_target_moved)
	_session.lives_changed.connect(_on_lives_changed)
	_session.score_changed.connect(_on_score_changed)
	_session.game_over.connect(_on_game_over)
	_watched_rewarded = false
	_on_lives_changed(_session.lives)
	_on_score_changed(0)
	Analytics.log_event(AnalyticsEvents.game_started())
	_session.start()


func _on_cell_pressed(cell: Vector2i) -> void:
	var was_target: bool = cell == _session.target
	_session.tap(cell)
	Sfx.play(&"hit" if was_target else &"miss", true)
	if not was_target:
		Sfx.vibrate(MISS_VIBRATION_MS)


func _on_target_moved(cell: Vector2i, _seconds: float) -> void:
	var target_style: StyleBoxFlat = AppTheme.button_style(AppTheme.COLOR_ACCENT, AppTheme.COLOR_ACCENT.darkened(0.35), false)
	for i: int in _cells.size():
		var button: Button = _cells[i]
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			if i == cell.y * GameConfig.GRID_COLUMNS + cell.x:
				button.add_theme_stylebox_override(state, target_style)
			else:
				button.remove_theme_stylebox_override(state)


func _on_lives_changed(lives: int) -> void:
	_lives_label.text = tr("Lives: %d") % lives


func _on_score_changed(score: int) -> void:
	_score_label.text = tr("Score: %d") % score


func _on_game_over() -> void:
	Sfx.play(&"game_over")
	_result_pending = true
	var can_continue: bool = _session.can_revive() and Ads.is_rewarded_ready()
	_game_over.show_result(_session.score, Profile.data.best_score, can_continue)


func _on_continue_requested() -> void:
	Ads.show_rewarded(_on_rewarded_done)


func _on_rewarded_done(earned: bool) -> void:
	if earned:
		_watched_rewarded = true
		Analytics.log_event(AnalyticsEvents.revived(_session))
		_session.revive()
	else:
		_game_over.show_result(_session.score, Profile.data.best_score, false)


## Enregistre la partie, affiche une interstitielle si AdPolicy le permet, puis enchaîne.
func _leave_finished_game(next: Callable) -> void:
	if _result_pending:
		_result_pending = false
		Profile.record_run(_session.score)
		Analytics.log_event(AnalyticsEvents.game_ended(_session))
	Ads.on_run_finished(_watched_rewarded, next)


func _go_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE_PATH)


func _add_hud_label(parent: Container) -> Label:
	var label: Label = Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", HUD_FONT_SIZE)
	label.add_theme_font_override("font", AppTheme.bold_font())
	parent.add_child(label)
	return label
