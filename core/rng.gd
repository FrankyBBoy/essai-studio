class_name Rng
extends RefCounted
## Générateur aléatoire à graine explicite.
## Tout tirage du jeu passe par ici pour rester déterministe (tests, futur défi du jour).

var seed_value: int
var _generator: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(initial_seed: int = 0) -> void:
	seed_value = initial_seed
	_generator.seed = initial_seed


## Entier aléatoire entre from et to, bornes incluses.
func range_int(from: int, to: int) -> int:
	return _generator.randi_range(from, to)


## Mélange le tableau sur place (Fisher-Yates).
func shuffle(items: Array) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = _generator.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp
