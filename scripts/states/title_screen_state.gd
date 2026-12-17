extends GameState
## Placeholder title. Real logo art plugs in later.

var _prompt: ColorRect
var _t := 0.0

func _ready() -> void:
	super._ready()
	var panel := ColorRect.new()
	panel.color = Palette.WALL_CREAM
	panel.position = Vector2(60, 40)
	panel.size = Vector2(200, 56)
	add_child(panel)
	var inner := ColorRect.new()
	inner.color = Palette.SHADOW
	inner.position = Vector2(62, 42)
	inner.size = Vector2(196, 52)
	add_child(inner)
	var title := Label.new()
	title.text = "COLLAGE HORRORS"
	title.position = Vector2(62, 56)
	title.size = Vector2(196, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Palette.WALL_CREAM)
	add_child(title)
	_prompt = ColorRect.new()
	_prompt.color = Palette.SUPERNATURAL
	_prompt.position = Vector2(110, 130)
	_prompt.size = Vector2(100, 6)
	add_child(_prompt)

func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	_prompt.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 3.0))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") or (event is InputEventMouseButton and event.pressed):
		States.change_state(States.Id.DORM)
	elif event.is_action_pressed("cancel"):
		get_tree().quit()

func hud_text() -> String:
	return "Press ENTER / SPACE / CLICK to start   -   ESC to quit"
