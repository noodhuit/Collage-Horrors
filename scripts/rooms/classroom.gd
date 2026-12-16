extends "res://scripts/room.gd"
## Lecture Hall IV: desks and a chalkboard. Walking in attends the day's
## lecture, which raises Intelligence (and sometimes a second attribute).
## Each day has one lecture; sleeping in the dorm starts a new day.

## Lectures rotate by day. The first time you attend a topic you get its full
## experience; repeats count as revision and give less.
const LECTURES := [
	{"title": "Latin and Memory", "board": "LATIN AND MEMORY\nMemento, non repetere.",
		"xp": {"intelligence": 3}, "review": {"intelligence": 1}},
	{"title": "Rhetoric", "board": "RHETORIC\nPersuasion is a blade.",
		"xp": {"intelligence": 2, "charisma": 1}, "review": {"intelligence": 1}},
	{"title": "Logic and Reflex", "board": "LOGIC AND REFLEX\nThink fast. Move faster.",
		"xp": {"intelligence": 2, "speed": 1}, "review": {"intelligence": 1}},
]

var board_label: Label


func _init() -> void:
	room_name = "Lecture Hall IV"
	bg_path = "res://assets/rooms/classroom.png"
	wall_h = 130.0
	darkness = Color(0.44, 0.4, 0.48)
	spawns = {
		"default": Vector2(62, 176),
		"from_hall": Vector2(62, 176),
	}


func build() -> void:
	add_prop("res://assets/props/chalkboard.png", Vector2(320, 112))
	board_label = Label.new()
	board_label.theme = Game.theme
	board_label.add_theme_color_override("font_color", Color("dfe6da"))
	board_label.add_theme_constant_override("line_spacing", -3)
	board_label.position = Vector2(220, 28)
	board_label.size = Vector2(200, 64)
	board_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_label.z_index = 1
	add_child(board_label)
	_update_board()

	for row in 3:
		for col in 3:
			add_prop("res://assets/props/student_desk.png", Vector2(220 + col * 100, 214 + row * 56), Vector2(52, 30))
	add_prop("res://assets/props/lectern.png", Vector2(500, 172), Vector2(30, 14))

	add_light(Vector2(320, 70), Color(0.95, 0.95, 0.85), 0.9, 2.2)          # board lamp
	add_light(Vector2(580, 100), Color(0.45, 0.55, 0.95), 0.7, 1.8)         # moonlight
	add_light(Vector2(220, 230), Color(1.0, 0.75, 0.45), 0.5, 1.6, true)
	add_light(Vector2(420, 230), Color(1.0, 0.75, 0.45), 0.5, 1.6, true)

	add_door(Rect2(40, 128, 44, 16), Game.HALLWAY, "from_class")
	_spawn_wren()

	add_interact(Vector2(320, 140), 44, "Chalkboard", _chalkboard, 120)
	add_interact(Vector2(220, 190), 22, "Desk", _desk_carving, 60)
	add_interact(Vector2(420, 302), 22, "Desk", _desk_note, 60)
	add_interact(Vector2(500, 176), 26, "Attendance register", _register, 64)


func _lecture_index() -> int:
	return (Game.day - 1) % LECTURES.size()


func _update_board() -> void:
	board_label.text = "DAY %d\n%s" % [Game.day, LECTURES[_lecture_index()].board]


func on_enter() -> void:
	# The moment the player is in the classroom, today's lecture counts.
	var idx := _lecture_index()
	var lecture: Dictionary = LECTURES[idx]
	var attended_today: bool = not Game.stats.claim("lecture_day_%d" % Game.day)
	if attended_today:
		await Game.say(["You've already sat today's lecture on %s. Sleep in your dorm to start a new day." % lecture.title])
		return
	var first_time: bool = Game.stats.claim("lecture_topic_%d" % idx)
	var rewards: Dictionary = lecture.xp if first_time else lecture.review
	Game.sfx("chime")
	for attr in rewards:
		Game.stats.grant_xp(attr, int(rewards[attr]))
	if not Game.flags.get("class_seen", false):
		Game.flags["class_seen"] = true
		await get_tree().create_timer(0.6).timeout
		await Game.say([
			"Lecture Hall IV. Empty, but the chalk dust is still settling, as if the lecture ended a second before you walked in.",
			"Today's lecture: [color=#d2aa5a]%s[/color]. Just sitting here sharpens your mind." % lecture.title,
			"Each day brings one lecture. New topics teach the most, and Intelligence powers [color=#d2aa5a]Recite Latin[/color] in battle.",
		])
	elif first_time:
		await Game.say(["Today's lecture: [color=#d2aa5a]%s[/color]. You take careful notes." % lecture.title])
	else:
		await Game.say(["Today's lecture: [color=#d2aa5a]%s[/color] again. You revise what you already know." % lecture.title])


func _chalkboard() -> void:
	await Game.say([
		"\"Memento, non repetere.\" Remember, do not repeat.",
		"Below it, in smaller handwriting that keeps changing as you read: [i]the college remembers what you forget[/i].",
	])


func _desk_carving() -> void:
	await Game.say(["Initials carved deep into the wood: \"R.H. '62. Don't answer when she calls the register.\""])


func _desk_note() -> void:
	await Game.say(["A folded note in the desk: \"Society meeting moved. Same room. Same year.\"", "The paper crumbles to dust in your hands."])


func _register() -> void:
	await Game.say([
		"The attendance register is open to tonight's date.",
		"Your name is already signed in. In your handwriting. Forty times, down the whole page.",
	])
	if Game.stats.level("intelligence") >= 3:
		await Game.say([
			"[color=#8fb0d8](Intelligence)[/color] The dates beside each signature aren't this year. They run back, one per year, to 1962.",
			"Whoever you were in 1962, you never signed out.",
		])
		Game.stats.grant_xp("intelligence", 1, "register_puzzle")
	else:
		await Game.say(["[color=#8a7a6a]Something about the dates bothers you, but you can't work out what. (Needs more Intelligence.)[/color]"])


# ---------------------------------------------------------------- Wren (Journalism Club)
const WREN_NAME := "Wren Ashby"
const WREN_PATROL := [Vector2(160, 170), Vector2(420, 170)]
const WREN_RUMOURS := [
	["\"Rumour one: a second-year went to a 'Society social' in this very room and never came back.\"", "\"Officially she 'transferred'. Her room still has her kettle in it. Nobody leaves their kettle. Kettles are the first thing you pack.\""],
	["\"Rumour two: something stands on the east wing runner every night since she vanished. I have eleven photos of it.\"", "\"In all eleven the uniform is from the wrong decade. And it's out of focus in all eleven. Even the ones where the wall behind it is sharp.\""],
	["\"Restricted areas: the archive stairs behind the lectern are locked at nine. Society members have keys. The cleaners don't.\"", "\"I checked. With the cleaners. They were very nice about it and asked me to stop following them.\""],
]

var wren: CharacterBody2D   # npc.gd
var wren_it: Dictionary


func _spawn_wren() -> void:
	wren = preload("res://scripts/npc.gd").new().setup("journalist", WREN_PATROL[0], WREN_PATROL, "up")
	wren.speed = 30.0
	wren.pause_time = 3.0   # stops to copy the chalkboard
	var label := WREN_NAME if Game.flags.has("wren_met") else "Journalism Club Member"
	wren_it = add_npc(wren, label, _talk_wren)


## Wren learns things by investigating, so her clues come as evidence and
## notes. Her lines follow the night's objective and remember what you've
## shown her; rewards are claimed once (Game.stats.claim).
func _talk_wren() -> void:
	var st = Game.stats
	var f := Game.flags
	if not f.has("wren_met"):
		f["wren_met"] = true
		wren_it.label = WREN_NAME
		await Game.say([
			"A girl with a gold headband and enormous glasses is copying the chalkboard into three notebooks at once.",
			"\"Oh! Sorry. I wasn't staring. I was observing. It's a different thing, journalistically.\"",
			"\"Wren Ashby. Journalism Club. We run the Lantern. Circulation: eleven. Twelve, if my nan's subscription has gone through.\"",
		], "Journalism Club Member")
		match f.get("laptop_replied", ""):
			"journalism":
				await Game.say(["\"You answered our email! Nobody answers our emails. I printed it out. That's normal, right? Don't answer that.\""], WREN_NAME)
			"society":
				await Game.say(["\"You're the one who sits with Imogen Vale's lot. Which is exactly why I wanted to talk to you.\""], WREN_NAME)
			_:
				await Game.say(["\"We emailed you. Twice. Well, once to you, and once to the wrong person, who has since transferred.\" She writes something down."], WREN_NAME)
		var c: int = await Game.ask("\"Would you be a source for the Lantern? Anonymous, obviously. I've already picked your code name. It's 'Magpie'.\"", [
			"\"I'll help the Journalism Club.\"",
			"\"I'm only here for the lectures.\"",
		], WREN_NAME)
		if c == 0:
			f["wren_source"] = true
			if st.claim("wren_source"):
				st.change_standing("journalism", 1)
			await Game.say(["\"Magpie it is.\" She underlines it twice. \"Sources get my notes. My notes are very thorough. Too thorough, my teachers say.\""], WREN_NAME)
		else:
			await Game.say(["\"Fair. Most sources say that at first.\" She doesn't stop writing."], WREN_NAME)
		st.grant_xp("charisma", 1, "wren_intro")
		return

	match Game.objective_step():
		0:
			var i := int(f.get("wren_rumour", 0))
			f["wren_rumour"] = i + 1
			await Game.say(WREN_RUMOURS[i % WREN_RUMOURS.size()], WREN_NAME)
			if st.level("intelligence") >= 3 and st.claim("wren_notes"):
				await Game.say(["[color=#8fb0d8](Intelligence)[/color] You read her notes upside down. She's matching dates in the attendance register against old missing-student posters. Every match is 1962 or later."])
				st.grant_xp("intelligence", 1)
		1:
			await Game.say([
				"\"You went down the east wing? And came BACK?\" She drops a pen and doesn't pick it up.",
				"\"Things like that always leave something behind. A button, a hair clip, a reason. Go and look where it stood.\"",
			], WREN_NAME)
		2:
			if f.has("wren_saw_id"):
				await Game.say(["\"Imogen's waiting in the hallway, isn't she? She always stands in the middle, so you can't walk round her.\""], WREN_NAME)
				return
			var c2: int = await Game.ask("Wren is staring at your satchel. \"You found something. You've got the face people have when they've found something.\"", [
				"Show her the Torn Student ID",
				"Keep it to yourself",
			], WREN_NAME)
			if c2 == 0:
				f["wren_saw_id"] = true
				if st.claim("wren_saw_id"):
					st.change_standing("journalism", 1)
				await Game.say([
					"She goes very still. \"That's your face. Issued 1962.\" She photographs it four times. Her hands shake on three of them.",
					"\"Don't let Imogen Vale take this. Whatever she says it is, it's evidence.\"",
				], WREN_NAME)
			else:
				await Game.say(["\"Fine. Secrets are allowed. Just... write things down before you forget them. People here forget a lot.\""], WREN_NAME)
		_:
			match f.get("society_choice", ""):
				"gave_id":
					await Game.say(["\"You gave it to her.\" She closes her notebook. \"I'm not angry. I'm writing it down, which is worse.\""], WREN_NAME)
				"kept_id":
					await Game.say(["\"You kept it! Hide it somewhere they won't look. Not your dorm, they always check the dorm.\"", "She thinks. \"Actually, I don't have a better suggestion. Go to your dorm.\""], WREN_NAME)
				_:
					await Game.say(["\"You talked Imogen Vale out of something? I need to interview you. Later. When we're both less likely to be followed.\""], WREN_NAME)
