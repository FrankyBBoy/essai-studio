class_name GameSession
extends RefCounted
## Logique d'une partie du jeu d'exemple, sans aucune dépendance à l'affichage.
## Les scènes appellent hit() / miss() / tick() et écoutent les signaux.
## Remplacer par la logique du vrai jeu en gardant ce découpage.

signal target_moved(cell: Vector2i, seconds: float)
signal lives_changed(lives: int)
signal score_changed(score: int)
signal game_over

var lives: int = GameConfig.STARTING_LIVES
var score: int = 0
var hits: int = 0
var target: Vector2i = Vector2i.ZERO
var time_left: float = 0.0
var revive_used: bool = false
var is_over: bool = false
var _rng: Rng


func _init(seed_value: int) -> void:
	_rng = Rng.new(seed_value)


func start() -> void:
	_move_target()


## Le joueur touche une case.
func tap(cell: Vector2i) -> void:
	if is_over:
		return
	if cell == target:
		hits += 1
		score += GameConfig.POINTS_PER_HIT
		score_changed.emit(score)
		_move_target()
	else:
		_lose_life()


## Avance le chrono de la cible ; elle s'échappe quand il arrive à zéro.
func tick(delta: float) -> void:
	if is_over:
		return
	time_left -= delta
	if time_left <= 0.0:
		_lose_life()


func can_revive() -> bool:
	return is_over and not revive_used


## Seconde chance après une pub récompensée.
func revive() -> void:
	if not can_revive():
		return
	revive_used = true
	is_over = false
	lives = GameConfig.REVIVE_LIVES
	lives_changed.emit(lives)
	_move_target()


func _lose_life() -> void:
	lives -= 1
	lives_changed.emit(lives)
	if lives <= 0:
		is_over = true
		game_over.emit()
	else:
		_move_target()


func _move_target() -> void:
	var next: Vector2i = target
	while next == target:
		next = Vector2i(_rng.range_int(0, GameConfig.GRID_COLUMNS - 1), _rng.range_int(0, GameConfig.GRID_ROWS - 1))
	target = next
	time_left = GameConfig.target_seconds(hits)
	target_moved.emit(target, time_left)
