class_name SaveData
extends RefCounted
## Progression conservée entre deux lancements : records, statistiques et options.
## Logique pure : la lecture et l'écriture du fichier sont dans SaveStore.

const VERSION: int = 1

var best_score: int = 0
var runs_played: int = 0
var sound_enabled: bool = true
var vibration_enabled: bool = true


## Enregistre une run terminée. Retourne vrai si c'est un nouveau meilleur score.
func record_run(score: int) -> bool:
	runs_played += 1
	if score > best_score:
		best_score = score
		return true
	return false


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"best_score": best_score,
		"runs_played": runs_played,
		"sound_enabled": sound_enabled,
		"vibration_enabled": vibration_enabled,
	}


## Relit un dictionnaire sauvegardé. Les clés absentes ou invalides gardent leur valeur par défaut.
static func from_dict(values: Dictionary) -> SaveData:
	var data: SaveData = SaveData.new()
	data.best_score = maxi(0, _read_int(values, "best_score"))
	data.runs_played = maxi(0, _read_int(values, "runs_played"))
	data.sound_enabled = _read_bool(values, "sound_enabled", true)
	data.vibration_enabled = _read_bool(values, "vibration_enabled", true)
	return data


static func _read_bool(values: Dictionary, key: String, default_value: bool) -> bool:
	var value: Variant = values.get(key, default_value)
	if value is bool:
		return value
	return default_value


static func _read_int(values: Dictionary, key: String) -> int:
	var value: Variant = values.get(key, 0)
	if value is int or value is float:
		return int(value)
	return 0
