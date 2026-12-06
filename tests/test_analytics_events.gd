extends GutTest

const MAX_NAME_LENGTH: int = 40


func _check_names(event: Dictionary) -> void:
	var event_name: String = event["name"]
	assert_true(event_name.length() <= MAX_NAME_LENGTH, "Nom trop long : %s" % event_name)
	assert_eq(event_name, event_name.to_snake_case(), "Nom en snake_case : %s" % event_name)
	for key: String in (event["params"] as Dictionary):
		assert_true(key.length() <= MAX_NAME_LENGTH)
		assert_eq(key, key.to_snake_case())


func test_game_ended_reports_score_and_revive() -> void:
	var session: GameSession = GameSession.new(1)
	session.score = 120
	session.revive_used = true
	var event: Dictionary = AnalyticsEvents.game_ended(session)
	assert_eq(event["name"], "game_end")
	assert_eq(event["params"]["score"], 120)
	assert_eq(event["params"]["revived"], 1)
	_check_names(event)


func test_every_event_has_valid_names() -> void:
	var session: GameSession = GameSession.new(1)
	for event: Dictionary in [AnalyticsEvents.game_started(), AnalyticsEvents.revived(session), AnalyticsEvents.ad_shown("rewarded")]:
		_check_names(event)
