extends Node
## Autoload « Ads » : point d'entrée unique des pubs pour le jeu.
## Choisit les ID (test en debug, vrais en release) et applique AdPolicy.

## ID de test officiels de Google : à utiliser pendant tout le développement.
const TEST_REWARDED_ID: String = "ca-app-pub-3940256099942544/5224354917"
const TEST_INTERSTITIAL_ID: String = "ca-app-pub-3940256099942544/1033173712"
## Vrais blocs d'annonces du jeu (remplis par tools/init_project.py) : uniquement dans une build release.
const RELEASE_REWARDED_ID: String = "ca-app-pub-XXXXXXXXXXXXXXXX/REWARDED"
const RELEASE_INTERSTITIAL_ID: String = "ca-app-pub-XXXXXXXXXXXXXXXX/INTERSTITIAL"

## Nom du singleton Android exposé par le plugin AdMob (présent seulement en build Gradle).
const ADMOB_SINGLETON: String = "PoingGodotAdMob"
const ADMOB_BACKEND_PATH: String = "res://scenes/app/admob_ads_backend.gd"

## Émis quand le consentement est connu ou a changé (ex. : afficher le bouton de confidentialité).
signal consent_updated

var policy: AdPolicy = AdPolicy.new()
var _backend: AdsBackend


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton(ADMOB_SINGLETON):
		# Chargé seulement ici, pour que le PC et les tests ne touchent jamais au SDK.
		var script: GDScript = load(ADMOB_BACKEND_PATH) as GDScript
		_backend = script.new() as AdsBackend
	else:
		_backend = SimulatedAdsBackend.new()
	add_child(_backend)
	_backend.consent_updated.connect(consent_updated.emit)
	var release: bool = not OS.is_debug_build()
	_backend.setup(
		RELEASE_REWARDED_ID if release else TEST_REWARDED_ID,
		RELEASE_INTERSTITIAL_ID if release else TEST_INTERSTITIAL_ID,
	)


func is_rewarded_ready() -> bool:
	return _backend.is_rewarded_ready()


## Affiche la pub récompensée puis appelle on_done(earned: bool).
func show_rewarded(on_done: Callable) -> void:
	Analytics.log_event(AnalyticsEvents.ad_shown("rewarded"))
	_backend.show_rewarded(on_done)


func is_privacy_options_required() -> bool:
	return _backend.is_privacy_options_required()


func show_privacy_options() -> void:
	_backend.show_privacy_options()


## Le joueur quitte l'écran de fin de run : affiche une interstitielle si AdPolicy l'autorise,
## puis appelle on_done() dans tous les cas.
func on_run_finished(watched_rewarded: bool, on_done: Callable) -> void:
	if policy.on_run_finished(watched_rewarded):
		Analytics.log_event(AnalyticsEvents.ad_shown("interstitial"))
		_backend.show_interstitial(on_done)
	else:
		on_done.call()
