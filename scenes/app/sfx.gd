extends Node
## Autoload « Sfx » : joue les effets sonores et les vibrations, selon les options du joueur.

const SOUNDS: Dictionary = {
	&"hit": preload("res://assets/sounds/hit.wav"),
	&"miss": preload("res://assets/sounds/miss.wav"),
	&"game_over": preload("res://assets/sounds/game_over.wav"),
	&"click": preload("res://assets/sounds/click.wav"),
}
## Nombre de sons pouvant se superposer.
const VOICES: int = 6
const PITCH_JITTER: float = 0.06

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## Joue un son. vary : petite variation de hauteur pour éviter la répétition.
func play(id: StringName, vary: bool = false) -> void:
	if not Profile.data.sound_enabled:
		return
	var stream: AudioStream = SOUNDS.get(id) as AudioStream
	if stream == null:
		push_warning("Son inconnu : %s" % id)
		return
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = stream
	player.pitch_scale = 1.0 + (randf_range(-PITCH_JITTER, PITCH_JITTER) if vary else 0.0)
	player.play()


## Joue un son après un court délai (pour enchaîner deux sons).
func play_later(id: StringName, delay: float) -> void:
	get_tree().create_timer(delay).timeout.connect(play.bind(id))


func vibrate(milliseconds: int) -> void:
	if Profile.data.vibration_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(milliseconds)
