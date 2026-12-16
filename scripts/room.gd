extends Node2D
## Base class for walkable rooms. Subclasses set the fields in _init()
## and add props, doors and interactions in build().

const PlayerScript := preload("res://scripts/player.gd")
const LIGHT_TEX := preload("res://assets/props/light.png")

var room_name := "Room"
var bg_path := ""
var room_size := Vector2(640, 360)
var wall_h := 120.0
var darkness := Color(0.5, 0.46, 0.56)
var music_track := "ambient"
var spawns := {"default": Vector2(320, 240)}

var world: Node2D
var player: CharacterBody2D
var camera: Camera2D
var interactables: Array = []   # [{pos, radius, label, cb}]
var prompt: Label
var flicker_lights: Array = []


func build() -> void:
	pass


func on_enter() -> void:
	pass


func _ready() -> void:
	Game.busy = true
	var bg := Sprite2D.new()
	bg.texture = load(bg_path)
	bg.centered = false
	bg.z_index = -10
	add_child(bg)

	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	var cm := CanvasModulate.new()
	cm.color = darkness
	add_child(cm)

	_add_walls()
	build()

	player = PlayerScript.new()
	player.room = self
	var spawn: Vector2 = spawns.get(Game.next_spawn, spawns["default"])
	if Game.spawn_override != null:
		spawn = Game.spawn_override
		Game.spawn_override = null
	player.position = spawn
	world.add_child(player)
	if Game.next_spawn != "start" and Game.next_spawn != "bed":
		player.face("down")

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(room_size.x)
	camera.limit_bottom = int(room_size.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	player.add_child(camera)
	camera.make_current()

	prompt = Label.new()
	prompt.theme = Game.theme
	prompt.add_theme_color_override("font_color", Color("f2d58a"))
	prompt.add_theme_color_override("font_outline_color", Game.C_INK)
	prompt.add_theme_constant_override("outline_size", 4)
	prompt.z_index = 100
	prompt.visible = false
	add_child(prompt)

	Game.show_hud(true, room_name)
	Game.play_music(music_track)
	await get_tree().create_timer(0.3).timeout
	while Game.transitioning:
		await get_tree().process_frame
	await on_enter()
	if not Game.transitioning:
		Game.busy = false


func _process(_delta: float) -> void:
	for l in flicker_lights:
		var base: float = l.get_meta("base")
		if randf() < 0.04:
			l.energy = base * randf_range(0.2, 0.7)
		else:
			l.energy = lerpf(l.energy, base, 0.1)
	var it = _nearest_interactable()
	if it != null and not Game.busy:
		prompt.text = "[E] " + str(it.label)
		prompt.position = _it_pos(it) + Vector2(-prompt.size.x / 2.0, -float(it.get("h", 40)) - 18.0)
		prompt.position.x = clampf(prompt.position.x, 4, room_size.x - prompt.size.x - 4)
		prompt.visible = true
	else:
		prompt.visible = false


# ---------------------------------------------------------------- builders
func _static_rect(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	col.position = rect.position + rect.size / 2.0
	body.add_child(col)
	add_child(body)


func _add_walls() -> void:
	_static_rect(Rect2(-20, -20, room_size.x + 40, wall_h + 22))          # back wall
	_static_rect(Rect2(-20, 0, 20, room_size.y))                           # left
	_static_rect(Rect2(room_size.x, 0, 20, room_size.y))                   # right
	_static_rect(Rect2(-20, room_size.y - 12, room_size.x + 40, 30))       # front


## Adds a prop sprite whose bottom-centre sits at base_pos.
## foot is the size of the blocking footprint, measured up from the base.
func add_prop(tex_path: String, base_pos: Vector2, foot := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	var tex: Texture2D = load(tex_path)
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-floorf(tex.get_width() / 2.0), -tex.get_height())
	s.position = base_pos
	world.add_child(s)
	if foot != Vector2.ZERO:
		_static_rect(Rect2(base_pos.x - foot.x / 2.0, base_pos.y - foot.y, foot.x, foot.y))
	return s


## Registers something the player can press E on.
func add_interact(pos: Vector2, radius: float, label: String, cb: Callable, h := 40.0) -> Dictionary:
	var d := {"pos": pos, "radius": radius, "label": label, "cb": cb, "h": h}
	interactables.append(d)
	return d


func add_door(rect: Rect2, target_scene: String, spawn: String) -> void:
	var area := Area2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	col.position = rect.position + rect.size / 2.0
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(func(body):
		if body == player and not Game.busy:
			Game.change_room(target_scene, spawn))


func add_light(pos: Vector2, color: Color, energy := 1.0, size := 1.0, flicker := false) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = LIGHT_TEX
	l.position = pos
	l.color = color
	l.energy = energy
	l.texture_scale = size
	l.set_meta("base", energy)
	add_child(l)
	if flicker:
		flicker_lights.append(l)
	return l


# ---------------------------------------------------------------- interaction
## Where an interactable is now: NPCs move, so they report their own position.
func _it_pos(it: Dictionary) -> Vector2:
	if it.has("node") and is_instance_valid(it.node):
		return it.node.position
	return it.pos


## Adds a walking/standing NPC (scripts/npc.gd) and makes it talkable through
## the normal interaction prompt. cb runs the conversation; while it runs the
## NPC stops, turns to face the player and ignores further presses.
func add_npc(npc: Node2D, label: String, cb: Callable) -> Dictionary:
	world.add_child(npc)
	var it := add_interact(npc.position, 40, label, func():
		npc.talking = true
		npc.face_toward(player.position)
		player.face(_dir_toward(player.position, npc.position))
		await cb.call()
		npc.talking = false, 72)
	it["node"] = npc
	return it


static func _dir_toward(from: Vector2, to: Vector2) -> String:
	var d := to - from
	if absf(d.x) > absf(d.y):
		return "right" if d.x > 0 else "left"
	return "down" if d.y > 0 else "up"


func _nearest_interactable():
	if player == null:
		return null
	var probe: Vector2 = player.position + player.facing_vector() * 10.0
	var best = null
	var best_d := INF
	for it in interactables:
		var d: float = probe.distance_to(_it_pos(it))
		if d <= float(it.radius) and d < best_d:
			best = it
			best_d = d
	return best


func try_interact() -> void:
	var it = _nearest_interactable()
	if it == null:
		return
	Game.busy = true
	prompt.visible = false
	Game.sfx("select", -4.0)
	await it.cb.call()
	if not Game.transitioning and is_inside_tree():
		Game.busy = false
