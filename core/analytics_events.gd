class_name AnalyticsEvents
extends RefCounted
## Construction des événements de statistiques (nom + paramètres), sans dépendance au SDK.
## Noms et paramètres en snake_case, 40 caractères max, comme l'exige Firebase Analytics.
## Chaque fonction retourne {"name": String, "params": Dictionary}.


static func game_started() -> Dictionary:
	return _event("game_start", {})


## Fin définitive d'une partie (le joueur ne continue pas).
static func game_ended(session: GameSession) -> Dictionary:
	return _event("game_end", {
		"score": session.score,
		"revived": 1 if session.revive_used else 0,
	})


static func revived(session: GameSession) -> Dictionary:
	return _event("revive", {"score": session.score})


## kind : "rewarded" ou "interstitial".
static func ad_shown(kind: String) -> Dictionary:
	return _event("ad_shown", {"kind": kind})


static func _event(event_name: String, params: Dictionary) -> Dictionary:
	return {"name": event_name, "params": params}
