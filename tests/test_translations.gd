extends GutTest
## Le jeu est en anglais par défaut et en français quand l'appareil est en français.
## Ces tests vérifient que chaque texte affiché a bien sa traduction française.

const FR_PO_PATH: String = "res://locale/fr.po"
const SCRIPT_DIRS: Array[String] = ["res://core", "res://scenes"]
## Textes passés à tr() via une constante plutôt qu'en littéral (à compléter).
const CONSTANT_KEYS: Array[String] = []

var _previous_locale: String


func before_each() -> void:
	_previous_locale = TranslationServer.get_locale()


func after_each() -> void:
	TranslationServer.set_locale(_previous_locale)


func test_french_translation_is_registered_in_project() -> void:
	var registered: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	assert_has(registered, FR_PO_PATH)
	assert_eq(ProjectSettings.get_setting("internationalization/locale/fallback", "en"), "en")


func test_every_french_entry_is_translated() -> void:
	var fr: Translation = _load_fr()
	assert_eq(fr.locale, "fr")
	for key: String in fr.get_message_list():
		assert_ne(String(fr.get_message(key)), "", "Traduction manquante : %s" % key)


func test_every_text_passed_to_tr_has_a_french_translation() -> void:
	var keys: PackedStringArray = _load_fr().get_message_list()
	var used: Array[String] = _collect_tr_literals()
	assert_gt(used.size(), 10, "Les appels tr() du jeu doivent être trouvés.")
	used.append_array(CONSTANT_KEYS)
	for text: String in used:
		assert_has(keys, text, "Texte sans traduction française : %s" % text.c_escape())


func test_french_device_gets_french_texts() -> void:
	for locale: String in ["fr", "fr_FR", "fr_CA"]:
		TranslationServer.set_locale(locale)
		assert_eq(tr("Play"), "Jouer", locale)
		assert_eq(tr("Score: %d") % 3, "Score : 3", locale)


func test_french_plural_for_revive_button() -> void:
	TranslationServer.set_locale("fr_CA")
	assert_eq(tr_n("Continue with %d life\n(watch an ad)", "Continue with %d lives\n(watch an ad)", 1) % 1, "Continuer avec 1 vie\n(regarder une pub)")
	assert_eq(tr_n("Continue with %d life\n(watch an ad)", "Continue with %d lives\n(watch an ad)", 2) % 2, "Continuer avec 2 vies\n(regarder une pub)")


func test_other_languages_fall_back_to_english() -> void:
	for locale: String in ["en_US", "de_DE", "es"]:
		TranslationServer.set_locale(locale)
		assert_eq(tr("Play"), "Play", locale)


func _load_fr() -> Translation:
	var fr: Translation = load(FR_PO_PATH) as Translation
	assert_not_null(fr, "Impossible de charger %s" % FR_PO_PATH)
	return fr


## Tous les textes littéraux passés à tr("…") ou tr_n("…", "…", n) dans les scripts du jeu.
func _collect_tr_literals() -> Array[String]:
	var found: Array[String] = []
	var tr_regex: RegEx = RegEx.create_from_string("\\btr\\(\"((?:[^\"\\\\]|\\\\.)*)\"\\)")
	var tr_n_regex: RegEx = RegEx.create_from_string("\\btr_n\\(\"((?:[^\"\\\\]|\\\\.)*)\", \"((?:[^\"\\\\]|\\\\.)*)\"")
	for path: String in _list_scripts():
		var source: String = FileAccess.get_file_as_string(path)
		for m: RegExMatch in tr_regex.search_all(source):
			found.append(m.get_string(1).c_unescape())
		for m: RegExMatch in tr_n_regex.search_all(source):
			found.append(m.get_string(1).c_unescape())
	return found


func _list_scripts() -> Array[String]:
	var paths: Array[String] = []
	var pending: Array[String] = SCRIPT_DIRS.duplicate()
	while not pending.is_empty():
		var dir_path: String = pending.pop_back()
		for sub: String in DirAccess.get_directories_at(dir_path):
			pending.append(dir_path.path_join(sub))
		for file: String in DirAccess.get_files_at(dir_path):
			if file.ends_with(".gd"):
				paths.append(dir_path.path_join(file))
	return paths
