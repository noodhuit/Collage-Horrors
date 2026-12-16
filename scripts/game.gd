extends Node
## Scene flow, story flags, UI layers (HUD, dialogue, notices, character
## record, fades), audio and sprite helpers. Autoloaded as "Game".
## The player's attributes, health and satchel live in Game.stats
## (scripts/player_stats.gd).

const FONT_PATH := "res://assets/fonts/PixelifySans.ttf"
const TITLE_FONT_PATH := "res://assets/fonts/Jacquard12.ttf"

const DORM := "res://scenes/dorm.tscn"
const HALLWAY := "res://scenes/hallway.tscn"
const CLASSROOM := "res://scenes/classroom.tscn"
const BATTLE := "res://scenes/battle.tscn"
const TITLE := "res://scenes/title.tscn"

# Palette shared by the UI.
const C_PARCH := Color("cebe98")
const C_BRASS := Color("d2aa5a")
const C_BURG := Color("642028")
const C_INK := Color("0e0a0c")
const C_PANEL := Color(0.075, 0.045, 0.06, 0.94)

# name: [path, frames, frame_w, frame_h, fps, loop]
const BOSS_ANIMS := {
	"idle": ["res://assets/sprites/boss_idle.png", 4, 51, 64, 5.0, true],
	"walk": ["res://assets/sprites/boss_walk.png", 4, 59, 67, 6.0, true],
	"attack1": ["res://assets/sprites/boss_attack1.png", 4, 93, 62, 9.0, false],
	"attack2": ["res://assets/sprites/boss_attack2.png", 4, 118, 51, 9.0, false],
	"attack3": ["res://assets/sprites/boss_attack3.png", 2, 92, 50, 4.0, false],
	"hit": ["res://assets/sprites/boss_hit.png", 2, 74, 54, 8.0, false],
	"hurt": ["res://assets/sprites/boss_hurt.png", 3, 60, 47, 7.0, false],
	"death": ["res://assets/sprites/boss_death.png", 6, 109, 63, 5.0, false],
}

# ---------------------------------------------------------------- state
var stats  # player_stats.gd: attributes, health, satchel, standing
var flags := {}
var day := 1

## The night's objective. Each step is worked out from the story flags, so
## there is no separate progress counter to fall out of sync.
const OBJECTIVES := [
	"Investigate the east wing hallway",
	"Search where the ghost vanished",
	"Answer to the Society in the hallway",
	"Return to your dorm room",
]
const SOCIETY_RESOLVED := ["gave_id", "kept_id", "persuaded"]

var next_spawn := "start"
var spawn_override = null   # Vector2 or null
var return_pos := Vector2.ZERO
## True while something (dialogue, a menu, a transition, an end screen)
## should stop the player from moving or interacting.
var busy := false:
	get:
		return _busy or ended
	set(value):
		_busy = value
var _busy := false
## True once the night is won or lost; cleared by restart().
var ended := false
var transitioning := false
var auto_advance := false   # used by automated tests to skip key presses
var test_choice := -1       # automated tests: which dialogue option to pick

# ---------------------------------------------------------------- ui
var font: FontFile
var ui_font: FontVariation
var title_font: FontFile
var theme: Theme
var dialogue  # dialogue.gd instance
var character_menu  # character_menu.gd instance
var hud_layer: CanvasLayer
var hud_room: Label
var hud_health  # health_bar.gd instance
var hud_objective: Label
var end_screen  # end_screen.gd instance
var _last_objective := -1
var fade_layer: CanvasLayer
var fade_rect: ColorRect
var notice_layer: CanvasLayer
var toast_label: Label
var notice_box: VBoxContainer
var _toast_queue: Array[String] = []
var _toast_running := false
var fx_layer: CanvasLayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cache := {}
var music: AudioStreamPlayer
var _music_name := ""
var _char_frames := {}
var _boss_frames: SpriteFrames


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	stats = preload("res://scripts/player_stats.gd").new()
	add_child(stats)
	stats.reset()
	stats.attribute_changed.connect(_on_attribute_changed)
	_setup_input()
	_setup_theme()
	_setup_layers()
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	music = AudioStreamPlayer.new()
	music.volume_db = -8.0
	music.finished.connect(func(): music.play())
	add_child(music)


func new_game() -> void:
	flags = {}
	day = 1
	_last_objective = -1
	stats.reset()


# ---------------------------------------------------------------- objective
func objective_step() -> int:
	if not flags.get("boss_defeated", false):
		return 0
	if not flags.get("got_student_id", false):
		return 1
	if not SOCIETY_RESOLVED.has(flags.get("society_choice", "")):
		return 2
	return 3


func objective_text() -> String:
	return OBJECTIVES[objective_step()]


## Every step before the last is done: walking into the dorm now wins.
func objective_ready_to_finish() -> bool:
	return objective_step() == OBJECTIVES.size() - 1


func _process(_delta: float) -> void:
	if hud_objective == null or not hud_layer.visible:
		return
	var step := objective_step()
	if step != _last_objective:
		hud_objective.text = "Objective: " + OBJECTIVES[step]
		if _last_objective != -1:
			notice("New objective: " + OBJECTIVES[step], Color("e2c890"))
		_last_objective = step


# ---------------------------------------------------------------- win / lose / restart
func win() -> void:
	if ended:
		return
	ended = true
	play_music("ambient")
	sfx("chime")
	var body := "You made it back to your room with the truth about the east wing. "
	match flags.get("society_choice", ""):
		"gave_id":
			body += "The ID card is in Imogen Vale's blazer now. The Society trusts you. The Journalism Club may never forgive you."
		"kept_id":
			body += "The ID card with your face on it is in your satchel. The Society is watching you, but you still hold the proof."
		_:
			body += "You talked your way into keeping the ID card. Both sides think you're on theirs. For now."
	end_screen.show_win(body, _summary())


func game_over() -> void:
	if ended:
		return
	ended = true
	play_music("")
	sfx("scream", -4.0, 0.7)
	end_screen.show_lose(
		"The Possessed Student dragged you into the floorboards. Tomorrow your name will be on the register, in your handwriting, forty times.",
		_summary())


func _summary() -> String:
	var parts := []
	for id in stats.ATTRIBUTE_ORDER:
		parts.append("%s %d" % [stats.ATTRIBUTES[id].name, stats.level(id)])
	return "Night %d.  %s.\nThe Society: %s.  Journalism Club: %s." % [
		day, ",  ".join(parts),
		stats.standing_word(stats.society_trust), stats.standing_word(stats.journalism_trust)]


## Starts a fresh night. Rooms build their enemies, pickups and NPCs from the
## flags, so resetting the data here resets the world too.
func restart(scene_path := DORM) -> void:
	if transitioning:
		return
	transitioning = true
	await fade(1.0, 0.5)
	end_screen.close()
	_clear_session_ui()
	new_game()
	ended = false
	_busy = false
	next_spawn = "start"
	spawn_override = null
	return_pos = Vector2.ZERO
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade(0.0, 0.5)
	transitioning = false


func _clear_session_ui() -> void:
	_toast_queue.clear()
	toast_label.modulate.a = 0.0
	for c in notice_box.get_children():
		notice_box.remove_child(c)
		c.queue_free()
	if character_menu.is_open:
		character_menu.is_open = false
		character_menu.visible = false
	dialogue.visible = false
	play_music("")


# ---------------------------------------------------------------- input
func _add_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _setup_input() -> void:
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("interact", [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER])
	_add_action("cancel", [KEY_ESCAPE, KEY_BACKSPACE, KEY_Q])
	_add_action("toggle_fullscreen", [KEY_F11])
	_add_action("character_menu", [KEY_C, KEY_TAB, KEY_I])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


# ---------------------------------------------------------------- theme
func _box(bg: Color, border: Color, width := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_content_margin_all(6)
	sb.anti_aliasing = false
	return sb


func _setup_theme() -> void:
	font = load(FONT_PATH)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	# Wider word gaps and one extra pixel between letters keep the pixel
	# font readable at 640x360.
	ui_font = FontVariation.new()
	ui_font.base_font = font
	ui_font.spacing_space = 3
	ui_font.spacing_glyph = 1
	title_font = load(TITLE_FONT_PATH)
	title_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	theme = Theme.new()
	theme.default_font = ui_font
	theme.default_font_size = 16
	theme.set_constant("line_spacing", "Label", 1)
	theme.set_constant("line_separation", "RichTextLabel", 3)
	var panel := _box(C_PANEL, C_BRASS)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)
	theme.set_stylebox("normal", "Button", _box(Color("2a1218"), Color("6e4a2a")))
	theme.set_stylebox("hover", "Button", _box(Color("4a1a24"), C_BRASS))
	theme.set_stylebox("focus", "Button", _box(Color("4a1a24"), C_BRASS))
	theme.set_stylebox("pressed", "Button", _box(Color("64202c"), Color("f0d090")))
	theme.set_stylebox("disabled", "Button", _box(Color("1a1214"), Color("3a2a22")))
	theme.set_color("font_color", "Button", C_PARCH)
	theme.set_color("font_hover_color", "Button", Color("f6e2b0"))
	theme.set_color("font_focus_color", "Button", Color("f6e2b0"))
	theme.set_color("font_pressed_color", "Button", Color("ffffff"))
	theme.set_color("font_disabled_color", "Button", Color("6a5a4a"))
	theme.set_color("font_color", "Label", C_PARCH)
	theme.set_color("default_color", "RichTextLabel", C_PARCH)
	theme.set_font("normal_font", "RichTextLabel", ui_font)
	theme.set_font("italics_font", "RichTextLabel", ui_font)
	theme.set_font("bold_font", "RichTextLabel", ui_font)
	theme.set_font_size("normal_font_size", "RichTextLabel", 16)
	var bar_bg := _box(Color("1a0e10"), C_INK, 1)
	bar_bg.set_content_margin_all(0)
	var bar_fill := _box(Color("5e9a5a"), Color("5e9a5a"), 0)
	bar_fill.set_content_margin_all(0)
	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)


# ---------------------------------------------------------------- layers
func _setup_layers() -> void:
	# subtle vignette + grain over the world (below the HUD)
	fx_layer = CanvasLayer.new()
	fx_layer.layer = 5
	add_child(fx_layer)
	var vig := ColorRect.new()
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.size = Vector2(640, 360)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float strength = 0.75;
void fragment() {
	vec2 uv = UV - 0.5;
	float v = smoothstep(0.30, 0.78, length(uv * vec2(1.0, 0.8)));
	float n = fract(sin(dot(floor(FRAGCOORD.xy / 2.0) + floor(TIME * 12.0), vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(0.02, 0.0, 0.02, v * strength + n * 0.035);
}
"""
	mat.shader = sh
	vig.material = mat
	fx_layer.add_child(vig)

	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	var hud := PanelContainer.new()
	hud.theme = theme
	hud.position = Vector2(6, 6)
	hud.custom_minimum_size = Vector2(150, 0)
	hud_layer.add_child(hud)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	hud.add_child(vb)
	hud_room = Label.new()
	hud_room.add_theme_color_override("font_color", C_BRASS)
	vb.add_child(hud_room)
	hud_health = preload("res://scripts/ui/health_bar.gd").new("Health", 138.0)
	vb.add_child(hud_health)
	hud_objective = Label.new()
	hud_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_objective.custom_minimum_size = Vector2(138, 0)
	hud_objective.add_theme_color_override("font_color", Color("e2c890"))
	hud_objective.add_theme_constant_override("line_spacing", -2)
	vb.add_child(hud_objective)
	var record := Button.new()
	record.text = "Student Record  [C]"
	record.focus_mode = Control.FOCUS_NONE
	var small := _box(Color("2a1218"), Color("6e4a2a"), 1)
	small.set_content_margin_all(2)
	for st in ["normal", "hover", "pressed"]:
		record.add_theme_stylebox_override(st, small if st == "normal" else _box(Color("4a1a24"), C_BRASS, 1))
	record.get_theme_stylebox("hover").set_content_margin_all(2)
	record.get_theme_stylebox("pressed").set_content_margin_all(2)
	record.pressed.connect(func(): open_character_menu())
	vb.add_child(record)
	hud_layer.visible = false
	stats.hp_changed.connect(func(h, m): hud_health.set_values(h, m, hud_layer.visible))

	# notices sit on their own layer so they also show after battles
	notice_layer = CanvasLayer.new()
	notice_layer.layer = 40
	add_child(notice_layer)
	toast_label = Label.new()
	toast_label.theme = theme
	toast_label.add_theme_color_override("font_color", Color("f2d58a"))
	toast_label.add_theme_color_override("font_outline_color", C_INK)
	toast_label.add_theme_constant_override("outline_size", 5)
	toast_label.add_theme_font_size_override("font_size", 32)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.size = Vector2(640, 40)
	toast_label.position = Vector2(0, 120)
	toast_label.modulate.a = 0.0
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_layer.add_child(toast_label)
	notice_box = VBoxContainer.new()
	notice_box.theme = theme
	notice_box.position = Vector2(440, 8)
	notice_box.custom_minimum_size = Vector2(192, 0)
	notice_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	notice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_layer.add_child(notice_box)

	dialogue = preload("res://scripts/dialogue.gd").new()
	add_child(dialogue)
	character_menu = preload("res://scripts/ui/character_menu.gd").new()
	add_child(character_menu)
	end_screen = preload("res://scripts/ui/end_screen.gd").new()
	add_child(end_screen)
	end_screen.play_again_pressed.connect(restart)
	end_screen.menu_pressed.connect(func(): restart(TITLE))

	fade_layer = CanvasLayer.new()
	fade_layer.layer = 50
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.size = Vector2(640, 360)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade_rect)


func show_hud(on: bool, room_name := "") -> void:
	hud_layer.visible = on
	if room_name != "":
		hud_room.text = room_name
	hud_health.set_values(stats.hp, stats.max_hp)


func open_character_menu() -> void:
	if busy or transitioning or not hud_layer.visible:
		return
	character_menu.open()


## Big centred banner, queued so banners never overwrite each other.
func toast(text: String) -> void:
	_toast_queue.append(text)
	if not _toast_running:
		_run_toasts()


func _run_toasts() -> void:
	_toast_running = true
	while not _toast_queue.is_empty():
		toast_label.text = _toast_queue.pop_front()
		toast_label.position = Vector2(0, 130)
		var tw := create_tween()
		tw.tween_property(toast_label, "modulate:a", 1.0, 0.25)
		tw.parallel().tween_property(toast_label, "position:y", 110.0, 0.6)
		tw.tween_interval(1.2)
		tw.tween_property(toast_label, "modulate:a", 0.0, 0.4)
		await tw.finished
	_toast_running = false


## Small notice in the top-right corner, e.g. "+2 Charisma experience".
func notice(text: String, color := C_PARCH) -> void:
	var p := PanelContainer.new()
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(178, 0)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_box.add_child(p)
	var tw := p.create_tween()
	p.modulate.a = 0.0
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func _on_attribute_changed(id: String, levels_gained: int, xp_gained: int) -> void:
	if xp_gained <= 0:
		return
	var info: Dictionary = stats.ATTRIBUTES[id]
	notice("+%d %s experience" % [xp_gained, info.name], info.color)
	if levels_gained > 0:
		sfx("chime")
		toast("%s rose to %d" % [info.name, stats.level(id)])


# ---------------------------------------------------------------- scenes
func fade(to_alpha: float, time := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", to_alpha, time)
	await tw.finished


func change_room(path: String, spawn := "default", pos_override = null) -> void:
	if transitioning:
		return
	transitioning = true
	busy = true
	sfx("door")
	await fade(1.0)
	next_spawn = spawn
	spawn_override = pos_override
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade(0.0)
	transitioning = false


func start_battle(player_pos: Vector2) -> void:
	if transitioning:
		return
	transitioning = true
	busy = true
	return_pos = player_pos
	# classic battle-swipe flash
	for i in 3:
		fade_rect.color = Color(0.9, 0.85, 0.8, 0.9)
		await get_tree().create_timer(0.06).timeout
		fade_rect.color = Color(0, 0, 0, 0)
		await get_tree().create_timer(0.06).timeout
	await fade(1.0, 0.4)
	get_tree().change_scene_to_file(BATTLE)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade(0.0, 0.3)
	transitioning = false


## Leaves a battle that was won or escaped. Losing calls game_over() instead.
func end_battle(result: String) -> void:
	transitioning = true
	await fade(1.0, 0.6)
	match result:
		"win":
			flags["boss_defeated"] = true
			next_spawn = "battle_return"
			spawn_override = return_pos
			get_tree().change_scene_to_file(HALLWAY)
		"run":
			flags["boss_grace"] = true
			next_spawn = "battle_return"
			spawn_override = Vector2(maxf(120.0, return_pos.x - 110.0), return_pos.y)
			get_tree().change_scene_to_file(HALLWAY)
	await get_tree().process_frame
	await get_tree().process_frame
	await fade(0.0, 0.6)
	transitioning = false


# ---------------------------------------------------------------- dialogue shortcuts
func say(lines: Array, speaker := "") -> void:
	await dialogue.show_lines(lines, speaker)


func ask(text: String, options: Array, speaker := "") -> int:
	return await dialogue.ask(text, options, speaker)


# ---------------------------------------------------------------- audio
func sfx(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sfx_cache.has(sound):
		var path := "res://assets/audio/%s.wav" % sound
		if not ResourceLoader.exists(path):
			return
		_sfx_cache[sound] = load(path)
	for p in _sfx_players:
		if not p.playing:
			p.stream = _sfx_cache[sound]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return


func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	music.stop()
	if track == "":
		return
	music.stream = load("res://assets/audio/%s.wav" % track)
	music.play()


# ---------------------------------------------------------------- sprite frames
func player_frames() -> SpriteFrames:
	return character_frames("player")


## Builds walk/idle animations from 64x64 direction strips named
## "<prefix>_<direction>.png". Used by Isabelle (player), Imogen (society),
## Wren (journalist) and Teddy (cricket).
##  - 3-frame strips walk 0,1,2,1; 4-frame strips walk 0,1,2,3.
##  - Idle uses frame 1, the standing pose, so nobody slides on the spot.
##  - A direction with no strip (the cricket sheet has no back row) falls
##    back to the front-facing strip instead of failing to load.
func character_frames(prefix: String) -> SpriteFrames:
	if _char_frames.has(prefix):
		return _char_frames[prefix]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for dir in ["down", "left", "right", "up"]:
		var path := "res://assets/sprites/%s_%s.png" % [prefix, dir]
		if not ResourceLoader.exists(path):
			path = "res://assets/sprites/%s_down.png" % prefix
		var tex: Texture2D = load(path)
		var count := tex.get_width() / 64
		var frames := []
		for i in count:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 64, 0, 64, 64)
			frames.append(at)
		sf.add_animation("walk_" + dir)
		sf.set_animation_speed("walk_" + dir, 7.0)
		var order: Array = [0, 1, 2, 1] if count == 3 else range(count)
		for i in order:
			sf.add_frame("walk_" + dir, frames[i])
		sf.add_animation("idle_" + dir)
		sf.add_frame("idle_" + dir, frames[1])
	_char_frames[prefix] = sf
	return sf


func boss_frames() -> SpriteFrames:
	if _boss_frames:
		return _boss_frames
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in BOSS_ANIMS:
		var d: Array = BOSS_ANIMS[anim]
		var tex: Texture2D = load(d[0])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, d[4])
		sf.set_animation_loop(anim, d[5])
		for i in int(d[1]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * int(d[2]), 0, int(d[2]), int(d[3]))
			sf.add_frame(anim, at)
	_boss_frames = sf
	return sf


## Height of a boss animation frame, used to keep feet planted.
func boss_frame_h(anim: String) -> float:
	return float(BOSS_ANIMS[anim][3])
