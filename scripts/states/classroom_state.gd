extends WorldState
## One class interaction = one skill increase + clock advance (no classroom simulation).

func _map_rows() -> PackedStringArray:
	return PackedStringArray([
		"####################",
		"#..................#",
		"#..TT..TT..TT..TT..#",
		"#..................#",
		"#..TT..TT..TT..TT..#",
		"#..................#",
		"#..................#",
		"#########DD#########",
	])

func _theme() -> int:
	return TileGrid.Zone.SAFE

func _spawn() -> Vector2i:
	return Vector2i(10, 5)

func hud_text() -> String:
	var s := Session.stats
	return "CLASSROOM  %s   STR %d  STE %d  CHA %d\n[Q] Strength  [Z] Stealth  [X] Charisma class (90m)  [Esc] Dorm" % [clock_line(), s.strength, s.stealth, s.charisma]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Q: _attend(PlayerStats.Skill.STRENGTH)
			KEY_Z: _attend(PlayerStats.Skill.STEALTH)
			KEY_X: _attend(PlayerStats.Skill.CHARISMA)
			KEY_ESCAPE: States.change_state(States.Id.DORM)

func _attend(skill: PlayerStats.Skill) -> void:
	if not Session.clock.perform(GameClock.Action.CLASS):
		return
	Session.stats.train(skill)
	if Session.clock.is_day_over():
		States.change_state(States.Id.DORM)
