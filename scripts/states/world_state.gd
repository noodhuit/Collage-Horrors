class_name WorldState
extends GameState
## Base for states that walk a tile map. Subclasses supply map rows, theme and spawn.

const VIEW := Vector2(320, 180)

var grid: TileGrid
var player: GridActor
var camera: Camera2D

func _map_rows() -> PackedStringArray:
	return PackedStringArray()

func _theme() -> int:
	return TileGrid.Zone.SAFE

func _spawn() -> Vector2i:
	return Vector2i.ONE

func _ready() -> void:
	super._ready()
	grid = TileGrid.new()
	add_child(grid)
	grid.setup(_map_rows(), _theme())
	player = GridActor.new()
	player.grid = grid
	add_child(player)
	player.place(_spawn())
	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()
	_update_camera()

func _process(delta: float) -> void:
	super._process(delta)
	if not player.moving:
		var dir := _read_direction()
		if dir != Vector2i.ZERO:
			player.try_step(dir)
	_update_camera()

func _read_direction() -> Vector2i:
	if Input.is_action_pressed("move_up"): return Vector2i.UP
	if Input.is_action_pressed("move_down"): return Vector2i.DOWN
	if Input.is_action_pressed("move_left"): return Vector2i.LEFT
	if Input.is_action_pressed("move_right"): return Vector2i.RIGHT
	return Vector2i.ZERO

## Follows the player; maps smaller than the screen are centred instead.
func _update_camera() -> void:
	var map_px := Vector2(grid.pixel_size())
	var target := player.position + Vector2(8, 8)
	var c := Vector2.ZERO
	for axis in 2:
		if map_px[axis] <= VIEW[axis]:
			c[axis] = map_px[axis] / 2.0
		else:
			c[axis] = clampf(target[axis], VIEW[axis] / 2.0, map_px[axis] - VIEW[axis] / 2.0)
	camera.position = c.round()

func clock_line() -> String:
	return "Day %d  %s" % [Session.clock.day, Session.clock.time_string()]
