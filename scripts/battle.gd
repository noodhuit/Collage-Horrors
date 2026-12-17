extends Node2D
## Turn-based boss battle in the style of classic monster-battler menus:
## FIGHT / BAG / STUDY / RUN, with four attack buttons under FIGHT.

## Each move draws on one attribute from Game.stats.
const MOVES := [
	{"name": "Textbook Bash", "stat": "strength", "power": 7, "pp": 15, "acc": 0.95, "kind": "damage",
		"desc": "Swing a heavy old textbook."},
	{"name": "Recite Latin", "stat": "intelligence", "power": 5, "pp": 6, "acc": 1.0, "kind": "latin",
		"desc": "Old words wound old things."},
	{"name": "Sharp Retort", "stat": "charisma", "power": 4, "pp": 10, "acc": 0.95, "kind": "debuff",
		"desc": "A cutting remark. Lowers her attack."},
	{"name": "Slip Away", "stat": "speed", "power": 0, "pp": 8, "acc": 1.0, "kind": "evade",
		"desc": "Dart into shadow. Raises evasion."},
]

const ENEMY_MOVES := [
	{"name": "Claw Swipe", "anim": "attack1", "power": 5, "acc": 0.95, "fx": "fx_claw", "weight": 40},
	{"name": "Lunge", "anim": "attack2", "power": 7, "acc": 0.85, "fx": "fx_slash", "weight": 30},
	{"name": "Tentacle Rift", "anim": "attack3", "power": 10, "acc": 0.72, "fx": "fx_rift", "weight": 20},
	{"name": "Whisper Your Name", "anim": "hit", "power": 2, "acc": 1.0, "fx": "fx_eye", "weight": 10},
]

const HealthBar := preload("res://scripts/ui/health_bar.gd")
const ENEMY_NAME := "The Possessed Student"
const ENEMY_POS := Vector2(470, 194)
const PLAYER_POS := Vector2(150, 300)

var enemy_max := 58
var enemy_hp := 58
var enemy_atk_stage := 0
var player_evade := 0
var studied := false
var half_warned := false
var warned_slower := false
var acting := false
# tracked for the end-of-battle progression rewards
var dodges := 0
var used_latin := false
var used_retort := false
var pp: Array[int] = []

var enemy: AnimatedSprite2D
var player_sprite: Sprite2D
var ui: Control
var enemy_health  # health_bar.gd
var player_health  # health_bar.gd
var msg_label: RichTextLabel
var msg_arrow: Label
var cmd_panel: PanelContainer
var move_panel: PanelContainer
var info_panel: PanelContainer
var info_label: Label
var cmd_buttons: Array[Button] = []
var move_buttons: Array[Button] = []
var typing := false
var waiting := false
var desc_panel: PanelContainer
var desc_label: Label
signal advanced


func _ready() -> void:
	Game.show_hud(false)
	Game.play_music("battle")
	for m in MOVES:
		pp.append(int(m.pp))
	_build_scene()
	_build_ui()
	_intro()


# ---------------------------------------------------------------- building
func _build_scene() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/rooms/battle_bg.png")
	bg.centered = false
	add_child(bg)

	enemy = AnimatedSprite2D.new()
	enemy.sprite_frames = Game.boss_frames()
	enemy.scale = Vector2(2, 2)
	enemy.flip_h = true
	enemy.position = ENEMY_POS
	add_child(enemy)
	_enemy_play("idle")

	player_sprite = Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/sprites/player_up.png")
	at.region = Rect2(64, 0, 64, 64)
	player_sprite.texture = at
	player_sprite.scale = Vector2(2.5, 2.5)
	player_sprite.offset = Vector2(0, -32)
	player_sprite.position = PLAYER_POS
	add_child(player_sprite)

	var red := PointLight2D.new()
	red.texture = load("res://assets/props/light.png")
	red.color = Color(0.9, 0.1, 0.15)
	red.energy = 0.6
	red.texture_scale = 2.5
	red.position = ENEMY_POS + Vector2(0, -50)
	add_child(red)


func _panel(pos: Vector2, size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = pos
	p.size = size
	p.custom_minimum_size = size
	ui.add_child(p)
	return p


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	ui = Control.new()
	ui.theme = Game.theme
	ui.size = Vector2(640, 360)
	layer.add_child(ui)

	# enemy info (top-left)
	var ep := _panel(Vector2(24, 22), Vector2(270, 0))
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 1)
	ep.add_child(ev)
	var en := Label.new()
	en.text = ENEMY_NAME
	en.add_theme_color_override("font_color", Color("e2c890"))
	ev.add_child(en)
	var es := Label.new()
	es.text = "Remnant, class of 1962"
	es.add_theme_color_override("font_color", Color("a08a6a"))
	ev.add_child(es)
	enemy_health = HealthBar.new("Health", 0.0)
	enemy_health.show_numbers = false
	ev.add_child(enemy_health)
	enemy_health.set_values(enemy_hp, enemy_max)

	# player info (right, above the menu)
	var pp_panel := _panel(Vector2(370, 186), Vector2(250, 0))
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 1)
	pp_panel.add_child(pv)
	var pn := Label.new()
	pn.text = "You"
	pn.add_theme_color_override("font_color", Color("e2c890"))
	pv.add_child(pn)
	var ps := Label.new()
	ps.text = "First-year student"
	ps.add_theme_color_override("font_color", Color("a08a6a"))
	pv.add_child(ps)
	player_health = HealthBar.new("Health", 0.0)
	pv.add_child(player_health)
	player_health.set_values(Game.stats.hp, Game.stats.max_hp)

	# message box
	var mp := _panel(Vector2(8, 278), Vector2(400, 78))
	msg_label = RichTextLabel.new()
	msg_label.bbcode_enabled = true
	msg_label.scroll_active = false
	msg_label.custom_minimum_size = Vector2(384, 62)
	mp.add_child(msg_label)
	msg_arrow = Label.new()
	msg_arrow.text = "▼"
	msg_arrow.add_theme_color_override("font_color", Game.C_BRASS)
	msg_arrow.position = Vector2(392, 336)
	msg_arrow.visible = false
	ui.add_child(msg_arrow)

	# command menu FIGHT / BAG / STUDY / RUN
	cmd_panel = _panel(Vector2(414, 278), Vector2(218, 78))
	var cg := GridContainer.new()
	cg.columns = 2
	cg.add_theme_constant_override("h_separation", 4)
	cg.add_theme_constant_override("v_separation", 4)
	cmd_panel.add_child(cg)
	var cmds := [["FIGHT", _on_fight], ["BAG", _on_bag], ["STUDY", _on_study], ["RUN", _on_run]]
	for c in cmds:
		var b := Button.new()
		b.text = c[0]
		b.custom_minimum_size = Vector2(101, 29)
		b.pressed.connect(c[1])
		b.focus_entered.connect(func(): Game.sfx("blip", -8.0))
		cg.add_child(b)
		cmd_buttons.append(b)
	cmd_panel.visible = false

	# move menu (four attack buttons)
	move_panel = _panel(Vector2(8, 278), Vector2(400, 78))
	var mg := GridContainer.new()
	mg.columns = 2
	mg.add_theme_constant_override("h_separation", 4)
	mg.add_theme_constant_override("v_separation", 4)
	move_panel.add_child(mg)
	for i in MOVES.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(192, 29)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx := i
		b.pressed.connect(func(): _on_move(idx))
		b.focus_entered.connect(func(): _show_move_info(idx))
		b.mouse_entered.connect(func(): _show_move_info(idx))
		mg.add_child(b)
		move_buttons.append(b)
	move_panel.visible = false

	desc_panel = _panel(Vector2(8, 248), Vector2(354, 0))
	var dsb: StyleBoxFlat = Game.theme.get_stylebox("panel", "PanelContainer").duplicate()
	dsb.set_content_margin_all(4)
	dsb.content_margin_left = 8
	desc_panel.add_theme_stylebox_override("panel", dsb)
	desc_label = Label.new()
	desc_label.add_theme_color_override("font_color", Color("b8a88a"))
	desc_panel.add_child(desc_label)
	desc_panel.visible = false

	info_panel = _panel(Vector2(414, 278), Vector2(218, 78))
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 2)
	info_panel.add_child(iv)
	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(204, 0)
	info_label.add_theme_constant_override("line_spacing", -3)
	iv.add_child(info_label)
	var back := Button.new()
	back.text = "Back  [Esc]"
	for st in ["normal", "hover", "focus", "pressed"]:
		var bsb: StyleBoxFlat = Game.theme.get_stylebox(st, "Button").duplicate()
		bsb.set_content_margin_all(1)
		back.add_theme_stylebox_override(st, bsb)
	back.pressed.connect(_main_menu)
	iv.add_child(back)
	info_panel.visible = false


func _refresh_player() -> void:
	player_health.set_values(Game.stats.hp, Game.stats.max_hp)


func _refresh_moves() -> void:
	for i in MOVES.size():
		move_buttons[i].text = MOVES[i].name
		move_buttons[i].disabled = pp[i] <= 0


func _show_move_info(i: int) -> void:
	Game.sfx("blip", -8.0)
	var m: Dictionary = MOVES[i]
	var attr_name: String = Game.stats.ATTRIBUTES[m.stat].name
	var line1 := attr_name
	if m.kind == "latin":
		line1 += "  ·  Power %d" % Game.stats.latin_power()
	info_label.text = "%s\nUses left  %d / %d" % [line1, pp[i], m.pp]
	desc_label.text = m.desc


# ---------------------------------------------------------------- messages
func _set_text(t: String) -> void:
	msg_label.text = t
	msg_label.visible_characters = -1


func say(t: String) -> void:
	msg_label.text = t
	msg_label.visible_characters = 0
	typing = true
	var total := msg_label.get_total_character_count()
	var n := 0
	while n < total and typing:
		n += 1
		msg_label.visible_characters = n
		if n % 3 == 0:
			Game.sfx("blip", -12.0)
		await get_tree().create_timer(0.014).timeout
	msg_label.visible_characters = -1
	typing = false
	if Game.auto_advance:
		await get_tree().process_frame
		return
	waiting = true
	msg_arrow.visible = true
	await advanced
	msg_arrow.visible = false
	waiting = false


func _process(_delta: float) -> void:
	if msg_arrow and msg_arrow.visible:
		msg_arrow.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)


func _input(event: InputEvent) -> void:
	if typing or waiting:
		var pressed: bool = event.is_action_pressed("interact") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
		if pressed:
			get_viewport().set_input_as_handled()
			if typing:
				typing = false
			else:
				advanced.emit()
		return
	if move_panel.visible and event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		_main_menu()


# ---------------------------------------------------------------- flow
func _intro() -> void:
	enemy.position.x = ENEMY_POS.x + 260
	player_sprite.position.x = PLAYER_POS.x - 260
	var tw := create_tween().set_parallel(true)
	tw.tween_property(enemy, "position:x", ENEMY_POS.x, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(player_sprite, "position:x", PLAYER_POS.x, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	Game.sfx("scream", -6.0, 0.8)
	await say("%s drags herself into your path!" % ENEMY_NAME)
	await say("Her uniform is from 1962. Her eyes are not from anywhere.")
	_main_menu()


func _main_menu() -> void:
	acting = false
	move_panel.visible = false
	info_panel.visible = false
	desc_panel.visible = false
	cmd_panel.visible = true
	msg_label.get_parent().visible = true
	_set_text("What will you do?")
	cmd_buttons[0].grab_focus()


func _hide_menus() -> void:
	cmd_panel.visible = false
	move_panel.visible = false
	info_panel.visible = false
	desc_panel.visible = false
	msg_label.get_parent().visible = true


func _on_fight() -> void:
	if acting:
		return
	Game.sfx("select")
	cmd_panel.visible = false
	msg_label.get_parent().visible = false
	_refresh_moves()
	move_panel.visible = true
	info_panel.visible = true
	desc_panel.visible = true
	for i in move_buttons.size():
		if not move_buttons[i].disabled:
			move_buttons[i].grab_focus()
			_show_move_info(i)
			break


func _on_move(i: int) -> void:
	if acting or pp[i] <= 0:
		return
	acting = true
	Game.sfx("select")
	_hide_menus()
	pp[i] -= 1
	await _resolve_turn(func(): await _player_move(i))


func _on_bag() -> void:
	if acting:
		return
	acting = true
	Game.sfx("select")
	_hide_menus()
	if not Game.stats.has_item("tea"):
		await say("Your satchel only has crumpled lecture notes in it. No tea left!")
		_main_menu()
		return
	if Game.stats.hp >= Game.stats.max_hp:
		await say("You're already at full health. Better save the tea.")
		_main_menu()
		return
	await _resolve_turn(_drink_tea)


func _drink_tea() -> void:
	var before: int = Game.stats.hp
	Game.stats.remove_item("tea")
	await say("You drink a flask of chamomile tea.")
	Game.sfx("heal")
	Game.stats.heal(15)
	await player_health.set_values(Game.stats.hp, Game.stats.max_hp, true)
	var left: int = Game.stats.item_count("tea")
	await say("You recovered %d health. %s" % [Game.stats.hp - before, "%d flasks left." % left if left > 0 else "That was your last flask."])


func _on_study() -> void:
	if acting:
		return
	acting = true
	Game.sfx("select")
	_hide_menus()
	await _resolve_turn(_study)


func _study() -> void:
	await say("You study her movements, the way you'd study for an exam...")
	if not studied:
		studied = true
		enemy_health.show_numbers = true
		enemy_health.set_values(enemy_hp, enemy_max)
		await say("Her body repeats the same motions, like a memory on a loop. She is a [color=#d2aa5a]Remnant[/color].")
		await say("Remnants fear [color=#d2aa5a]old words[/color]. You'll find her weak spots more often now.")
	elif Game.stats.level("intelligence") >= 2 and player_evade < 3:
		player_evade += 1
		await say("You predict the rhythm of her loop. Your evasion rose!")
	else:
		await say("You can't learn anything more from watching. Time to act.")


func _on_run() -> void:
	if acting:
		return
	acting = true
	Game.sfx("select")
	_hide_menus()
	var chance: float = Game.stats.run_chance() + 0.05 * player_evade
	if randf() < chance:
		await say("You're quicker than she is. You slip into the shadows and back away...")
		var tw := create_tween()
		tw.tween_property(player_sprite, "modulate:a", 0.0, 0.4)
		await tw.finished
		Game.play_music("")
		Game.end_battle("run")
		return
	await say("She jerks into your path. You can't get away!")
	await _enemy_turn()
	if Game.stats.hp <= 0:
		await _lose()
		return
	_main_menu()


## Runs one round. Whoever is faster acts first: you, if your Speed is at
## least the boss's, otherwise her.
func _resolve_turn(player_action: Callable) -> void:
	if Game.stats.acts_first():
		await player_action.call()
		if enemy_hp <= 0:
			await _win()
			return
		await _enemy_turn()
		if Game.stats.hp <= 0:
			await _lose()
			return
	else:
		if not warned_slower:
			warned_slower = true
			await say("She moves before you can. [color=#9ad08a]Speed[/color] decides who strikes first.")
		await _enemy_turn()
		if Game.stats.hp <= 0:
			await _lose()
			return
		await player_action.call()
		if enemy_hp <= 0:
			await _win()
			return
	_main_menu()


# ---------------------------------------------------------------- player moves
func _crit() -> bool:
	return randf() < (0.25 if studied else 0.0625)


func _player_move(i: int) -> void:
	var m: Dictionary = MOVES[i]
	await say("You used [color=#d2aa5a]%s[/color]!" % m.name)
	if randf() > float(m.acc):
		await _lunge_player()
		await say("But she flickered out of the way!")
		return
	match m.kind:
		"damage":
			await _lunge_player()
			var crit := _crit()
			var dmg: float = float(m.power) * Game.stats.strength_multiplier() * randf_range(0.85, 1.0)
			if crit:
				dmg *= 1.5
			await _hurt_enemy(maxi(1, roundi(dmg)), crit)
		"latin":
			used_latin = true
			Game.sfx("latin")
			await _latin_fx()
			var crit := _crit()
			var dmg: float = float(Game.stats.latin_power()) * 1.5 * randf_range(0.85, 1.0)
			if crit:
				dmg *= 1.5
			await _hurt_enemy(maxi(1, roundi(dmg)), crit)
			await say("It's super effective!")
		"debuff":
			await _lunge_player()
			used_retort = true
			var dmg: float = float(m.power) * (1.0 + 0.2 * (Game.stats.level("charisma") - 1)) * randf_range(0.85, 1.0)
			await _hurt_enemy(maxi(1, roundi(dmg)), false)
			if enemy_atk_stage <= -3:
				await say("Her attack won't go any lower!")
			else:
				var stages: int = Game.stats.retort_stages()
				enemy_atk_stage = maxi(-3, enemy_atk_stage - stages)
				if stages > 1:
					await say("Your words cut deep. Her attack fell sharply!")
				else:
					await say("She hesitates, wounded by the words. Her attack fell!")
		"evade":
			var tw := create_tween()
			tw.tween_property(player_sprite, "modulate:a", 0.35, 0.25)
			tw.tween_property(player_sprite, "modulate:a", 1.0, 0.35)
			await tw.finished
			if player_evade >= 3:
				await say("You can't hide any better than this!")
			else:
				player_evade += 1
				await say("You blend into the shadows. Your evasion rose!")


func _lunge_player() -> void:
	var tw := create_tween()
	tw.tween_property(player_sprite, "position", PLAYER_POS + Vector2(24, -14), 0.1)
	tw.tween_property(player_sprite, "position", PLAYER_POS, 0.15)
	await tw.finished


func _latin_fx() -> void:
	var words := ["MEMENTO", "NON", "REPETERE"]
	for w in words:
		var l := Label.new()
		l.text = w
		l.add_theme_font_override("font", Game.title_font)
		l.add_theme_font_size_override("font_size", 32)
		l.add_theme_color_override("font_color", Color("f2d58a"))
		l.add_theme_color_override("font_outline_color", Color("3a1a10"))
		l.add_theme_constant_override("outline_size", 4)
		l.position = Vector2(200, 230)
		ui.add_child(l)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(l, "position", ENEMY_POS + Vector2(-50, -90 + randf_range(-20, 20)), 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.4)
		tw.chain().tween_callback(l.queue_free)
		await get_tree().create_timer(0.18).timeout
	await get_tree().create_timer(0.45).timeout


func _hurt_enemy(dmg: int, crit: bool) -> void:
	Game.sfx("hit")
	_enemy_play("hit")
	for k in 3:
		enemy.modulate = Color(3, 3, 3)
		await get_tree().create_timer(0.06).timeout
		enemy.modulate = Color(1, 1, 1)
		await get_tree().create_timer(0.06).timeout
	enemy_hp = maxi(0, enemy_hp - dmg)
	await enemy_health.set_values(enemy_hp, enemy_max, true)
	if enemy_hp > 0:
		_enemy_play("idle")
	if crit:
		await say("A critical hit!")
	if enemy_hp > 0 and enemy_hp <= enemy_max / 2 and not half_warned:
		half_warned = true
		await say("She flickers. For a second she's just a frightened girl in a school shirt... then she isn't.")


# ---------------------------------------------------------------- enemy
func _enemy_play(anim: String) -> float:
	enemy.offset = Vector2(0, -Game.boss_frame_h(anim) / 2.0)
	enemy.play(anim)
	var d: Array = Game.BOSS_ANIMS[anim]
	return float(d[1]) / float(d[4])


func _pick_enemy_move() -> Dictionary:
	var total := 0
	for m in ENEMY_MOVES:
		total += int(m.weight)
	var r := randi() % total
	for m in ENEMY_MOVES:
		r -= int(m.weight)
		if r < 0:
			return m
	return ENEMY_MOVES[0]


func _enemy_turn() -> void:
	var m := _pick_enemy_move()
	await say("%s used [color=#e05060]%s[/color]!" % [ENEMY_NAME, m.name])
	var dur := _enemy_play(m.anim)
	if m.anim == "attack3":
		Game.sfx("scream", -10.0, 1.4)
	await get_tree().create_timer(dur * 0.7).timeout
	var hit_chance: float = float(m.acc) - 0.12 * player_evade
	var hit := randf() < hit_chance
	if hit:
		_spawn_fx(m.fx)
	await get_tree().create_timer(dur * 0.3 + 0.15).timeout
	_enemy_play("idle")
	if not hit:
		dodges += 1
		await say("You dodged it!")
		return
	var mult := maxf(0.4, 1.0 + 0.2 * enemy_atk_stage)
	var dmg := maxi(1, roundi(float(m.power) * mult * randf_range(0.85, 1.0)))
	Game.sfx("hit", 0.0, 0.8)
	_shake()
	for k in 3:
		player_sprite.modulate = Color(1, 0.3, 0.3)
		await get_tree().create_timer(0.07).timeout
		player_sprite.modulate = Color(1, 1, 1)
		await get_tree().create_timer(0.07).timeout
	Game.stats.damage(dmg)
	await player_health.set_values(Game.stats.hp, Game.stats.max_hp, true)
	if m.name == "Whisper Your Name":
		if player_evade > -2:
			player_evade -= 1
		await say("She knows your name. She shouldn't. Your evasion fell!")
	elif m.anim == "attack3" and Game.stats.hp > 0:
		await say("Something from under the floor grabbed at you!")


func _spawn_fx(fx_name: String) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % fx_name)
	s.scale = Vector2(2, 2)
	s.position = PLAYER_POS + Vector2(10, -70)
	if fx_name == "fx_eye":
		s.position = ENEMY_POS + Vector2(-60, -80)
	if fx_name == "fx_rift":
		s.position = PLAYER_POS + Vector2(0, -30)
	add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.tween_callback(s.queue_free)


func _shake() -> void:
	var tw := create_tween()
	for k in 6:
		tw.tween_property(self, "position", Vector2(randf_range(-5, 5), randf_range(-3, 3)), 0.035)
	tw.tween_property(self, "position", Vector2.ZERO, 0.035)


# ---------------------------------------------------------------- endings
func _win() -> void:
	var dur := _enemy_play("death")
	Game.sfx("scream", -4.0, 0.6)
	await get_tree().create_timer(dur + 0.3).timeout
	await say("%s sinks into the floorboards..." % ENEMY_NAME)
	await say("A voice from everywhere at once: \"The college remembers.\"")
	await say("You won!")
	await _grant_battle_rewards()
	Game.play_music("")
	Game.end_battle("win")


## One-time progression for beating this boss, based on how you fought.
func _grant_battle_rewards() -> void:
	var st = Game.stats
	if st.has_claimed("boss1_strength"):
		return
	st.grant_xp("strength", 3, "boss1_strength")
	await say("Surviving that fight hardened you. [color=#d8a46a]Strength[/color] experience gained.")
	var speed_xp := 1 + mini(dodges, 2)
	st.grant_xp("speed", speed_xp, "boss1_speed")
	if dodges > 0:
		await say("You dodged %d of her attacks. [color=#9ad08a]Speed[/color] experience gained." % dodges)
	else:
		await say("You kept on your feet. [color=#9ad08a]Speed[/color] experience gained.")
	var int_xp := (1 if studied else 0) + (1 if used_latin else 0)
	if int_xp > 0:
		st.grant_xp("intelligence", int_xp, "boss1_intelligence")
		await say("You fought with your head. [color=#8fb0d8]Intelligence[/color] experience gained.")
	if used_retort:
		st.grant_xp("charisma", 1, "boss1_charisma")
		await say("Even a ghost flinched at your words. [color=#d88fb0]Charisma[/color] experience gained.")


func _lose() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player_sprite, "position:y", PLAYER_POS.y + 40, 0.6)
	tw.tween_property(player_sprite, "modulate:a", 0.0, 0.6)
	await tw.finished
	await say("You collapse. The last thing you hear is your name, read aloud from an old register...")
	Game.play_music("")
	Game.end_battle("lose")
