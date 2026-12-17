extends WorldState
## Restricted-area exploration. Patrol AI / vision cones plug in here in the next step.

func _map_rows() -> PackedStringArray:
	return PackedStringArray([
		"##############################",
		"#............#...............#",
		"#............#...............#",
		"#............D...............#",
		"#...SS.......#......TT.......#",
		"#............#######L#########",
		"#............................#",
		"#............................#",
		"######D#######################",
		"     #.#",
		"     #.#",
		"     #D#",
	])

func _theme() -> int:
	return TileGrid.Zone.RESTRICTED

func _spawn() -> Vector2i:
	return Vector2i(6, 10)

func hud_text() -> String:
	var m := Session.metrics
	return "RESTRICTED  %s   Journalism %d  Society %d  Suspicion %d\n[Space] Investigate (60m)  [F1-F3] debug metrics  [Esc] Dorm" % [clock_line(), m.journalism_trust, m.society_trust, m.suspicion_level]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				if Session.clock.perform(GameClock.Action.INVESTIGATE):
					Session.metrics.add_suspicion(2)  # placeholder cost of snooping
					if Session.clock.is_day_over():
						States.change_state(States.Id.DORM)
			KEY_ESCAPE: States.change_state(States.Id.DORM)
