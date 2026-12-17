class_name GridActor
extends Node2D
## Tile-stepping actor with a 16x24 sprite (feet anchored to the tile bottom).
## Sprite sheet layout: 4 columns (walk frames) x 4 rows (down, left, right, up).

signal stepped(tile: Vector2i)

const STEP_TIME := 0.12
const FRAME_W := 16
const FRAME_H := 24
const DIRS := ["down", "left", "right", "up"]

static var _frames: SpriteFrames

var grid: TileGrid
var tile := Vector2i.ZERO
var facing := Vector2i.DOWN
var moving := false
var sprite: AnimatedSprite2D

func _init() -> void:
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _get_frames()
	sprite.centered = false
	sprite.position = Vector2(0, TileGrid.TILE - FRAME_H)
	add_child(sprite)
	sprite.play("idle_down")

static func _get_frames() -> SpriteFrames:
	if _frames:
		return _frames
	var sheet: Texture2D = load("res://assets/characters/player_sheet.png")
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for row in DIRS.size():
		var walk := "walk_%s" % DIRS[row]
		var idle := "idle_%s" % DIRS[row]
		sf.add_animation(walk)
		sf.set_animation_speed(walk, 8.0)
		sf.set_animation_loop(walk, true)
		sf.add_animation(idle)
		sf.set_animation_loop(idle, false)
		for col in 4:
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(col * FRAME_W, row * FRAME_H, FRAME_W, FRAME_H)
			sf.add_frame(walk, at)
			if col == 0:
				sf.add_frame(idle, at)
	_frames = sf
	return sf

func place(t: Vector2i) -> void:
	tile = t
	position = TileGrid.tile_to_world(t)

func try_step(dir: Vector2i) -> bool:
	if moving:
		return false
	facing = dir
	var next := tile + dir
	if not grid.is_walkable(next):
		sprite.play("idle_%s" % _dir_name(dir))
		return false
	tile = next
	moving = true
	sprite.play("walk_%s" % _dir_name(dir))
	var tw := create_tween()
	tw.tween_property(self, "position", TileGrid.tile_to_world(next), STEP_TIME)
	tw.finished.connect(_on_step_done)
	return true

func _on_step_done() -> void:
	moving = false
	sprite.play("idle_%s" % _dir_name(facing))
	stepped.emit(tile)

static func _dir_name(d: Vector2i) -> String:
	if d == Vector2i.LEFT: return "left"
	if d == Vector2i.RIGHT: return "right"
	if d == Vector2i.UP: return "up"
	return "down"
