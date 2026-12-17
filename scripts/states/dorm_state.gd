extends WorldState
## Safe hub: sleep, choose the next activity.

func _map_rows() -> PackedStringArray:
	return PackedStringArray([
		"##############",
		"#BB.......SSS#",
		"#BB..........#",
		"#............#",
		"#.....TT.....#",
		"#............#",
		"#............#",
		"######DD######",
	])

func _theme() -> int:
	return TileGrid.Zone.SAFE

func _spawn() -> Vector2i:
	return Vector2i(6, 5)

func hud_text() -> String:
	return "DORM  %s\n[1] Sleep  [2] Classroom  [3] Restricted area  [Esc] Title" % clock_line()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: Session.clock.perform(GameClock.Action.SLEEP)
			KEY_2: States.change_state(States.Id.CLASSROOM)
			KEY_3: States.change_state(States.Id.STEALTH_MISSION)
			KEY_ESCAPE: States.change_state(States.Id.TITLE)
