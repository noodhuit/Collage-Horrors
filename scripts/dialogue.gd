extends CanvasLayer
## Bottom-of-screen dialogue box with typewriter text and optional choices.

signal advanced
signal choice_made(index: int)

var panel: PanelContainer
var name_label: Label
var text_label: RichTextLabel
var arrow: Label
var choice_box: VBoxContainer
var typing := false
var waiting := false
var choosing := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = Game.theme
	root.size = Vector2(640, 360)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	panel = PanelContainer.new()
	panel.position = Vector2(16, 266)
	panel.custom_minimum_size = Vector2(608, 86)
	panel.size = Vector2(608, 86)
	root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)
	name_label = Label.new()
	name_label.add_theme_color_override("font_color", Game.C_BRASS)
	vb.add_child(name_label)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.custom_minimum_size = Vector2(590, 40)
	vb.add_child(text_label)

	arrow = Label.new()
	arrow.text = "▼"
	arrow.add_theme_color_override("font_color", Game.C_BRASS)
	arrow.position = Vector2(604, 334)
	root.add_child(arrow)

	choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 3)
	root.add_child(choice_box)
	visible = false


func _process(_delta: float) -> void:
	if arrow.visible:
		arrow.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)


func show_lines(lines: Array, speaker := "") -> void:
	visible = true
	for line in lines:
		await _type(str(line), speaker)
		await _wait_advance()
	visible = false


func ask(text: String, options: Array, speaker := "") -> int:
	visible = true
	await _type(text, speaker)
	for c in choice_box.get_children():
		c.queue_free()
	var buttons: Array[Button] = []
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(240, 0)
		var idx := i
		b.pressed.connect(func(): choice_made.emit(idx))
		b.focus_entered.connect(func(): Game.sfx("blip", -6.0))
		choice_box.add_child(b)
		buttons.append(b)
	await get_tree().process_frame
	choice_box.position = Vector2(624 - choice_box.size.x, 262 - choice_box.size.y)
	choosing = true
	if buttons.size() > 0:
		buttons[0].grab_focus()
	var picked: int
	if Game.auto_advance:
		await get_tree().process_frame
		picked = 0
	else:
		picked = await choice_made
	choosing = false
	Game.sfx("select")
	for c in choice_box.get_children():
		c.queue_free()
	visible = false
	return picked


func _type(text: String, speaker: String) -> void:
	name_label.text = speaker
	name_label.visible = speaker != ""
	text_label.text = text
	text_label.visible_characters = 0
	arrow.visible = false
	typing = true
	var total := text_label.get_total_character_count()
	var n := 0
	while n < total and typing:
		n += 1
		text_label.visible_characters = n
		if n % 3 == 0:
			Game.sfx("blip", -10.0)
		await get_tree().create_timer(0.016).timeout
	text_label.visible_characters = -1
	typing = false


func _wait_advance() -> void:
	if Game.auto_advance:
		await get_tree().process_frame
		return
	waiting = true
	arrow.visible = true
	await advanced
	arrow.visible = false
	waiting = false


func _input(event: InputEvent) -> void:
	if not visible or choosing:
		return
	var pressed: bool = event.is_action_pressed("interact") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if typing:
		typing = false
	elif waiting:
		advanced.emit()
