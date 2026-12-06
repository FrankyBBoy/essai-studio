class_name AdPolicy
extends RefCounted
## Règles d'affichage des pubs, sans dépendance au SDK.
## - Pub récompensée : proposée à la fin d'une run, pour continuer avec 1 cœur, une fois par run.
## - Interstitielle : seulement après une run terminée (jamais entre deux niveaux),
##   pas après la toute première run de la session, au plus une toutes les N runs,
##   et jamais juste après une pub récompensée regardée dans la même run.

## Nombre minimum de runs terminées entre deux interstitielles.
const RUNS_BETWEEN_INTERSTITIALS: int = 2

var _runs_since_interstitial: int = 0


## À appeler quand le joueur quitte l'écran de fin d'une run.
## Retourne vrai s'il faut afficher une interstitielle maintenant.
func on_run_finished(watched_rewarded: bool) -> bool:
	_runs_since_interstitial += 1
	if watched_rewarded or _runs_since_interstitial < RUNS_BETWEEN_INTERSTITIALS:
		return false
	_runs_since_interstitial = 0
	return true
