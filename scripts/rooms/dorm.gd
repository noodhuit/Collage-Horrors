extends "res://scripts/room.gd"
## Dorm room: bed, bookshelf, desk with laptop. Exit to the hallway.

var book_index := 0

const BOOKS := [
	["\"A History of the College, Vol. II.\"", "Chapters 9 through 14 have been cut out with a razor. Neatly.", "Someone pencilled in the margin: [i]it keeps the good ones[/i]."],
	["A yearbook from 1962.", "Every page has the same girl somewhere in the background. Long dark hair. Uniform shirt.", "Her face is scratched out in every photo."],
	["\"Latin for Beginners.\" Well thumbed.", "A phrase is underlined three times: [color=#d2aa5a]Memento, non repetere[/color].", "\"Remember. Do not repeat.\" Old words for old things, apparently."],
	["Your own notebook from orientation week.", "Your handwriting lists the popular kids' names... and one more name you don't remember writing.", "The ink is still wet."],
]


func _init() -> void:
	room_name = "Dorm Room 13"
	bg_path = "res://assets/rooms/dorm.png"
	wall_h = 120.0
	darkness = Color(0.42, 0.38, 0.48)
	spawns = {
		"default": Vector2(320, 250),
		"start": Vector2(320, 250),
		"bed": Vector2(140, 222),
		"from_hall": Vector2(582, 164),
	}


func build() -> void:
	add_prop("res://assets/props/bed.png", Vector2(70, 204), Vector2(80, 92))
	add_prop("res://assets/props/nightstand.png", Vector2(130, 168), Vector2(28, 22))
	add_prop("res://assets/props/bookshelf.png", Vector2(206, 152), Vector2(72, 32))
	add_prop("res://assets/props/desk.png", Vector2(462, 168), Vector2(108, 44))
	add_prop("res://assets/props/chair.png", Vector2(476, 188), Vector2(22, 10))

	add_light(Vector2(130, 128), Color(1.0, 0.72, 0.4), 1.1, 1.2, true)    # candle
	add_light(Vector2(494, 112), Color(0.95, 0.85, 0.55), 1.1, 1.6)        # banker's lamp
	add_light(Vector2(455, 110), Color(0.5, 0.75, 1.0), 0.6, 0.7)          # laptop glow
	add_light(Vector2(325, 120), Color(0.45, 0.55, 0.9), 0.9, 2.6)         # moonlight
	add_light(Vector2(582, 140), Color(0.9, 0.7, 0.5), 0.4, 1.0)

	add_door(Rect2(560, 116, 44, 16), Game.HALLWAY, "from_dorm")

	add_interact(Vector2(70, 200), 50, "Bed", _bed, 110)
	add_interact(Vector2(206, 158), 40, "Bookshelf", _bookshelf, 116)
	add_interact(Vector2(455, 172), 44, "Laptop", _laptop, 80)
	add_interact(Vector2(130, 172), 22, "Candle", _candle, 48)
	add_interact(Vector2(325, 126), 30, "Window", _window, 40)
	add_interact(Vector2(483, 124), 16, "Portrait", _portrait, 40)


func on_enter() -> void:
	if not Game.flags.get("intro", false):
		Game.flags["intro"] = true
		await Game.say([
			"First week of college. You befriended the popular kids, and now everyone whispers when you walk past.",
			"Tonight the halls are quiet. Too quiet. There's an unread message waiting on your laptop.",
			"[color=#d2aa5a]WASD / Arrow keys[/color] to walk.   [color=#d2aa5a]E[/color] to interact.   [color=#d2aa5a]F11[/color] fullscreen.",
		])
	elif Game.flags.get("woke_after_loss", false):
		Game.flags.erase("woke_after_loss")
		player.face("down")
		await Game.say([
			"You jolt awake in your own bed, soaked in cold sweat.",
			"Your HP is restored... but there are long, dark hairs on your pillow that aren't yours.",
		])


func _bed() -> void:
	var c: int = await Game.ask("Your bed. The sheets smell of old lavender. Rest for a while?", ["Rest (restore HP)", "Not now"])
	if c == 0:
		await Game.fade(1.0, 0.5)
		Game.hp = Game.max_hp
		Game.stats_changed.emit()
		Game.sfx("heal")
		await get_tree().create_timer(0.4).timeout
		await Game.fade(0.0, 0.5)
		await Game.say(["You doze for an hour. Something scratched at the door twice. HP fully restored."])


func _bookshelf() -> void:
	var book: Array = BOOKS[book_index % BOOKS.size()]
	book_index += 1
	await Game.say(book)


func _laptop() -> void:
	if Game.flags.get("laptop_replied", false):
		await Game.say(["Your inbox. No new messages.", "The webcam light blinks on for a second, then off."])
		return
	await Game.say([
		"[color=#d2aa5a]FROM: The Journalism Club[/color]\n\"We know you're friends with them now. A student went missing after one of their 'meetings'.\"",
		"\"Help us and we'll protect you. Check the hallway. Something has been standing there every night since she vanished.\"",
		"[color=#c05060]FROM: (no sender)[/color]\n\"Pledges don't talk to the press. Be in Lecture Hall IV tonight. Wear the uniform. -- The Society\"",
	])
	var c: int = await Game.ask("Reply to someone?", ["Reply to the Journalism Club", "Reply to the Society", "Close the laptop"])
	match c:
		0:
			Game.journalism_trust += 1
			Game.flags["laptop_replied"] = true
			await Game.say(["You type: \"I'm in. What do you need?\"", "Read receipt: instantly. Journalism Club trust went up."])
		1:
			Game.society_trust += 1
			Game.flags["laptop_replied"] = true
			await Game.say(["You type: \"I'll be there.\"", "A reply arrives before you hit send: \"We know.\" Society trust went up."])
		_:
			await Game.say(["You close the laptop. Your reflection in the black screen takes a moment too long to close its eyes."])


func _candle() -> void:
	await Game.say(["A beeswax candle you don't remember lighting.", "It has been burning all week and hasn't shrunk at all."])


func _window() -> void:
	await Game.say(["The quad is empty under the moon.", "Every window in the opposite wing is dark... except one, where someone in an old uniform is watching your room."])


func _portrait() -> void:
	await Game.say(["A portrait of a former dorm prefect, class of 1931.", "The brass plate says the room was named after him. The room number has been changed three times."])
