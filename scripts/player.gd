extends CharacterBody2D
## Top-down player. Origin is at the character's feet.

const SPEED := 92.0

var sprite: AnimatedSprite2D
var facing := "down"
var room: Node  # the room.gd instance this player walks in


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 8)
	col.shape = shape
	col.position = Vector2(0, -4)
	add_child(col)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = Game.player_frames()
	sprite.offset = Vector2(0, -30)
	add_child(sprite)
	# soft contact shadow
	var sh := Sprite2D.new()
	sh.texture = load("res://assets/props/light.png")
	sh.modulate = Color(0, 0, 0, 0.55)
	sh.scale = Vector2(0.22, 0.07)
	sh.show_behind_parent = true
	add_child(sh)
	sprite.play("idle_down")


func face(dir: String) -> void:
	facing = dir
	sprite.play("idle_" + dir)


func facing_vector() -> Vector2:
	match facing:
		"up": return Vector2.UP
		"left": return Vector2.LEFT
		"right": return Vector2.RIGHT
	return Vector2.DOWN


func _physics_process(_delta: float) -> void:
	if Game.busy:
		velocity = Vector2.ZERO
		_animate(Vector2.ZERO)
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = v * SPEED
	move_and_slide()
	_animate(v)


func _animate(v: Vector2) -> void:
	if v.length() > 0.1:
		if absf(v.x) > absf(v.y):
			facing = "right" if v.x > 0 else "left"
		else:
			facing = "down" if v.y > 0 else "up"
		sprite.play("walk_" + facing)
	else:
		sprite.play("idle_" + facing)


func _unhandled_input(event: InputEvent) -> void:
	if Game.busy or room == null:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		room.try_interact()
