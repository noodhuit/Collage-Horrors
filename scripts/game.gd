extends Node
## Global game state, UI layers (HUD, dialogue, fades) and helpers.
## Autoloaded as "Game".

signal stats_changed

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

# Sprite strips sliced from the provided sheets (64x64-class characters).
const PLAYER_ANIMS := {
	"down": "res://assets/sprites/player_down.png",
	"left": "res://assets/sprites/player_left.png",
	"right": "res://assets/sprites/player_right.png",
	"up": "res://assets/sprites/player_up.png",
}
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
var stats := {"intelligence": 1, "strength": 1, "stealth": 1, "charisma": 1}
var max_hp := 36
var hp := 36
var tea := 3
var flags := {}
var journalism_trust := 0
var society_trust := 0
var evidence: Array[String] = []

var next_spawn := "start"
var spawn_override = null   # Vector2 or null
var return_pos := Vector2.ZERO
var busy := false
var transitioning := false
var auto_advance := false   # used by automated tests to skip key presses

# ---------------------------------------------------------------- ui
var font: FontFile
var title_font: FontFile
var theme: Theme
var dialogue  # dialogue.gd instance
var hud_layer: CanvasLayer
var hud_room: Label
var hud_hp: Label
var hud_stats: Label
var fade_layer: CanvasLayer
var fade_rect: ColorRect
var toast_label: Label
var fx_layer: CanvasLayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cache := {}
var music: AudioStreamPlayer
var _music_name := ""
var _player_frames: SpriteFrames
var _boss_frames: SpriteFrames


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	stats = {"intelligence": 1, "strength": 1, "stealth": 1, "charisma": 1}
	max_hp = 36
	hp = max_hp
	tea = 3
	flags = {}
	journalism_trust = 0
	society_trust = 0
	evidence = []
	stats_changed.emit()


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
	title_font = load(TITLE_FONT_PATH)
	title_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 16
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
	theme.set_font("normal_font", "RichTextLabel", font)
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
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	hud.add_child(vb)
	hud_room = Label.new()
	hud_room.add_theme_color_override("font_color", C_BRASS)
	vb.add_child(hud_room)
	hud_hp = Label.new()
	vb.add_child(hud_hp)
	hud_stats = Label.new()
	hud_stats.add_theme_font_size_override("font_size", 16)
	vb.add_child(hud_stats)
	hud_layer.visible = false
	stats_changed.connect(_refresh_hud)

	toast_label = Label.new()
	toast_label.theme = theme
	toast_label.add_theme_color_override("font_color", Color("f2d58a"))
	toast_label.add_theme_color_override("font_outline_color", C_INK)
	toast_label.add_theme_constant_override("outline_size", 4)
	toast_label.add_theme_font_size_override("font_size", 32)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.size = Vector2(640, 40)
	toast_label.position = Vector2(0, 120)
	toast_label.modulate.a = 0.0
	hud_layer.add_child(toast_label)

	dialogue = preload("res://scripts/dialogue.gd").new()
	add_child(dialogue)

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
	_refresh_hud()


func _refresh_hud() -> void:
	if hud_hp == null:
		return
	hud_hp.text = "HP %d/%d   Tea x%d" % [hp, max_hp, tea]
	hud_stats.text = "INT %d  STR %d  STL %d  CHA %d" % [stats.intelligence, stats.strength, stats.stealth, stats.charisma]


func add_stat(stat: String, amount := 1) -> void:
	stats[stat] = int(stats[stat]) + amount
	stats_changed.emit()


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.position = Vector2(0, 130)
	var tw := create_tween()
	tw.tween_property(toast_label, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(toast_label, "position:y", 110.0, 0.6)
	tw.tween_interval(1.4)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.5)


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
		_:
			hp = max_hp
			flags["woke_after_loss"] = true
			next_spawn = "bed"
			spawn_override = null
			get_tree().change_scene_to_file(DORM)
	stats_changed.emit()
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
	if _player_frames:
		return _player_frames
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for dir in PLAYER_ANIMS:
		var tex: Texture2D = load(PLAYER_ANIMS[dir])
		var frames := []
		for i in 3:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 64, 0, 64, 64)
			frames.append(at)
		sf.add_animation("walk_" + dir)
		sf.set_animation_speed("walk_" + dir, 7.0)
		for i in [0, 1, 2, 1]:
			sf.add_frame("walk_" + dir, frames[i])
		sf.add_animation("idle_" + dir)
		sf.add_frame("idle_" + dir, frames[1])
	_player_frames = sf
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
