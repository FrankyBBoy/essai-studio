extends GutTest

## Chaînes TCF telles qu'UMP les écrit après « Autoriser » et après « Refuser ».
var accepted_purposes: String = "1111111111"
var refused_purposes: String = "0000000000"
var google_vendor: String = "0".repeat(ConsentPolicy.TCF_GOOGLE_VENDOR_ID - 1) + "1"
var no_vendor: String = "0".repeat(ConsentPolicy.TCF_GOOGLE_VENDOR_ID)


func test_obtained_and_accepted_allows_analytics() -> void:
	assert_true(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.OBTAINED, true, accepted_purposes, google_vendor))
	assert_true(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.OBTAINED, false, accepted_purposes, google_vendor))


func test_obtained_but_refused_denies_analytics() -> void:
	assert_false(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.OBTAINED, true, refused_purposes, no_vendor))


func test_obtained_without_google_vendor_denies() -> void:
	assert_false(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.OBTAINED, true, accepted_purposes, no_vendor))


func test_obtained_without_storage_purpose_denies() -> void:
	assert_false(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.OBTAINED, true, "0111111111", google_vendor))


func test_obtained_without_tcf_data_denies() -> void:
	assert_false(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.OBTAINED, false))


func test_not_required_allows_analytics_outside_forced_eea() -> void:
	assert_true(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.NOT_REQUIRED, false))


func test_not_required_with_forced_eea_refuses() -> void:
	assert_false(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.NOT_REQUIRED, true))


func test_required_or_unknown_refuses() -> void:
	assert_false(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.REQUIRED, false))
	assert_false(ConsentPolicy.analytics_allowed(ConsentPolicy.Status.UNKNOWN, false))


func test_has_consent_positions() -> void:
	assert_true(ConsentPolicy.has_consent("10", 1))
	assert_false(ConsentPolicy.has_consent("10", 2))
	assert_false(ConsentPolicy.has_consent("10", 3))
	assert_false(ConsentPolicy.has_consent("10", 0))
