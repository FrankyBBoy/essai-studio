class_name GameOverPanel
extends OverlayPanel
## Écran de fin de partie : score, record, seconde chance (pub récompensée), Rejouer et Menu.

signal continue_requested
signal restart_requested
signal menu_requested


## can_continue : proposer de continuer en regardant une pub (une fois par partie).
func show_result(score: int, best_score: int, can_continue: bool) -> void:
	clear_content()
	add_title(tr("Game over!\nScore: %d") % score)
	if score > best_score:
		var record_label: Label = add_title(tr("New record!"))
		record_label.add_theme_color_override("font_color", AppTheme.COLOR_GOLD)
	else:
		var best_label: Label = add_text(tr("Best score: %d") % best_score)
		best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if can_continue:
		var continue_button: Button = add_button(tr_n("Continue with %d life\n(watch an ad)", "Continue with %d lives\n(watch an ad)", GameConfig.REVIVE_LIVES) % GameConfig.REVIVE_LIVES)
		var style: StyleBoxFlat = AppTheme.button_style(AppTheme.COLOR_ACCENT, AppTheme.COLOR_ACCENT.darkened(0.35), false)
		continue_button.add_theme_stylebox_override("normal", style)
		continue_button.add_theme_stylebox_override("hover", style)
		continue_button.pressed.connect(_emit_and_hide.bind(continue_requested))
	add_button(tr("Play again")).pressed.connect(_emit_and_hide.bind(restart_requested))
	add_button(tr("Main menu")).pressed.connect(_emit_and_hide.bind(menu_requested))
	show()


func _emit_and_hide(which: Signal) -> void:
	hide()
	which.emit()
