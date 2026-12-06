class_name SaveStore
extends RefCounted
## Lit et écrit SaveData dans un fichier ConfigFile (par défaut dans user://).

const DEFAULT_PATH: String = "user://save.cfg"
const SECTION: String = "profile"


static func load_data(path: String = DEFAULT_PATH) -> SaveData:
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return SaveData.new()
	var values: Dictionary = {}
	if file.has_section(SECTION):
		for key: String in file.get_section_keys(SECTION):
			values[key] = file.get_value(SECTION, key)
	return SaveData.from_dict(values)


static func save_data(data: SaveData, path: String = DEFAULT_PATH) -> Error:
	var file: ConfigFile = ConfigFile.new()
	var values: Dictionary = data.to_dict()
	for key: String in values:
		file.set_value(SECTION, key, values[key])
	return file.save(path)
