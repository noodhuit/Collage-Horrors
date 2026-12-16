extends Node

var fails := 0
var lines: Array = []   # [speaker, text] of every dialogue line shown
var shots := OS.get_environment("SHOTS")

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

func scene() -> Node:
	return get_tree().current_scene

func shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots + "/" + name + ".png")

func go(path: String, spawn: String) -> void:
	Game.change_room(path, spawn)
	await wait(0.6)
	await idle()

func said(fragment: String) -> bool:
	for l in lines:
		if str(l[1]).find(fragment) != -1:
			return true
	return false

## Checks one character's SpriteFrames against the sheet layout.
func check_frames(prefix: String, walk_len: int, sheet_for_up: String) -> void:
	var sf: SpriteFrames = Game.character_frames(prefix)
	for dir in ["down", "left", "right", "up"]:
		for kind in ["walk_", "idle_"]:
			check(sf.has_animation(kind + dir), "%s has %s%s" % [prefix, kind, dir])
		var n := sf.get_frame_count("walk_" + dir)
		check(n == walk_len, "%s walk_%s has %d frames (expected %d)" % [prefix, dir, n, walk_len])
		check(sf.get_animation_loop("walk_" + dir), "%s walk_%s loops" % [prefix, dir])
		var expected_sheet := "%s_%s.png" % [prefix, dir if dir != "up" else sheet_for_up]
		var regions := {}
		for i in n:
			var at: AtlasTexture = sf.get_frame_texture("walk_" + dir, i)
			check(at.atlas.resource_path.ends_with(expected_sheet), "%s walk_%s frame %d comes from %s" % [prefix, dir, i, expected_sheet])
			var r := at.region
			check(r.size == Vector2(64, 64) and int(r.position.x) % 64 == 0 and r.position.y == 0 and r.end.x <= at.atlas.get_width(),
				"%s walk_%s frame %d is a whole 64x64 cell %s" % [prefix, dir, i, r])
			regions[r.position.x] = true
			# same feet line and height as Isabelle (bottom row 61, ~59 px tall)
			var img := at.atlas.get_image().get_region(Rect2i(r))
			var used := img.get_used_rect()
			check(used.end.y == 62 and used.size.y >= 56 and used.size.y <= 62,
				"%s walk_%s frame %d: feet row %d, height %d" % [prefix, dir, i, used.end.y - 1, used.size.y])
		check(regions.size() == (3 if prefix != "cricket" else 4), "%s walk_%s uses separate cells (%d)" % [prefix, dir, regions.size()])
		var idle_tex: AtlasTexture = sf.get_frame_texture("idle_" + dir, 0)
		check(sf.get_frame_count("idle_" + dir) == 1 and idle_tex.region.position.x == 64, "%s idle_%s is the standing frame" % [prefix, dir])

func _ready() -> void:
	Game.auto_advance = true
	Game.test_choice = 0
	Engine.time_scale = float(OS.get_environment("TS")) if OS.get_environment("TS") != "" else 1.0
	Game.dialogue.line_shown.connect(func(sp, t): lines.append([sp, t]))
	var st = Game.stats

	# ---- Isabelle is unchanged: 3-frame strips, walk 0-1-2-1, idle = frame 1
	var pf: SpriteFrames = Game.player_frames()
	for dir in ["down", "left", "right", "up"]:
		var xs := []
		for i in pf.get_frame_count("walk_" + dir):
			xs.append(pf.get_frame_texture("walk_" + dir, i).region.position.x)
		var at: AtlasTexture = pf.get_frame_texture("walk_" + dir, 0)
		check(xs == [0.0, 64.0, 128.0, 64.0] and at.atlas.resource_path.ends_with("player_%s.png" % dir), "Isabelle walk_%s unchanged %s" % [dir, xs])

	# ---- sprite sheets and animations
	check_frames("journalist", 4, "up")
	check_frames("cricket", 4, "down")   # the cricket sheet has no back-facing row

	# ---- new game, intro, then classroom
	get_tree().change_scene_to_file(Game.TITLE)
	await wait(0.5)
	scene()._start()
	await wait(1.0)
	await idle()
	await go(Game.CLASSROOM, "from_hall")
	var room := scene()
	var wren: CharacterBody2D = room.wren
	check(wren != null and wren.prefix == "journalist", "Wren is in Lecture Hall IV")
	check(wren.position.distance_to(Vector2(160, 170)) < 1.0, "Wren starts at the back of the classroom by the chalkboard")
	check(wren.sprite.animation == "idle_up", "Wren idles facing the chalkboard")
	# she pauses, then walks right along her patrol
	var start := wren.position
	var saw_walk_right := false
	var t := 0.0
	while t < 6.0:
		await wait(0.1)
		t += 0.1
		if wren.sprite.animation == "walk_right":
			saw_walk_right = true
			break
	check(saw_walk_right and wren.position.x > start.x, "Wren walks right with walk_right")
	var t2 := 0.0
	while wren.sprite.animation != "walk_left" and t2 < 20.0:
		await wait(0.2)
		t2 += 0.2
	check(wren.sprite.animation == "walk_left", "Wren walks back with walk_left")
	# no sliding: when she isn't moving she must not be in a walk animation
	var p0 := wren.position
	await wait(0.05)
	var moving := wren.position.distance_to(p0) > 0.01
	check(moving == wren.sprite.animation.begins_with("walk_"), "Wren's animation matches whether she is moving")
	await shot("13_wren_walk")

	# ---- interaction prompt
	room.player.position = wren.position + Vector2(-26, 0)
	room.player.face("right")
	await wait(0.15)
	var it = room._nearest_interactable()
	check(it != null and it.label == "Journalism Club Member", "prompt offers 'Journalism Club Member' before meeting")
	check(room.prompt.visible and room.prompt.text.find("Journalism Club Member") != -1, "prompt is shown on screen")

	# ---- first conversation (blocks movement and repeat triggers)
	Game.auto_advance = false
	room.try_interact()
	await wait(0.4)
	check(Game.busy and wren.talking and wren.velocity == Vector2.ZERO, "talking stops Wren and freezes the player")
	check(wren.sprite.animation == "idle_left", "Wren turns to face the player")
	await shot("14_wren_dialogue")
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	var lines_before := lines.size()
	room.player._unhandled_input(ev)  # a second E press mid-conversation
	await wait(0.2)
	check(lines.size() == lines_before, "pressing E again mid-conversation doesn't start another")
	Game.auto_advance = true
	Game.dialogue.advanced.emit()
	await idle()
	check(said("Wren Ashby. Journalism Club"), "intro dialogue shown")
	check(not Game.busy and not wren.talking, "control returns after the conversation")
	check(Game.flags.get("wren_met", false) and Game.flags.get("wren_source", false), "Wren remembers meeting you and that you agreed to be a source")
	check(st.journalism_trust == 1, "becoming her source raises Journalism Club standing (%d)" % st.journalism_trust)
	var cha: int = st.xp("charisma")
	check(it.label == "Wren Ashby", "prompt now uses her name")
	# repeat talks: rumours, no repeated intro, no extra rewards
	lines.clear()
	room.try_interact()
	await idle()
	room.try_interact()
	await idle()
	check(not said("Wren Ashby. Journalism Club"), "intro isn't repeated")
	check(said("Rumour one") and said("Rumour two"), "later talks give new rumours")
	check(st.xp("charisma") == cha and st.journalism_trust == 1, "talking again gives no extra rewards")

	# ---- Teddy in the hallway
	await go(Game.HALLWAY, "from_class")
	room = scene()
	var teddy: CharacterBody2D = room.teddy
	check(teddy != null and teddy.prefix == "cricket", "Teddy is in the east wing hallway")
	check(teddy.position.distance_to(Vector2(240, 204)) < 40.0, "Teddy patrols near the dorm end, away from the ghost")
	var dirs := {}
	t = 0.0
	while t < 14.0 and dirs.size() < 2:
		await wait(0.1)
		t += 0.1
		if teddy.sprite.animation.begins_with("walk_"):
			dirs[teddy.sprite.animation] = true
	check(dirs.has("walk_right") and dirs.has("walk_left"), "Teddy walks both ways %s" % [dirs.keys()])
	room.player.position = teddy.position + Vector2(0, 26)
	room.player.face("up")
	await wait(0.15)
	it = room._nearest_interactable()
	check(it != null and it.label == "Cricket Team Member", "prompt offers 'Cricket Team Member'")
	lines.clear()
	room.try_interact()
	await idle()
	check(said("Teddy Harcourt. First XI"), "Teddy's intro shown")
	check(said("nobody looks at her"), "before the fight he won't look at the ghost")
	check(Game.flags.get("teddy_met", false) and it.label == "Teddy Harcourt", "Teddy remembers you")
	await shot("15_teddy")

	# ---- state survives scene changes, NPCs aren't duplicated
	await go(Game.DORM, "from_hall")
	await go(Game.HALLWAY, "from_dorm")
	room = scene()
	var npcs: Array = room.world.get_children().filter(func(n): return n.get_script() == preload("res://scripts/npc.gd"))
	check(npcs.size() == 1, "one NPC in the hallway before the boss (%d)" % npcs.size())
	var labels: Array = room.interactables.map(func(i): return i.label)
	check(labels.has("Teddy Harcourt") and not labels.has("Cricket Team Member"), "Teddy's name persists after leaving")

	# ---- later story steps unlock new lines
	Game.flags["boss_defeated"] = true
	Game.flags["got_student_id"] = true
	st.add_item("student_id")
	await go(Game.CLASSROOM, "from_hall")
	room = scene()
	room.player.position = room.wren.position + Vector2(0, 26)
	room.player.face("up")
	await wait(0.15)
	lines.clear()
	room.try_interact()
	await idle()
	check(said("That's your face. Issued 1962") and Game.flags.get("wren_saw_id", false), "with the ID, Wren reacts to it")
	check(st.journalism_trust == 2, "showing her the ID raises Journalism Club standing once (%d)" % st.journalism_trust)
	room.try_interact()
	await idle()
	check(st.journalism_trust == 2, "and only once")
	Game.flags["society_choice"] = "kept_id"
	await go(Game.HALLWAY, "from_class")
	room = scene()
	check(room.society != null and room.teddy != null, "after the boss, Imogen and Teddy are both in the hallway")
	room.player.position = room.teddy.position + Vector2(0, 26)
	room.player.face("up")
	await wait(0.15)
	lines.clear()
	room.try_interact()
	await idle()
	check(said("keep an eye on you"), "Teddy reacts to keeping the ID from Imogen")
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)
