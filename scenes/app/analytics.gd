extends Node
## Autoload « Analytics » : envoie les événements de jeu à Firebase Analytics (plugin Godotx
## Firebase, Android). Sans le plugin (PC, tests), les événements sont seulement affichés en debug.
## La collecte démarre coupée (option d'export « Privacy-safe defaults » du plugin, v3.1.0+)
## et ne s'active qu'avec le consentement du joueur (voir set_consent). Sans consentement,
## les événements ne sont même pas transmis au plugin.

const CORE_SINGLETON: String = "GodotxFirebaseCore"
const ANALYTICS_SINGLETON: String = "GodotxFirebaseAnalytics"
const CONSENT_UNKNOWN: int = -1
const CONSENT_DENIED: int = 0
const CONSENT_GRANTED: int = 1

var _core: Object
var _analytics: Object
var _initialized: bool = false
var _consent: int = CONSENT_UNKNOWN
## Événements reçus avant que Firebase soit prêt et le consentement connu.
var _pending: Array[Dictionary] = []


func _ready() -> void:
	if not (Engine.has_singleton(CORE_SINGLETON) and Engine.has_singleton(ANALYTICS_SINGLETON)):
		return
	_core = Engine.get_singleton(CORE_SINGLETON)
	_analytics = Engine.get_singleton(ANALYTICS_SINGLETON)
	_core.connect("core_initialized", _on_core_initialized)
	_core.call("initialize")


## event : {"name": String, "params": Dictionary}, construit par AnalyticsEvents.
func log_event(event: Dictionary) -> void:
	if _analytics == null:
		if OS.is_debug_build():
			print("[Analytics] %s %s" % [event["name"], event["params"]])
		return
	if _consent == CONSENT_DENIED:
		return
	if not _initialized or _consent == CONSENT_UNKNOWN:
		_pending.append(event)
		return
	_analytics.call("log_event", event["name"], event["params"])


## Applique le choix du joueur (issu du consentement UMP) : collecte et stockage analytique.
## À rappeler à chaque lancement et à chaque changement : le choix est persistant côté
## Firebase, mais le joueur peut le modifier.
func set_consent(granted: bool) -> void:
	_consent = CONSENT_GRANTED if granted else CONSENT_DENIED
	if not granted:
		_pending.clear()
	if _analytics == null or not _initialized:
		return
	_apply_consent()
	_flush_pending()


func _apply_consent() -> void:
	var state: String = "granted" if _consent == CONSENT_GRANTED else "denied"
	_analytics.call("set_consent", {
		"analytics_storage": state,
		"ad_storage": state,
		"ad_user_data": state,
		"ad_personalization": state,
	})
	_analytics.call("set_analytics_collection_enabled", _consent == CONSENT_GRANTED)


func _flush_pending() -> void:
	if _consent != CONSENT_GRANTED:
		return
	var events: Array[Dictionary] = _pending.duplicate()
	_pending.clear()
	for event: Dictionary in events:
		log_event(event)


func _on_core_initialized(success: bool) -> void:
	if not success:
		push_warning("[Analytics] Firebase Core n'a pas pu s'initialiser.")
		return
	_analytics.connect("analytics_initialized", _on_analytics_initialized)
	_analytics.call("initialize")


func _on_analytics_initialized(success: bool) -> void:
	if not success:
		push_warning("[Analytics] Firebase Analytics n'a pas pu s'initialiser.")
		return
	_initialized = true
	if _consent != CONSENT_UNKNOWN:
		_apply_consent()
		_flush_pending()
