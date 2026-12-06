class_name AdsBackend
extends Node
## Interface d'un fournisseur de pubs. Le jeu ne parle qu'à l'autoload Ads,
## qui délègue à un backend : simulé (sans SDK) ou AdMob (Android, plus tard).

## Émis quand la réponse de consentement est connue ou a changé (options de confidentialité).
signal consent_updated


## Prépare les pubs (chargement à l'avance).
func setup(_rewarded_unit_id: String, _interstitial_unit_id: String) -> void:
	pass


func is_rewarded_ready() -> bool:
	return false


## Affiche la pub récompensée puis appelle on_done(earned: bool).
func show_rewarded(on_done: Callable) -> void:
	on_done.call(false)


## Affiche l'interstitielle si elle est prête, puis appelle on_done().
func show_interstitial(on_done: Callable) -> void:
	on_done.call()


## Vrai si la loi impose un accès aux options de confidentialité (ex. RGPD en Europe).
func is_privacy_options_required() -> bool:
	return false


func show_privacy_options() -> void:
	pass
