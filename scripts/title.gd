extends Node2D
## Title screen.

var start_button: Button
var started := false


func _ready() -> void:
	Game.show_hud(false)
	Game.busy = true
	Game.play_music("ambient")
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/rooms/hallway.png")
	bg.centered = false
	bg.position = Vector2(-560, 0)
	bg.modulate = Color(0.35, 0.3, 0.4)
	add_child(bg)
	var boss := AnimatedSprite2D.new()
	boss.sprite_frames = Game.boss_frames()
	boss.position = Vector2(530, 300)
	boss.offset = Vector2(0, -32)
	boss.modulate = Color(0.7, 0.5, 0.55)
	boss.play("idle")
	add_child(boss)

	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.theme = Game.theme
	ui.size = Vector2(640, 360)
	layer.add_child(ui)

	var title := Label.new()
	title.text = "College Horrors"
	title.add_theme_font_override("font", Game.title_font)
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color("e2c890"))
	title.add_theme_color_override("font_outline_color", Color("2a0a10"))
	title.add_theme_constant_override("outline_size", 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 56)
	title.size = Vector2(640, 70)
	ui.add_child(title)

	var sub := Label.new()
	sub.text = "Act I: The Newcomer  ·  prototype"
	sub.add_theme_color_override("font_color", Color("b06070"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 132)
	sub.size = Vector2(640, 20)
	ui.add_child(sub)

	start_button = Button.new()
	start_button.text = "Begin your first night"
	start_button.position = Vector2(220, 200)
	start_button.custom_minimum_size = Vector2(200, 28)
	start_button.pressed.connect(_start)
	ui.add_child(start_button)

	var quit := Button.new()
	quit.text = "Quit"
	quit.position = Vector2(270, 236)
	quit.custom_minimum_size = Vector2(100, 24)
	quit.pressed.connect(func(): get_tree().quit())
	ui.add_child(quit)

	var hint := Label.new()
	hint.text = "WASD / Arrows  move      E  interact      C  Student Record"
	hint.add_theme_color_override("font_color", Color("8a7a6a"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 326)
	hint.size = Vector2(640, 20)
	ui.add_child(hint)

	start_button.grab_focus()


func _start() -> void:
	if started:
		return
	started = true
	Game.sfx("select")
	Game.new_game()
	Game.change_room(Game.DORM, "start")
