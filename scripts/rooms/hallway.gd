extends "res://scripts/room.gd"
## Hallway: connects dorm and classroom. The first boss waits on the runner.

const BOSS_POS := Vector2(800, 262)

var boss: AnimatedSprite2D
var boss_body: StaticBody2D
var encountering := false
var grace := 0.0
var alert: Label


func _init() -> void:
	room_name = "East Wing Hallway"
	bg_path = "res://assets/rooms/hallway.png"
	room_size = Vector2(1280, 360)
	wall_h = 130.0
	darkness = Color(0.46, 0.42, 0.52)
	spawns = {
		"default": Vector2(92, 176),
		"from_dorm": Vector2(92, 176),
		"from_class": Vector2(1184, 176),
	}


func build() -> void:
	add_prop("res://assets/props/bench.png", Vector2(470, 162), Vector2(84, 16))
	add_prop("res://assets/props/bench.png", Vector2(890, 162), Vector2(84, 16))
	add_prop("res://assets/props/clock.png", Vector2(1110, 150), Vector2(30, 18))

	for x in range(190, 1200, 105):
		add_light(Vector2(x, 42), Color(1.0, 0.7, 0.4), 0.9, 1.1, true)
	for x in range(260, 1100, 210):
		add_light(Vector2(x, 90), Color(0.45, 0.55, 0.95), 0.5, 1.6)

	add_door(Rect2(70, 128, 44, 16), Game.DORM, "from_hall")
	add_door(Rect2(1160, 128, 48, 16), Game.CLASSROOM, "from_hall")

	add_interact(Vector2(168, 142), 20, "Notice board", _notice, 60)
	add_interact(Vector2(562, 142), 18, "Portrait", _portrait_scratched, 70)
	add_interact(Vector2(772, 142), 18, "Portrait", _portrait_eyes, 70)
	add_interact(Vector2(1110, 154), 22, "Clock", _clock, 100)

	if not Game.flags.get("boss_defeated", false):
		_spawn_boss()
	elif not Game.flags.get("got_student_id", false):
		_spawn_evidence()


func _spawn_boss() -> void:
	boss = AnimatedSprite2D.new()
	boss.sprite_frames = Game.boss_frames()
	boss.position = BOSS_POS
	boss.offset = Vector2(0, -Game.boss_frame_h("idle") / 2.0)
	boss.play("idle")
	world.add_child(boss)
	var sh := Sprite2D.new()
	sh.texture = LIGHT_TEX
	sh.modulate = Color(0.25, 0, 0.02, 0.8)
	sh.scale = Vector2(0.35, 0.09)
	sh.show_behind_parent = true
	boss.add_child(sh)
	_static_rect(Rect2(BOSS_POS.x - 14, BOSS_POS.y - 10, 28, 10))
	add_light(BOSS_POS + Vector2(0, -30), Color(0.9, 0.1, 0.15), 0.7, 1.3, true)
	add_interact(BOSS_POS, 44, "???", _boss_interact, 76)
	alert = Label.new()
	alert.theme = Game.theme
	alert.text = "!"
	alert.add_theme_font_size_override("font_size", 32)
	alert.add_theme_color_override("font_color", Color("e03040"))
	alert.add_theme_color_override("font_outline_color", Game.C_INK)
	alert.add_theme_constant_override("outline_size", 5)
	alert.position = BOSS_POS + Vector2(-6, -112)
	alert.z_index = 100
	alert.visible = false
	add_child(alert)


func _spawn_evidence() -> void:
	var card := Polygon2D.new()
	card.polygon = PackedVector2Array([Vector2(-6, -4), Vector2(6, -6), Vector2(7, 2), Vector2(-5, 4)])
	card.color = Color("cebe98")
	card.position = BOSS_POS
	world.add_child(card)
	add_light(BOSS_POS, Color(1.0, 0.85, 0.5), 0.8, 0.5, true)
	var it := add_interact(BOSS_POS, 26, "Something on the floor", func(): pass, 20)
	it.cb = func():
		Game.flags["got_student_id"] = true
		Game.evidence.append("Torn Student ID (1962)")
		interactables.erase(it)
		card.queue_free()
		Game.sfx("chime")
		await Game.say([
			"A student ID card, warm as if someone had just been holding it.",
			"Issued 1962. The name has been scratched out... but the photo is [i]you[/i].",
			"[color=#d2aa5a]Evidence added: Torn Student ID.[/color] The Journalism Club will want to see this. So will the Society.",
		])


func detection_radius() -> float:
	return maxf(34.0, 78.0 - float(Game.stats.stealth) * 7.0)


func _process(delta: float) -> void:
	super._process(delta)
	if boss == null or encountering or player == null:
		return
	grace = maxf(0.0, grace - delta)
	var d := player.position.distance_to(BOSS_POS)
	if d < 180.0:
		boss.flip_h = player.position.x < BOSS_POS.x
	if d < detection_radius() and grace <= 0.0 and not Game.busy:
		_encounter()


func on_enter() -> void:
	if Game.flags.get("boss_grace", false):
		Game.flags.erase("boss_grace")
		grace = 4.0
		await Game.say(["You got away... for now. She hasn't moved from the runner."])
	elif Game.flags.get("boss_defeated", false) and not Game.flags.get("boss_win_msg", false):
		Game.flags["boss_win_msg"] = true
		await Game.say([
			"The hallway lights steady. The stains on the runner are already fading.",
			"Where she stood, something small glints on the carpet.",
		])
	elif not Game.flags.get("hall_seen", false):
		Game.flags["hall_seen"] = true
		await Game.say([
			"The sconces flicker as you step out. Halfway down the corridor, a girl stands on the runner, perfectly still.",
			"Her uniform is decades out of date. She hasn't noticed you yet.",
			"[color=#d2aa5a]Tip:[/color] get too close and she'll attack. Higher [color=#d2aa5a]Stealth[/color] lets you slip past along the wall. Press E beside her to fight.",
		])


func _boss_interact() -> void:
	_encounter()


func _encounter() -> void:
	if encountering:
		return
	encountering = true
	Game.busy = true
	alert.visible = true
	Game.sfx("scream", -2.0)
	boss.flip_h = player.position.x < BOSS_POS.x
	player.face("right" if player.position.x < BOSS_POS.x else "left")
	var tw := create_tween()
	tw.tween_property(camera, "offset", Vector2(4, 0), 0.04)
	tw.tween_property(camera, "offset", Vector2(-4, 0), 0.04)
	tw.set_loops(5)
	await get_tree().create_timer(0.5).timeout
	camera.offset = Vector2.ZERO
	alert.visible = false
	await Game.say(["...y o u ' r e . . . n o t . . . o n . . . t h e . . . r e g i s t e r . . ."], "???")
	Game.start_battle(player.position)


func _notice() -> void:
	await Game.say([
		"MISSING: a second-year student. Last seen walking toward Lecture Hall IV after a 'society social'.",
		"Underneath, an older poster pokes out. Same wording. Dated 1962.",
	])


func _portrait_scratched() -> void:
	await Game.say(["A class portrait. The face has been gouged out with something sharp.", "The plaque reads: \"Head Girl, 1962.\" The surname has been sanded off."])


func _portrait_eyes() -> void:
	await Game.say(["A founder of the college. Stern, proud, painted in oils.", "When you step away, its red eyes stay on you."])


func _clock() -> void:
	await Game.say(["A grandfather clock. It reads 3:33.", "It has read 3:33 since you arrived on campus."])
