extends GutTest


func test_no_interstitial_after_first_run() -> void:
	var policy: AdPolicy = AdPolicy.new()
	assert_false(policy.on_run_finished(false))


func test_interstitial_every_n_runs() -> void:
	var policy: AdPolicy = AdPolicy.new()
	var shown: int = 0
	for i: int in AdPolicy.RUNS_BETWEEN_INTERSTITIALS * 3:
		if policy.on_run_finished(false):
			shown += 1
	assert_eq(shown, 3)


func test_no_interstitial_right_after_a_rewarded_ad() -> void:
	var policy: AdPolicy = AdPolicy.new()
	for i: int in AdPolicy.RUNS_BETWEEN_INTERSTITIALS - 1:
		policy.on_run_finished(false)
	assert_false(policy.on_run_finished(true), "Le joueur vient de regarder une pub.")
	assert_true(policy.on_run_finished(false), "La suivante peut en afficher une.")
