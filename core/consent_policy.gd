class_name ConsentPolicy
extends RefCounted
## Décide si les statistiques (Firebase Analytics) peuvent être collectées, à partir de la
## réponse du consentement UMP, sans dépendance au SDK.
## - Formulaire rempli (OBTAINED) : seulement si le joueur a vraiment accepté, lu dans les
##   chaînes TCF écrites par UMP : finalité 1 (stocker des informations sur l'appareil) et
##   fournisseur Google. OBTAINED veut seulement dire « a répondu », y compris « Refuser ».
## - Consentement non requis (hors Europe) : oui, sauf si l'Europe est forcée pour les tests.
##   Dans ce cas, « non requis » veut dire qu'aucun message RGPD n'est servi : on refuse.
## - Tout autre cas (requis, inconnu, erreur) : non.

enum Status { UNKNOWN, REQUIRED, NOT_REQUIRED, OBTAINED }

## Finalité TCF « Stocker et/ou accéder à des informations sur un appareil ».
const TCF_STORAGE_PURPOSE: int = 1
## Identifiant de Google dans la liste mondiale des fournisseurs TCF.
const TCF_GOOGLE_VENDOR_ID: int = 755


## purpose_consents et vendor_consents : chaînes TCF IABTCF_PurposeConsents et
## IABTCF_VendorConsents (« 0 »/« 1 » par position, la position 1 en premier).
static func analytics_allowed(status: Status, eea_forced: bool, purpose_consents: String = "",
		vendor_consents: String = "") -> bool:
	match status:
		Status.OBTAINED:
			return has_consent(purpose_consents, TCF_STORAGE_PURPOSE) \
				and has_consent(vendor_consents, TCF_GOOGLE_VENDOR_ID)
		Status.NOT_REQUIRED:
			return not eea_forced
		_:
			return false


## Vrai si la position (à partir de 1) vaut « 1 » dans une chaîne de bits TCF.
static func has_consent(bits: String, position: int) -> bool:
	return position >= 1 and bits.length() >= position and bits[position - 1] == "1"
