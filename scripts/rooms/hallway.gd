extends "res://scripts/room.gd"
## Hallway: connects dorm and classroom. The first boss waits on the runner.

const BOSS_POS := Vector2(800, 262)
const SOCIETY_POS := Vector2(640, 238)
const SOCIETY_NAME := "Imogen Vale"

var boss: AnimatedSprite2D
var boss_body: StaticBody2D
var encountering := false
var grace := 0.0
var alert: Label
var society: CharacterBody2D   # npc.gd
var teddy: CharacterBody2D     # npc.gd, Cricket Team
var teddy_it: Dictionary
const TEDDY_PATROL := [Vector2(240, 204), Vector2(400, 204)]
var society_called := false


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
	_spawn_teddy()

	add_interact(Vector2(168, 142), 20, "Notice board", _notice, 60)
	add_interact(Vector2(562, 142), 18, "Portrait", _portrait_scratched, 70)
	add_interact(Vector2(772, 142), 18, "Portrait", _portrait_eyes, 70)
	add_interact(Vector2(1110, 154), 22, "Clock", _clock, 100)

	if not Game.flags.get("boss_defeated", false):
		_spawn_boss()
	else:
		if not Game.flags.get("got_student_id", false):
			_spawn_evidence()
		_spawn_society_member()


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


## The dropped ID card. The card and its glow share one parent node, so
## collecting it removes both at once; the "got_student_id" flag keeps it
## gone after scene changes.
func _spawn_evidence() -> void:
	var pickup := Node2D.new()
	pickup.position = BOSS_POS
	world.add_child(pickup)
	var card := Polygon2D.new()
	card.polygon = PackedVector2Array([Vector2(-6, -4), Vector2(6, -6), Vector2(7, 2), Vector2(-5, 4)])
	card.color = Color("cebe98")
	pickup.add_child(card)
	var glow := PointLight2D.new()
	glow.texture = LIGHT_TEX
	glow.color = Color(1.0, 0.85, 0.5)
	glow.energy = 0.8
	glow.texture_scale = 0.5
	pickup.add_child(glow)
	var it := add_interact(BOSS_POS, 26, "Something on the floor", func(): pass, 20)
	it.cb = func():
		if Game.flags.get("got_student_id", false):
			return
		Game.flags["got_student_id"] = true
		Game.stats.add_item("student_id")
		interactables.erase(it)
		pickup.queue_free()
		Game.sfx("chime")
		await Game.say([
			"A student ID card, warm as if someone had just been holding it.",
			"Issued 1962. The name has been scratched out... but the photo is [i]you[/i].",
			"[color=#d2aa5a]Torn Student ID[/color] added to your satchel. The Journalism Club will want to see this. So will the Society.",
		])


func _spawn_society_member() -> void:
	society = preload("res://scripts/npc.gd").new().setup("society", SOCIETY_POS)
	add_light(SOCIETY_POS + Vector2(0, -36), Color(0.95, 0.75, 0.5), 0.6, 1.0)
	var label := SOCIETY_NAME if Game.flags.has("society_q1") else "Society Member"
	add_npc(society, label, _talk_society)
	society_called = Game.flags.has("society_q1")


func _process(delta: float) -> void:
	super._process(delta)
	if society != null and player != null:
		if player.position.distance_to(SOCIETY_POS) < 160.0 and not society.talking:
			society.face_toward(player.position)
		# she calls the player over the first time they come near
		if not society_called and not Game.busy and player.position.distance_to(SOCIETY_POS) < 96.0:
			society_called = true
			_society_calls()
	if boss == null or encountering or player == null:
		return
	grace = maxf(0.0, grace - delta)
	var d := player.position.distance_to(BOSS_POS)
	if d < 180.0:
		boss.flip_h = player.position.x < BOSS_POS.x
	if d < Game.stats.detection_radius() and grace <= 0.0 and not Game.busy:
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
			"And in the middle of the hallway, someone in a burgundy blazer is waiting. For you.",
		])
	elif not Game.flags.get("hall_seen", false):
		Game.flags["hall_seen"] = true
		await Game.say([
			"The sconces flicker as you step out. Halfway down the corridor, a girl stands on the runner, perfectly still.",
			"Her uniform is decades out of date. She hasn't noticed you yet.",
			"[color=#d2aa5a]Tip:[/color] get too close and she'll attack. Higher [color=#9ad08a]Speed[/color] lets you slip past along the wall. Press E beside her to fight.",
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


# ---------------------------------------------------------------- the Society
func _society_calls() -> void:
	Game.busy = true
	society.talking = true
	society.face_toward(player.position)
	player.face("right" if player.position.x < SOCIETY_POS.x else "left")
	await Game.say(["\"You. The new one. Don't walk past me.\""], "Society Member")
	await _talk_society()
	society.talking = false
	if not Game.transitioning:
		Game.busy = false


## The conversation remembers every answer in Game.flags, so rewards and
## penalties are only ever applied once.
func _talk_society() -> void:
	var st = Game.stats
	var choice: String = Game.flags.get("society_choice", "")
	match choice:
		"gave_id":
			await Game.say(["\"The card is safe with us. Forget you ever saw it. And stay away from the press.\""], SOCIETY_NAME)
			return
		"kept_id":
			await Game.say(["\"Keep your little souvenir. Just remember: the college keeps records too.\"", "Her eyes stay on your satchel until you look away."], SOCIETY_NAME)
			return
		"persuaded":
			await Game.say(["\"You're cleverer than the last pledge. Keep the card. But you'll tell me first when it changes.\""], SOCIETY_NAME)
			return

	if not Game.flags.has("society_q1"):
		await Game.say([
			"A girl in an immaculate burgundy blazer. A gold pin on her lapel: an open eye inside a book.",
			"\"Imogen Vale. Head of the Society this year. You walked away from her. Most pledges don't.\"",
		], "Society Member")
		var opts := [
			"Tell her everything: the uniform, the claws, the words",
			"\"Nothing happened. Somebody in a costume.\"",
			{"text": "[Charisma 2] \"Why does the Society care about a ghost?\"", "disabled": st.level("charisma") < 2},
			{"text": "[Intelligence 3] Quote the Latin that hurt her", "disabled": st.level("intelligence") < 3},
		]
		var c: int = await Game.ask("\"Tell me exactly what you saw out here. Leave nothing out.\"", opts, SOCIETY_NAME)
		match c:
			0:
				Game.flags["society_q1"] = "told"
				st.change_standing("society", 1)
				await Game.say(["You describe all of it. She listens without blinking.", "\"Good. Honesty is the first rule of the Society.\" She seems pleased with you."], SOCIETY_NAME)
				st.grant_xp("charisma", 1, "society_q1")
			1:
				Game.flags["society_q1"] = "lied"
				st.change_standing("society", -1)
				st.change_standing("suspicion", 1)
				await Game.say(["\"A costume.\" She smiles like you've told a joke at a funeral.", "\"Lying to me takes nerve. It also gets noticed.\""], SOCIETY_NAME)
				st.grant_xp("charisma", 1, "society_q1")
			2:
				Game.flags["society_q1"] = "deflected"
				await Game.say([
					"She pauses, surprised you'd push back.",
					"\"Because she was one of us. Head Girl, 1962. The college never lets its best students leave.\"",
					"You learned something she didn't mean to share.",
				], SOCIETY_NAME)
				st.grant_xp("charisma", 2, "society_q1")
			3:
				Game.flags["society_q1"] = "latin"
				st.change_standing("society", 1)
				await Game.say([
					"\"Memento, non repetere.\" Her composure cracks for a heartbeat.",
					"\"That's our motto. Where did a first-year learn it?\" She studies you with new respect.",
				], SOCIETY_NAME)
				st.grant_xp("charisma", 1, "society_q1")
				st.grant_xp("intelligence", 1, "society_latin")
		_rename_society_prompt()

	if not st.has_item("student_id"):
		Game.flags["society_choice"] = "waiting_for_id"
		await Game.say(["\"Something fell where she disappeared. A card. Bring it to me before anyone else sees it.\""], SOCIETY_NAME)
		return

	var opts2 := [
		"Hand over the ID card",
		"Refuse and keep it",
		{"text": "[Charisma 3] Show it, but talk your way into keeping it", "disabled": st.level("charisma") < 3},
	]
	var c2: int = await Game.ask("\"And the card you picked up. Hand it to me.\"", opts2, SOCIETY_NAME)
	match c2:
		0:
			st.remove_item("student_id")
			Game.flags["society_choice"] = "gave_id"
			st.change_standing("society", 2)
			Game.notice("Torn Student ID handed over")
			await Game.say([
				"You hand it over. She slips it inside her blazer without looking at the photo.",
				"\"You'll go far here.\" The Society trusts you more. Somewhere, the Journalism Club will hear about this.",
			], SOCIETY_NAME)
			st.grant_xp("charisma", 2, "society_id")
		1:
			Game.flags["society_choice"] = "kept_id"
			st.change_standing("society", -2)
			st.change_standing("suspicion", 1)
			await Game.say([
				"You close your hand around the card. \"No. It has my face on it.\"",
				"\"Then it's your problem.\" Her voice is very quiet. The Society trusts you less, and it is watching you now.",
			], SOCIETY_NAME)
			st.grant_xp("charisma", 1, "society_id")
		2:
			Game.flags["society_choice"] = "persuaded"
			await Game.say([
				"You hold the card up, just out of reach. \"It's safer with me. Nobody suspects the new girl.\"",
				"She laughs, genuinely. \"Fine. Keep it, pledge. For now.\" Her trust in you hasn't changed.",
			], SOCIETY_NAME)
			st.grant_xp("charisma", 3, "society_id")


func _rename_society_prompt() -> void:
	for it in interactables:
		if it.label == "Society Member":
			it.label = SOCIETY_NAME


# ---------------------------------------------------------------- Teddy (Cricket Team)
const TEDDY_NAME := "Teddy Harcourt"
const TEDDY_RUMOURS := [
	["\"Everyone knows Imogen Vale runs the Society. Nobody says it.\"", "\"If you say it, you stop getting invited to things. Then you stop getting invited to lectures. Then people stop remembering you were here.\" He laughs. You don't think it was a joke."],
	["\"The missing second-year? She was seeing someone on the team before she... transferred.\"", "\"He doesn't talk about it. He doesn't talk much at all now, actually. Bowls beautifully, though.\""],
	["\"Funny thing about the archive stairs. The Society lot go up after formals and come down quieter.\"", "\"Like they left something up there. Their voices, maybe. Or the bit of them that argues.\""],
]


func _spawn_teddy() -> void:
	teddy = preload("res://scripts/npc.gd").new().setup("cricket", TEDDY_PATROL[0], TEDDY_PATROL, "down")
	teddy.speed = 34.0
	teddy.pause_time = 2.6
	var label := TEDDY_NAME if Game.flags.has("teddy_met") else "Cricket Team Member"
	teddy_it = add_npc(teddy, label, _talk_teddy)


## Teddy hears things through the team and the social calendar rather than
## by investigating. What he says follows the night's objective, and every
## reward he gives is claimed once (Game.stats.claim), so it can't be farmed.
func _talk_teddy() -> void:
	var st = Game.stats
	var f := Game.flags
	if not f.has("teddy_met"):
		f["teddy_met"] = true
		teddy_it.label = TEDDY_NAME
		await Game.say([
			"A blond boy in a green cricket blazer is practising a cover drive with no bat. He stops and grins like you're already friends.",
			"\"Teddy Harcourt. First XI, opening bat, social secretary and, according to the porter, 'a menace on the stairs'.\"",
			"\"You're the new one Imogen's been talking about. Don't look like that, it's a compliment. Mostly.\"",
		], "Cricket Team Member")
		var c: int = await Game.ask("\"So. What brings you to the east wing at this hour?\"", [
			"\"What are YOU doing out here?\"",
			{"text": "[Charisma 2] Flatter him into gossiping", "disabled": st.level("charisma") < 2},
		], TEDDY_NAME)
		if c == 1:
			await Game.say([
				"He can't resist an audience. \"Fine. Our wicketkeeper swears someone in old cricket whites bowls on the pitch at 3:33.\"",
				"\"Same over, every night. Six balls, never a wicket. Then he walks into the pavilion and the pavilion's been locked since 1962.\"",
			], TEDDY_NAME)
			st.grant_xp("charisma", 1, "teddy_charm")
		elif Game.objective_step() == 0:
			await Game.say([
				"\"Gym's locked at night and my kit's in the changing rooms past the far door. So I'm waiting for someone braver to walk down first.\"",
				"He nods down the corridor without looking. \"Team rule: nobody looks at her. Works for us. Mostly.\"",
			], TEDDY_NAME)
		else:
			await Game.say(["\"Waiting for the lads. Corridor feels better tonight, doesn't it? Lighter. Like someone opened a window.\""], TEDDY_NAME)
		st.grant_xp("charisma", 1, "teddy_intro")
		return

	match Game.objective_step():
		0:
			var i := int(f.get("teddy_rumour", 0))
			f["teddy_rumour"] = i + 1
			await Game.say(TEDDY_RUMOURS[i % TEDDY_RUMOURS.size()], TEDDY_NAME)
		1, 2:
			await Game.say([
				"\"You walked straight through her. The lads won't believe this.\" He thinks. \"Actually, they will. That's the worrying part.\"",
				"\"Heads up: Imogen's been asking who went down the hall tonight. She's very good at waiting.\"",
			], TEDDY_NAME)
		_:
			match f.get("society_choice", ""):
				"gave_id":
					await Game.say(["\"Imogen's in a good mood. You did something for her, didn't you? Welcome aboard.\"", "\"Founders' Dinner is black tie. Nobody ever tells you what the main course is.\""], TEDDY_NAME)
				"kept_id":
					await Game.say(["He drops his voice. \"Imogen asked me to keep an eye on you. I'm telling you because I like you.\"", "\"Don't make me regret liking you. People who do that tend to transfer.\""], TEDDY_NAME)
				_:
					await Game.say(["\"You talked Imogen Vale round? Teach me. I'll trade you a cricket lesson. You'll hate it.\""], TEDDY_NAME)
