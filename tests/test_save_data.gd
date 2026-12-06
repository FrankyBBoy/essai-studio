extends GutTest

const TEST_PATH: String = "user://test_save.cfg"


func after_each() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_record_run_tracks_best_score() -> void:
	var data: SaveData = SaveData.new()
	assert_true(data.record_run(500), "Premier score = record.")
	assert_false(data.record_run(400), "Score plus bas : pas de record.")
	assert_true(data.record_run(900))
	assert_eq(data.best_score, 900)
	assert_eq(data.runs_played, 3)


func test_equal_score_is_not_a_new_record() -> void:
	var data: SaveData = SaveData.new()
	data.record_run(300)
	assert_false(data.record_run(300))


func test_dict_round_trip() -> void:
	var data: SaveData = SaveData.new()
	data.record_run(750)
	var copy: SaveData = SaveData.from_dict(data.to_dict())
	assert_eq(copy.best_score, 750)
	assert_eq(copy.runs_played, 1)


func test_from_dict_ignores_missing_or_invalid_values() -> void:
	var copy: SaveData = SaveData.from_dict({"best_score": "beaucoup"})
	assert_eq(copy.best_score, 0)
	assert_eq(copy.runs_played, 0)


func test_store_round_trip_on_disk() -> void:
	var data: SaveData = SaveData.new()
	data.record_run(1234)
	assert_eq(SaveStore.save_data(data, TEST_PATH), OK)
	var loaded: SaveData = SaveStore.load_data(TEST_PATH)
	assert_eq(loaded.best_score, 1234)
	assert_eq(loaded.runs_played, 1)


func test_missing_file_gives_fresh_data() -> void:
	var loaded: SaveData = SaveStore.load_data("user://does_not_exist.cfg")
	assert_eq(loaded.best_score, 0)
	assert_eq(loaded.runs_played, 0)


func test_options_default_to_enabled() -> void:
	var data: SaveData = SaveData.new()
	assert_true(data.sound_enabled)
	assert_true(data.vibration_enabled)
	var old_save: SaveData = SaveData.from_dict({"best_score": 10})
	assert_true(old_save.sound_enabled, "Une ancienne sauvegarde garde le son activé.")


func test_options_round_trip_on_disk() -> void:
	var data: SaveData = SaveData.new()
	data.sound_enabled = false
	data.vibration_enabled = false
	SaveStore.save_data(data, TEST_PATH)
	var loaded: SaveData = SaveStore.load_data(TEST_PATH)
	assert_false(loaded.sound_enabled)
	assert_false(loaded.vibration_enabled)
