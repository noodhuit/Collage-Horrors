extends Node
## Automated play-through used for headless checks (and screenshots when rendered).
## Env: SHOTS=<dir> saves screenshots, TS=<n> speeds up time,
## CHOICE=0|1 picks cooperate / refuse with the Society Member.

var shots := OS.get_environment("SHOTS")
var choice := int(OS.get_environment("CHOICE")) if OS.get_environment("CHOICE") != "" else 0
var fails := 0
const RestartChecks := preload("res://tests/restart_checks.gd")
const RAW := ["INT ", "STR ", "STL", "CHA ", "HP ", "_trust", "society_", "stealth", "student_id", "= "]

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func idle(maxt := 30.0) -> void:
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
	if not cond:
		fails += 1
	print(("PASS " if cond else "FAIL ") + msg)

## Looks through every visible piece of on-screen text for raw variable names.
func raw_text_on_screen() -> Array:
	var found := []
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is CanvasItem and not n.is_visible_in_tree():
			continue
		var t := ""
		if n is Label or n is Button:
			t = n.text
		elif n is RichTextLabel:
			t = n.get_parsed_text()
		for r in RAW:
			if t.find(r) != -1:
				found.append(t)
				break
	return found

func walk_to(p: Vector2) -> void:
	scene().player.position = p
	await wait(0.15)

func _ready() -> void:
	Game.auto_advance = OS.get_environment("MANUAL") == ""
	Engine.time_scale = float(OS.get_environment("TS")) if OS.get_environment("TS") != "" else 1.0
	var st = Game.stats
	get_tree().change_scene_to_file(Game.TITLE)
	await wait(0.8)
	await shot("01_title")
	scene()._start()
	await wait(1.0)
	await idle()
	check(scene().name == "Dorm", "dorm loaded after title")
	check(Game.hud_health.is_visible_in_tree(), "exploration health bar visible")
	check(Game.hud_health.bar.value == st.hp and Game.hud_health.bar.max_value == st.max_hp, "health bar matches health (%d/%d)" % [st.hp, st.max_hp])
	check(raw_text_on_screen().is_empty(), "no raw variable text in dorm HUD %s" % [raw_text_on_screen()])
	await shot("02_dorm")

	# character record + using tea from the satchel
	st.damage(10)
	await wait(0.6)
	check(Game.hud_health.bar.value == st.hp, "HUD health bar updates on damage (%d)" % st.hp)
	Game.open_character_menu()
	await wait(0.4)
	check(Game.character_menu.visible and Game.character_menu.rows.size() == 4, "Student Record shows four attributes")
	check(raw_text_on_screen().is_empty(), "no raw variable text in Student Record %s" % [raw_text_on_screen()])
	await shot("03_student_record")
	var hp_before: int = st.hp
	Game.character_menu._use("tea")
	await wait(0.6)
	check(st.hp == hp_before + 10 and st.item_count("tea") == 2, "tea from satchel heals (%d -> %d), 2 left" % [hp_before, st.hp])
	check(Game.hud_health.bar.value == st.hp, "HUD health bar updates on healing")
	await Game.character_menu.close()
	await wait(0.2)
	check(not Game.busy, "closing the record returns control")

	# laptop dialogue (screenshot for typography)
	var dorm := scene()
	Game.auto_advance = false
	await walk_to(Vector2(455, 200))
	dorm.player.face("up")
	dorm.try_interact()
	await wait(2.2)
	await shot("04_dialogue")
	Game.auto_advance = true
	Game.dialogue.advanced.emit()
	Game.test_choice = 0
	await idle()
	check(st.xp("charisma") == 1 and st.journalism_trust == 1, "laptop reply gives charisma experience and club standing")
	dorm.try_interact()
	await idle()
	check(st.xp("charisma") == 1, "replying again gives nothing more")

	# to the hallway
	await walk_to(Vector2(582, 140))
	await walk_to(Vector2(582, 124))
	await wait(1.0)
	await idle()
	check(scene().name == "Hallway", "dorm door leads to hallway")
	var hall := scene()
	check(hall.boss != null and hall.society == null, "boss present, Society Member not yet")
	await walk_to(Vector2(700, 176))
	await walk_to(Vector2(900, 182))
	check(scene() == hall and not hall.encountering, "can sneak past boss along the wall")
	await walk_to(Vector2(1184, 150))
	await walk_to(Vector2(1184, 132))
	await wait(1.0)
	await idle()
	check(scene().name == "Classroom", "hallway door leads to classroom")
	check(st.level("intelligence") == 2, "entering class raises Intelligence to 2 (xp %d)" % st.xp("intelligence"))
	await shot("05_classroom")
	# same day again: no reward
	await walk_to(Vector2(62, 134))
	await wait(1.0)
	await idle()
	await walk_to(Vector2(1184, 132))
	await wait(1.0)
	await idle()
	check(st.level("intelligence") == 2 and st.xp("intelligence") == 0, "second visit on the same day gives nothing")

	# sleep to start day 2, then attend Rhetoric
	await walk_to(Vector2(62, 134))
	await wait(1.0)
	await idle()
	await walk_to(Vector2(92, 140))
	await walk_to(Vector2(92, 126))
	await wait(1.0)
	await idle()
	check(scene().name == "Dorm", "back in dorm")
	Game.test_choice = 0
	await scene()._bed()
	check(Game.day == 2 and st.hp == st.max_hp, "sleeping starts day 2 and restores health")
	await walk_to(Vector2(582, 124))
	await wait(1.0)
	await idle()
	await walk_to(Vector2(1184, 150))
	await walk_to(Vector2(1184, 132))
	await wait(1.0)
	await idle()
	check(st.xp("intelligence") == 2 and st.xp("charisma") == 2, "day 2 Rhetoric gives Intelligence and Charisma experience")
	await walk_to(Vector2(62, 134))
	await wait(1.0)
	await idle()

	# fight
	hall = scene()
	check(not st.acts_first(), "Speed 1 is slower than the boss")
	await walk_to(Vector2(740, 262))
	var tw := 0
	while scene().name != "Battle" and tw < 100:
		await wait(0.1)
		tw += 1
	check(scene().name == "Battle", "approaching boss starts battle")
	await wait(3.0)
	var b := scene()
	check(b.player_health.bar.value == st.hp, "battle health bar uses the same health (%d)" % st.hp)
	check(raw_text_on_screen().is_empty(), "no raw variable text in battle %s" % [raw_text_on_screen()])
	await shot("06_battle_menu")
	b._on_fight()
	await wait(0.3)
	await shot("07_battle_moves")
	b._main_menu()
	var turns := 0
	var guard := 0
	var used_study := false
	while scene() == b and turns < 30 and guard < 800:
		guard += 1
		if not b.acting and b.cmd_panel.visible:
			turns += 1
			if not used_study:
				used_study = true
				b._on_study()
			elif st.hp < 15 and st.has_item("tea"):
				b._on_bag()
			else:
				b._on_move(1 if b.pp[1] > 0 else 0)
		await wait(0.2)
	await wait(1.0)
	await idle()
	print("battle ended after %d turns, health %d, defeated=%s, room=%s" % [turns, st.hp, Game.flags.get("boss_defeated", false), scene().name])
	if scene().name != "Hallway":
		print("FAIL lost the battle; cannot test the rest")
		get_tree().quit(1)
		return
	check(st.has_claimed("boss1_strength") and st.level("strength") == 2, "win grants Strength (level %d)" % st.level("strength"))
	check(st.has_claimed("boss1_speed") and st.has_claimed("boss1_intelligence"), "win grants Speed and Intelligence experience")
	check(st.max_hp == 40, "Strength 2 raises maximum health to 40 (%d)" % st.max_hp)
	hall = scene()
	await shot("08_after_win")

	# ID pickup: card and glow must both disappear
	var lights_near := func() -> int:
		var n := 0
		for c in scene().world.get_children():
			for l in c.find_children("*", "PointLight2D", true, false):
				if l.global_position.distance_to(Vector2(800, 262)) < 4: n += 1
		for l in scene().get_children():
			if l is PointLight2D and l.global_position.distance_to(Vector2(800, 262)) < 4: n += 1
		return n
	check(lights_near.call() == 1, "ID glow present before pickup")
	Game.busy = true
	for it in hall.interactables.duplicate():
		if it.label == "Something on the floor":
			await it.cb.call()
	Game.busy = false
	await wait(0.2)
	check(lights_near.call() == 0, "ID glow removed together with the card")
	check(st.has_item("student_id"), "ID in satchel")
	var labels: Array = hall.interactables.map(func(i): return i.label)
	check(not labels.has("Something on the floor"), "ID cannot be collected twice")

	# Society Member: she calls the player over when they approach
	check(hall.society != null, "Society Member waiting in the hallway")
	var soc_before: int = st.society_trust
	var cha_xp_before: int = st.xp("charisma") + 10 * st.level("charisma")
	Game.test_choice = choice
	await walk_to(hall.SOCIETY_POS + Vector2(-70, 0))
	await wait(0.5)
	await idle()
	var outcome: String = Game.flags.get("society_choice", "")
	print("society outcome: %s, q1: %s, trust %d -> %d" % [outcome, Game.flags.get("society_q1", ""), soc_before, st.society_trust])
	if choice == 0:
		check(outcome == "gave_id" and not st.has_item("student_id"), "cooperating hands over the ID")
		check(st.society_trust == soc_before + 3, "cooperating raises Society standing by 3")
	else:
		check(outcome == "kept_id" and st.has_item("student_id"), "refusing keeps the ID")
		check(st.society_trust == soc_before - 3 and st.suspicion == 2, "refusing lowers Society standing and raises suspicion")
	var cha_after: int = st.xp("charisma") + 10 * st.level("charisma")
	check(cha_after > cha_xp_before, "talking to the Society builds Charisma")
	var snapshot := [st.society_trust, st.suspicion, st.level("charisma"), st.xp("charisma"), st.item_count("student_id")]
	hall.try_interact()
	await idle()
	await walk_to(hall.SOCIETY_POS + Vector2(0, 36))
	scene().player.face("up")
	scene().try_interact()
	await idle()
	var snap2 := [st.society_trust, st.suspicion, st.level("charisma"), st.xp("charisma"), st.item_count("student_id")]
	check(snapshot == snap2, "talking again changes nothing %s" % [snap2])
	await shot("09_society")

	# persistence across scenes (classroom and back; the dorm would end the night)
	check(Game.hud_objective.text == "Objective: Return to your dorm room", "objective now says to return to the dorm")
	await walk_to(Vector2(1184, 150))
	await walk_to(Vector2(1184, 132))
	await wait(1.0)
	await idle()
	await walk_to(Vector2(62, 134))
	await wait(1.0)
	await idle()
	hall = scene()
	check(scene().name == "Hallway" and lights_near.call() == 0, "ID and glow stay gone after leaving and returning")
	check(snap2 == [st.society_trust, st.suspicion, st.level("charisma"), st.xp("charisma"), st.item_count("student_id")], "decision persists across scenes")
	Game.open_character_menu()
	await wait(0.4)
	await shot("10_record_after")
	check(raw_text_on_screen().is_empty(), "no raw variable text at the end %s" % [raw_text_on_screen()])
	await Game.character_menu.close()
	await wait(0.2)

	# WIN: walk back into the dorm
	await walk_to(Vector2(92, 140))
	await walk_to(Vector2(92, 126))
	await wait(2.5)
	check(Game.ended and Game.end_screen.visible and Game.end_screen.result == "win", "reaching the dorm shows the win screen")
	check(Game.end_screen.title_label.text == "Night Survived", "win screen title")
	check(Game.busy, "gameplay is blocked on the win screen")
	var pos_before: Vector2 = scene().player.position
	Input.action_press("move_up")
	await wait(0.4)
	Input.action_release("move_up")
	check(scene().player.position == pos_before, "player cannot move on the win screen")
	await shot("11_win")

	# RESTART after winning
	Game.end_screen.play_again.pressed.emit()
	await wait(1.5)
	await idle()
	var problems: Array = RestartChecks.fresh_night_failures(get_tree())
	check(problems.is_empty(), "restart after winning gives a fresh night %s" % [problems])
	await walk_to(Vector2(582, 124))
	await wait(1.0)
	await idle()
	hall = scene()
	check(hall.boss != null and hall.society == null and lights_near.call() == 0, "after restart the boss is back, no ID and no Society Member")
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
