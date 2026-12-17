extends Node
## Headless smoke test:  godot --headless --path . res://tests/smoke_test.tscn

var failures := 0

func settle() -> void:
	await get_tree().process_frame
	while States.is_busy():
		await get_tree().process_frame
	await get_tree().process_frame

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		failures += 1
		print("  FAIL ", msg)

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	var states: Node = States
	var session: Node = Session
	await get_tree().process_frame
	states.fade_time = 0.0
	await settle()

	print("-- viewport / coordinates")
	check(get_tree().root.get_visible_rect().size == Vector2(320, 180), "base resolution is 320x180")
	check(TileGrid.world_to_tile(Vector2(33, 17)) == Vector2i(2, 1), "world_to_tile(33,17) == (2,1)")
	check(TileGrid.tile_to_world(Vector2i(3, 2)) == Vector2(48, 32), "tile_to_world(3,2) == (48,32)")
	check(TileGrid.world_to_tile(Vector2(-1, -1)) == Vector2i(-1, -1), "negative world coords floor correctly")

	print("-- state machine")
	check(states.current_id == states.Id.TITLE, "starts on TITLE")
	for id in [states.Id.DORM, states.Id.CLASSROOM, states.Id.STEALTH_MISSION, states.Id.DORM]:
		states.change_state(id)
		await settle()
		check(states.current_id == id, "transition -> %s" % states.Id.keys()[id])
	check(main.get_child_count() == 1 or main.get_child_count() == 2, "old states are freed")

	print("-- art wired to code")
	states.change_state(states.Id.DORM)
	await settle()
	var dorm: WorldState = states.current
	check(dorm.grid.layer.get_used_cells().size() > 50, "tilemap layer populated from tileset.png")
	check(dorm.grid.layer.tile_set.get_source(0).texture != null, "tileset texture loaded")
	check(dorm.player.sprite.sprite_frames.get_frame_count("walk_down") == 4, "player walk anim has 4 frames")
	check(dorm.player.sprite.sprite_frames.get_frame_texture("walk_down", 0).get_size() == Vector2(16, 24), "player frame is 16x24")

	print("-- movement")
	var start := dorm.player.tile
	check(dorm.player.try_step(Vector2i.DOWN), "step into floor allowed")
	for i in 20: await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	check(dorm.player.tile == start + Vector2i.DOWN and not dorm.player.moving, "player ended one tile down")
	dorm.player.place(Vector2i(1, 3))
	check(not dorm.player.try_step(Vector2i.LEFT), "wall blocks movement")
	dorm.player.place(Vector2i(1, 2))
	check(not dorm.player.try_step(Vector2i.UP), "bed prop blocks movement")

	print("-- data: stats / metrics / clock")
	session.reset()
	for i in 20: session.stats.train(PlayerStats.Skill.STEALTH)
	check(session.stats.stealth == PlayerStats.MAX_VALUE, "stat clamps at max")
	session.metrics.add_journalism_trust(150)
	session.metrics.add_society_trust(-20)
	check(session.metrics.journalism_trust == 100 and session.metrics.society_trust == 0, "trust clamps 0..100")
	var fired := []
	session.clock.event_fired.connect(func(id): fired.append(id))
	check(session.clock.time_string() == "08:00", "day starts 08:00")
	for i in 6: session.clock.perform(GameClock.Action.CLASS)  # 6 x 90m = 540m -> 17:00
	check(session.clock.time_string() == "17:00", "6 classes -> 17:00")
	check(fired == ["society_meeting"], "17:00 scheduled event fired once")
	session.clock.perform(GameClock.Action.CLASS)
	check(session.clock.time_string() == "18:30", "another class -> 18:30")
	check(not session.clock.can_perform(GameClock.Action.CLASS) or session.clock.minute_of_day + 90 <= GameClock.DAY_END_MINUTE, "can_perform respects day end")
	for i in 10: session.clock.perform(GameClock.Action.INVESTIGATE)
	check(session.clock.minute_of_day <= GameClock.DAY_END_MINUTE, "clock never passes day end")
	session.clock.perform(GameClock.Action.SLEEP)
	check(session.clock.day == 2 and session.clock.time_string() == "08:00", "sleep -> day 2, 08:00")

	print("RESULT: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	get_tree().quit(failures)
