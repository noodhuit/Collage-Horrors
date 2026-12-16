extends CharacterBody2D
## A college student who stands or walks a short patrol in a room.
## Shares the player's animation set-up (Game.character_frames) and the
## room's interaction prompt (room.add_npc), so there is one character
## system and one dialogue system for everyone.

var prefix := ""            # sprite strips: assets/sprites/<prefix>_<dir>.png
var patrol: Array = []      # points to walk between; fewer than 2 = stand still
var speed := 38.0
var pause_time := 2.0
var idle_facing := "down"   # direction to face when standing still
var talking := false        # set by the room while a conversation runs

var sprite: AnimatedSprite2D
var facing := "down"
var _target := 0
var _wait := 0.0


func setup(p_prefix: String, pos: Vector2, p_patrol := [], p_facing := "down") -> Node2D:
	prefix = p_prefix
	position = pos
	patrol = p_patrol
	idle_facing = p_facing
	facing = p_facing
	return self


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 8)
	col.shape = shape
	col.position = Vector2(0, -4)
	add_child(col)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = Game.character_frames(prefix)
	sprite.offset = Vector2(0, -30)
	add_child(sprite)
	var sh := Sprite2D.new()
	sh.texture = load("res://assets/props/light.png")
	sh.modulate = Color(0, 0, 0, 0.55)
	sh.scale = Vector2(0.22, 0.07)
	sh.show_behind_parent = true
	add_child(sh)
	sprite.play("idle_" + facing)
	_wait = pause_time


func face_toward(pos: Vector2) -> void:
	var d := pos - position
	if absf(d.x) > absf(d.y):
		facing = "right" if d.x > 0 else "left"
	else:
		facing = "down" if d.y > 0 else "up"
	sprite.play("idle_" + facing)


func is_walking() -> bool:
	return sprite.animation.begins_with("walk_")


func _physics_process(delta: float) -> void:
	# stand still during any conversation, menu, transition or end screen
	if talking or Game.busy or patrol.size() < 2:
		velocity = Vector2.ZERO
		sprite.play("idle_" + facing)
		return
	if _wait > 0.0:
		_wait -= delta
		sprite.play("idle_" + facing)
		return
	var goal: Vector2 = patrol[_target]
	var to_goal := goal - position
	if to_goal.length() < 2.0:
		position = goal
		_target = (_target + 1) % patrol.size()
		_wait = pause_time
		facing = idle_facing
		sprite.play("idle_" + facing)
		return
	var before := position
	velocity = to_goal.normalized() * speed
	move_and_slide()
	if position.distance_to(before) < 0.05:
		# blocked (usually by the player): stand politely instead of moonwalking
		sprite.play("idle_" + facing)
		return
	if absf(to_goal.x) > absf(to_goal.y):
		facing = "right" if to_goal.x > 0 else "left"
	else:
		facing = "down" if to_goal.y > 0 else "up"
	sprite.play("walk_" + facing)
