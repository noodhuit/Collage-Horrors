extends CanvasLayer
## Win and game-over screens. One instance lives under the Game autoload and
## is shown or hidden; it is never re-created, so restarting can't duplicate it.

signal play_again_pressed
signal menu_pressed

var root: Control
var backdrop: ColorRect
var panel: PanelContainer
var panel_style: StyleBoxFlat
var portrait: TextureRect
var title_label: Label
var body_label: Label
var summary_label: Label
var play_again: Button
var menu_button: Button
var result := ""   # "", "win" or "lose"


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = Game.theme
	root.size = Vector2(640, 360)
	add_child(root)
	backdrop = ColorRect.new()
	backdrop.size = Vector2(640, 360)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP  # blocks clicks on anything underneath
	root.add_child(backdrop)

	panel = PanelContainer.new()
	panel_style = Game.theme.get_stylebox("panel", "PanelContainer").duplicate()
	panel_style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	panel.position = Vector2(80, 34)
	panel.custom_minimum_size = Vector2(480, 292)
	panel.size = Vector2(480, 292)
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	portrait = TextureRect.new()
	portrait.texture = load("res://assets/sprites/boss_portrait.png")
	portrait.custom_minimum_size = Vector2(64, 64)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(portrait)
	title_label = Label.new()
	title_label.add_theme_font_override("font", Game.title_font)
	title_label.add_theme_font_size_override("font_size", 48)
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title_label)

	body_label = Label.new()
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(452, 0)
	v.add_child(body_label)
	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.custom_minimum_size = Vector2(452, 0)
	summary_label.add_theme_color_override("font_color", Color("a08a6a"))
	v.add_child(summary_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	v.add_child(buttons)
	play_again = Button.new()
	play_again.text = "Play again"
	play_again.custom_minimum_size = Vector2(150, 28)
	play_again.pressed.connect(func(): play_again_pressed.emit())
	buttons.add_child(play_again)
	menu_button = Button.new()
	menu_button.text = "Main menu"
	menu_button.custom_minimum_size = Vector2(150, 28)
	menu_button.pressed.connect(func(): menu_pressed.emit())
	buttons.add_child(menu_button)
	visible = false


func show_win(body: String, summary: String) -> void:
	result = "win"
	backdrop.color = Color(0.03, 0.025, 0.02, 0.88)
	panel_style.border_color = Game.C_BRASS
	panel_style.bg_color = Color(0.09, 0.07, 0.05, 0.97)
	portrait.visible = false
	title_label.text = "Night Survived"
	title_label.add_theme_color_override("font_color", Color("e2c890"))
	body_label.text = body
	summary_label.text = summary
	_open()


func show_lose(body: String, summary: String) -> void:
	result = "lose"
	backdrop.color = Color(0.12, 0.0, 0.02, 0.9)
	panel_style.border_color = Color("c0303a")
	panel_style.bg_color = Color(0.1, 0.02, 0.03, 0.97)
	portrait.visible = true
	title_label.text = "You Were Taken"
	title_label.add_theme_color_override("font_color", Color("e05060"))
	body_label.text = body
	summary_label.text = summary
	_open()


func _open() -> void:
	visible = true
	root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.6)
	play_again.grab_focus()


func close() -> void:
	visible = false
	result = ""
