class_name SimulatedAdsBackend
extends AdsBackend
## Pubs simulées, pour jouer et tester le parcours complet sans SDK ni compte :
## un écran « Publicité simulée » avec un compte à rebours, puis un bouton Fermer.
## Une pub récompensée n'est accordée que si le compte à rebours va jusqu'au bout.

const REWARDED_SECONDS: int = 3
const INTERSTITIAL_SECONDS: int = 2
const LAYER: int = 100

var _layer: CanvasLayer
var _label: Label
var _close: Button
var _skip: Button
var _remaining: int = 0
var _earned: bool = false
var _is_rewarded: bool = false
var _on_done: Callable
var _timer: Timer


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	add_child(_layer)
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = AppTheme.get_theme()
	_layer.add_child(root)
	var background: ColorRect = ColorRect.new()
	background.color = Color("0c0f18")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(520, 0)
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 40)
	column.add_child(_label)
	_close = Button.new()
	_close.text = tr("Close")
	_close.custom_minimum_size = Vector2(0, 110)
	_close.pressed.connect(_finish)
	column.add_child(_close)
	_skip = Button.new()
	_skip.text = tr("Skip (no reward)")
	_skip.custom_minimum_size = Vector2(0, 90)
	_skip.pressed.connect(_finish)
	column.add_child(_skip)
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.timeout.connect(_tick)
	add_child(_timer)
	_layer.hide()


func is_rewarded_ready() -> bool:
	return true


func show_rewarded(on_done: Callable) -> void:
	_start(true, REWARDED_SECONDS, on_done)


func show_interstitial(on_done: Callable) -> void:
	_start(false, INTERSTITIAL_SECONDS, on_done)


func _start(rewarded: bool, seconds: int, on_done: Callable) -> void:
	_is_rewarded = rewarded
	_on_done = on_done
	_earned = false
	_remaining = seconds
	_close.hide()
	_skip.visible = rewarded
	_update_label()
	_layer.show()
	_timer.start()


func _tick() -> void:
	_remaining -= 1
	if _remaining <= 0:
		_timer.stop()
		_earned = _is_rewarded
		_skip.hide()
		_close.show()
	_update_label()


func _update_label() -> void:
	var kind: String = tr("Simulated rewarded ad") if _is_rewarded else tr("Simulated interstitial ad")
	if _remaining > 0:
		_label.text = "%s\n%d" % [kind, _remaining]
	elif _is_rewarded:
		_label.text = "%s\n%s" % [kind, tr("Reward earned!")]
	else:
		_label.text = kind


func _finish() -> void:
	_timer.stop()
	_layer.hide()
	var done: Callable = _on_done
	_on_done = Callable()
	if not done.is_valid():
		return
	if _is_rewarded:
		done.call(_earned)
	else:
		done.call()
