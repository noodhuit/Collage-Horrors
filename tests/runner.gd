extends Node
## Automated play-through used for headless checks (and screenshots when rendered).

var shots := OS.get_environment("SHOTS")

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func idle(maxt := 20.0) -> void:
	var t := 0.0
	await wait(0.1)
	while (Game.busy or Game.transitioning) and t < maxt:
		await wait(0.1)
		t += 0.1

func scene() -> Node:
	return get_tree().current_scene

func shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots + "/" + name + ".png")

func check(cond: bool, msg: String) -> void:
	print(("PASS " if cond else "FAIL ") + msg)

func _ready() -> void:
	Game.auto_advance = OS.get_environment("MANUAL") == ""
	Engine.time_scale = float(OS.get_environment("TS")) if OS.get_environment("TS") != "" else 1.0
	get_tree().change_scene_to_file(Game.TITLE)
	await wait(0.8)
	await shot("01_title")
	scene()._start()
	await wait(1.0)
	await idle()
	check(scene().name == "Dorm", "dorm loaded after title")
	await shot("02_dorm")
	var dorm := scene()
	check(dorm.interactables.size() >= 3, "dorm has interactables: %d" % dorm.interactables.size())
	Game.auto_advance = false
	dorm.player.position = Vector2(455, 200)
	dorm.player.face("up")
	await wait(0.2)
	dorm.try_interact()
	await wait(1.6)
	await shot("03_laptop_dialogue")
	Game.auto_advance = true
	Game.dialogue.advanced.emit()
	await idle()
	check(Game.flags.get("laptop_replied", false), "laptop reply recorded (journalism=%d society=%d)" % [Game.journalism_trust, Game.society_trust])
	# walk into door
	dorm.player.position = Vector2(582, 140)
	await wait(0.2)
	dorm.player.position = Vector2(582, 124)
	await wait(2.0)
	check(scene().name == "Hallway", "dorm door leads to hallway")
	await idle()
	var hall := scene()
	check(hall.boss != null, "boss present in hallway")
	await shot("04_hallway")
	# sneak past along the wall to the classroom
	hall.player.position = Vector2(700, 176)
	await wait(0.8)
	await shot("04b_hallway_boss")
	hall.player.position = Vector2(900, 182)
	await wait(0.3)
	check(scene() == hall and not hall.encountering, "can sneak past boss along the wall")
	var int_before: int = Game.stats.intelligence
	hall.player.position = Vector2(1184, 150)
	await wait(0.1)
	hall.player.position = Vector2(1184, 132)
	await wait(1.0)
	check(scene().name == "Classroom", "hallway door leads to classroom")
	await wait(1.5)
	await shot("05_classroom")
	await idle()
	check(Game.stats.intelligence == int_before + 1, "intelligence rose on entering classroom (%d -> %d)" % [int_before, Game.stats.intelligence])
	# back to hall, then re-enter classroom for another +1
	scene().player.position = Vector2(62, 134)
	await wait(1.0)
	await idle()
	check(scene().name == "Hallway", "classroom door leads back to hallway")
	await idle()
	scene().player.position = Vector2(1184, 132)
	await wait(1.0)
	await idle()
	check(Game.stats.intelligence == int_before + 2, "intelligence rose again on second visit (%d)" % Game.stats.intelligence)
	scene().player.position = Vector2(62, 134)
	await wait(1.0)
	await idle()
	hall = scene()
	# walk into the boss
	hall.player.position = Vector2(740, 262)
	await wait(4.0)
	check(scene().name == "Battle", "approaching boss starts battle")
	await wait(4.0)
	var b := scene()
	await shot("06_battle_menu")
	b._on_fight()
	await wait(0.3)
	await shot("07_battle_moves")
	b._main_menu()
	var turns := 0
	var guard := 0
	while scene() == b and turns < 30 and guard < 600:
		guard += 1
		if not b.acting and b.cmd_panel.visible:
			turns += 1
			var mv := 1 if b.pp[1] > 0 else 0
			if Game.hp < 12 and Game.tea > 0:
				b._on_bag()
			else:
				b._on_move(mv)
			if turns == 1:
				await wait(1.6)
				await shot("08_battle_attack")
		await wait(0.2)
	await wait(4.0)
	print("battle ended after %d turns, hp=%d, defeated=%s, room=%s" % [turns, Game.hp, Game.flags.get("boss_defeated", false), scene().name])
	check(scene().name in ["Hallway", "Dorm"], "battle returns to a room")
	if scene().name == "Hallway":
		await shot("09_after_win")
	print("DONE")
	get_tree().quit()
