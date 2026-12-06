extends AdsBackend
## Pubs réelles via le plugin AdMob de Poing Studios (Android, build Gradle).
## Ordre imposé par Google : consentement UMP (RGPD) d'abord, puis initialisation du SDK,
## puis préchargement d'une pub récompensée et d'une interstitielle.

## Téléphones de test (hash affiché par UMP et AdMob dans logcat). AdMob y sert toujours des
## pubs de test, même avec les vrais ID (pas de clic invalide) ; en debug, UMP y simule l'Europe
## pour voir le formulaire de consentement RGPD.
const DEBUG_TEST_DEVICES: Array[String] = []

## Délai avant de retenter un chargement raté (pas de réseau, pas de pub disponible…).
const RETRY_SECONDS: float = 30.0

var _rewarded_id: String = ""
var _interstitial_id: String = ""
var _rewarded: RewardedAd
var _interstitial: InterstitialAd
var _ready_to_load: bool = false
var _earned: bool = false
var _rewarded_done: Callable
var _interstitial_done: Callable


func setup(rewarded_unit_id: String, interstitial_unit_id: String) -> void:
	_rewarded_id = rewarded_unit_id
	_interstitial_id = interstitial_unit_id
	var request: ConsentRequestParameters = ConsentRequestParameters.new()
	request.tag_for_under_age_of_consent = false
	if OS.is_debug_build():
		var debug_settings: ConsentDebugSettings = ConsentDebugSettings.new()
		debug_settings.debug_geography = DebugGeography.Values.EEA
		debug_settings.test_device_hashed_ids = DEBUG_TEST_DEVICES.duplicate()
		request.consent_debug_settings = debug_settings
	UserMessagingPlatform.consent_information.update(request, _on_consent_info_updated, _on_consent_info_failed)


func is_rewarded_ready() -> bool:
	return _rewarded != null


func show_rewarded(on_done: Callable) -> void:
	if _rewarded == null:
		on_done.call(false)
		return
	_earned = false
	_rewarded_done = on_done
	var screen: FullScreenContentCallback = FullScreenContentCallback.new()
	screen.on_ad_dismissed_full_screen_content = _finish_rewarded
	screen.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void: _finish_rewarded()
	_rewarded.full_screen_content_callback = screen
	var listener: OnUserEarnedRewardListener = OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void: _earned = true
	_rewarded.show(listener)


func show_interstitial(on_done: Callable) -> void:
	if _interstitial == null:
		on_done.call()
		return
	_interstitial_done = on_done
	var screen: FullScreenContentCallback = FullScreenContentCallback.new()
	screen.on_ad_dismissed_full_screen_content = _finish_interstitial
	screen.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void: _finish_interstitial()
	_interstitial.full_screen_content_callback = screen
	_interstitial.show()


func is_privacy_options_required() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy_options() -> void:
	# Le joueur peut changer d'avis : on réapplique son choix aux statistiques.
	UserMessagingPlatform.show_privacy_options_form(func(_error: FormError) -> void: _apply_consent())


# --- Consentement puis initialisation -----------------------------------------

func _on_consent_info_updated() -> void:
	var info: ConsentInformation = UserMessagingPlatform.consent_information
	if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(_on_consent_form_loaded, _on_consent_form_failed)
	else:
		_start_ads()


func _on_consent_info_failed(_error: FormError) -> void:
	# Sans réponse du serveur de consentement, le SDK sert des pubs limitées selon la loi locale.
	_start_ads()


func _on_consent_form_loaded(form: ConsentForm) -> void:
	form.show(func(_error: FormError) -> void: _start_ads())


func _on_consent_form_failed(_error: FormError) -> void:
	_start_ads()


func _start_ads() -> void:
	if _ready_to_load:
		return
	_ready_to_load = true
	_apply_consent()
	# Le SDK refuse tout chargement avant la fin de l'initialisation (il ferait planter l'appli).
	var configuration: RequestConfiguration = RequestConfiguration.new()
	configuration.test_device_ids = DEBUG_TEST_DEVICES.duplicate()
	MobileAds.set_request_configuration(configuration)
	var listener: OnInitializationCompleteListener = OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus) -> void: _on_initialized.call_deferred()
	MobileAds.initialize(listener)


## Le choix du joueur vaut aussi pour les statistiques (voir ConsentPolicy).
func _apply_consent() -> void:
	Analytics.set_consent(ConsentPolicy.analytics_allowed(
		_consent_status(),
		OS.is_debug_build(),
		_read_tcf_string("IABTCF_PurposeConsents"),
		_read_tcf_string("IABTCF_VendorConsents"),
	))
	consent_updated.emit()


## Lit une chaîne TCF écrite par UMP dans les préférences partagées par défaut d'Android.
## Retourne "" si elle est absente ou illisible.
func _read_tcf_string(key: String) -> String:
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var context: Object = runtime.call("getApplicationContext")
	if context == null:
		context = runtime.call("getActivity")
	var manager: Object = JavaClassWrapper.wrap("android.preference.PreferenceManager")
	if context == null or manager == null:
		return ""
	var prefs: Object = manager.call("getDefaultSharedPreferences", context)
	if prefs == null:
		return ""
	var value: Variant = prefs.call("getString", key, "")
	return value if value is String else ""


## Traduit le statut UMP du plugin en statut de ConsentPolicy.
func _consent_status() -> ConsentPolicy.Status:
	match UserMessagingPlatform.consent_information.get_consent_status():
		ConsentInformation.ConsentStatus.OBTAINED:
			return ConsentPolicy.Status.OBTAINED
		ConsentInformation.ConsentStatus.NOT_REQUIRED:
			return ConsentPolicy.Status.NOT_REQUIRED
		ConsentInformation.ConsentStatus.REQUIRED:
			return ConsentPolicy.Status.REQUIRED
		_:
			return ConsentPolicy.Status.UNKNOWN


func _on_initialized() -> void:
	_load_rewarded()
	_load_interstitial()


# --- Chargement ---------------------------------------------------------------

func _load_rewarded() -> void:
	var callback: RewardedAdLoadCallback = RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: RewardedAd) -> void: _rewarded = ad
	callback.on_ad_failed_to_load = func(_error: LoadAdError) -> void: _retry(_load_rewarded)
	RewardedAdLoader.new().load(_rewarded_id, AdRequest.new(), callback)


func _load_interstitial() -> void:
	var callback: InterstitialAdLoadCallback = InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: InterstitialAd) -> void: _interstitial = ad
	callback.on_ad_failed_to_load = func(_error: LoadAdError) -> void: _retry(_load_interstitial)
	InterstitialAdLoader.new().load(_interstitial_id, AdRequest.new(), callback)


func _retry(loader: Callable) -> void:
	get_tree().create_timer(RETRY_SECONDS).timeout.connect(loader)


func _finish_rewarded() -> void:
	if _rewarded != null:
		_rewarded.destroy()
		_rewarded = null
	_load_rewarded()
	var done: Callable = _rewarded_done
	_rewarded_done = Callable()
	if done.is_valid():
		done.call_deferred(_earned)


func _finish_interstitial() -> void:
	if _interstitial != null:
		_interstitial.destroy()
		_interstitial = null
	_load_interstitial()
	var done: Callable = _interstitial_done
	_interstitial_done = Callable()
	if done.is_valid():
		done.call_deferred()
