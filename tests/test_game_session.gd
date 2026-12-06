extends GutTest
## Tests de la logique du jeu d'exemple. Modèle à suivre : logique pure, graine fixe.

var _session: GameSession


func before_each() -> void:
	_session = GameSession.new(42)
	_session.start()


func test_starts_with_lives_and_a_target_in_the_grid() -> void:
	assert_eq(_session.lives, GameConfig.STARTING_LIVES)
	assert_between(_session.target.x, 0, GameConfig.GRID_COLUMNS - 1)
	assert_between(_session.target.y, 0, GameConfig.GRID_ROWS - 1)
	assert_almost_eq(_session.time_left, GameConfig.TARGET_SECONDS_START, 0.001)


func test_same_seed_gives_same_targets() -> void:
	var other: GameSession = GameSession.new(42)
	other.start()
	for i: int in 5:
		assert_eq(other.target, _session.target)
		_session.tap(_session.target)
		other.tap(other.target)


func test_hitting_the_target_scores_and_moves_it() -> void:
	var previous: Vector2i = _session.target
	_session.tap(previous)
	assert_eq(_session.score, GameConfig.POINTS_PER_HIT)
	assert_ne(_session.target, previous)
	assert_lt(_session.time_left, GameConfig.TARGET_SECONDS_START, "La cible suivante est plus rapide.")


func test_missing_costs_a_life() -> void:
	var wrong: Vector2i = Vector2i((_session.target.x + 1) % GameConfig.GRID_COLUMNS, _session.target.y)
	_session.tap(wrong)
	assert_eq(_session.lives, GameConfig.STARTING_LIVES - 1)


func test_target_escaping_costs_a_life() -> void:
	_session.tick(GameConfig.TARGET_SECONDS_START + 0.01)
	assert_eq(_session.lives, GameConfig.STARTING_LIVES - 1)


func test_game_over_then_one_revive_only() -> void:
	watch_signals(_session)
	for i: int in GameConfig.STARTING_LIVES:
		_session.tick(10.0)
	assert_true(_session.is_over)
	assert_signal_emitted(_session, "game_over")
	assert_true(_session.can_revive())
	_session.revive()
	assert_false(_session.is_over)
	assert_eq(_session.lives, GameConfig.REVIVE_LIVES)
	_session.tick(10.0)
	assert_true(_session.is_over)
	assert_false(_session.can_revive(), "Une seule seconde chance par partie.")


func test_target_time_has_a_floor() -> void:
	assert_eq(GameConfig.target_seconds(10000), GameConfig.TARGET_SECONDS_MIN)
