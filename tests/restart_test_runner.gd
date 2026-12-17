extends Node

const RestartChecks := preload("res://tests/restart_checks.gd")
var fails := 0

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func idle(maxt := 30.0) -> void:
	var t := 0.0
	await wait(0.1)
	while (Game.busy or Game.transitioning) and t < maxt:
		await wait(0.1)
		t += 0.1

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
	print(("PASS " if cond else "FAIL ") + msg)

func walk_to(p: Vector2) -> void:
	get_tree().current_scene.player.position = p
	await wait(0.15)

func _ready() -> void:
	Game.auto_advance = true
	Engine.time_scale = float(OS.get_environment("TS")) if OS.get_environment("TS") != "" else 4.0
	var st = Game.stats
	get_tree().change_scene_to_file(Game.TITLE)
	await wait(0.5)
	get_tree().current_scene._start()
	await wait(1.0)
	await idle()
	check(get_tree().current_scene.name == "Dorm", "game starts in the dorm")
	var fresh: Array = RestartChecks.fresh_night_failures(get_tree())
	check(fresh.is_empty(), "a new game matches the expected starting state %s" % [fresh])

	# make progress so there is something to reset: class (Intelligence), tea used
	await walk_to(Vector2(582, 124))
	await wait(1.0)
	await idle()
	await walk_to(Vector2(1184, 150))
	await walk_to(Vector2(1184, 132))
	await wait(1.0)
	await idle()
	check(st.level("intelligence") == 2, "attending class raised Intelligence")
	await walk_to(Vector2(62, 134))
	await wait(1.0)
	await idle()
	st.use_item("tea")  # does nothing at full health
	st.damage(30)
	st.use_item("tea")
	check(st.item_count("tea") == 2, "used one tea")

	# LOSE for real: walk into the boss with little health and fight
	st.set_hp(3)
	await walk_to(Vector2(740, 262))
	var t := 0
	while get_tree().current_scene.name != "Battle" and t < 100:
		await wait(0.1)
		t += 1
	check(get_tree().current_scene.name == "Battle", "boss encounter starts")
	var b := get_tree().current_scene
	var guard := 0
	while not Game.ended and guard < 1500 and get_tree().current_scene == b:
		guard += 1
		if not b.acting and b.cmd_panel.visible:
			b._on_move(0 if b.pp[0] > 0 else 2)
		await wait(0.1)
	await wait(1.0)
	check(Game.ended and Game.end_screen.result == "lose", "losing all health in battle shows the game-over screen")
	check(Game.end_screen.title_label.text == "You Were Taken", "game-over title")
	check(st.hp == 0, "health is 0 at game over")
	check(Game.busy, "gameplay is blocked on the game-over screen")
	if OS.get_environment("SHOTS") != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/12_game_over.png")

	# RESTART after losing, twice in a row to catch duplication
	for round in 2:
		Game.end_screen.play_again.pressed.emit()
		await wait(1.5)
		await idle()
		var problems: Array = RestartChecks.fresh_night_failures(get_tree())
		check(problems.is_empty(), "restart %d gives a fresh night %s" % [round + 1, problems])
		if round == 0:
			# go back out: boss must be back, and class must reward again
			await walk_to(Vector2(582, 124))
			await wait(1.0)
			await idle()
			var hall := get_tree().current_scene
			check(hall.name == "Hallway" and hall.boss != null and not hall.encountering, "boss is back in its starting spot")
			await walk_to(Vector2(1184, 150))
			await walk_to(Vector2(1184, 132))
			await wait(1.0)
			await idle()
			check(st.level("intelligence") == 2, "class rewards Intelligence again after restart")
			Game.game_over()
			await wait(0.5)
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
