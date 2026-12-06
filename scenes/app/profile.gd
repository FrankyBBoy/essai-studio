extends Node
## Autoload « Profile » : charge la sauvegarde au démarrage et l'écrit à chaque changement.

var data: SaveData


func _ready() -> void:
	data = SaveStore.load_data()


## Enregistre une partie terminée et sauvegarde. Retourne vrai si c'est un nouveau record.
func record_run(score: int) -> bool:
	var is_record: bool = data.record_run(score)
	SaveStore.save_data(data)
	return is_record


func set_sound_enabled(enabled: bool) -> void:
	data.sound_enabled = enabled
	SaveStore.save_data(data)


func set_vibration_enabled(enabled: bool) -> void:
	data.vibration_enabled = enabled
	SaveStore.save_data(data)
