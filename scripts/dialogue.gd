extends CanvasLayer
## Bottom-of-screen dialogue box with typewriter text and optional choices.
## A choice can be a String, or a Dictionary {"text": String, "disabled": bool}
## for options locked behind an attribute requirement.

signal advanced
signal choice_made(index: int)
signal line_shown(speaker: String, text: String)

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
	var sb: StyleBoxFlat = Game.theme.get_stylebox("panel", "PanelContainer").duplicate()
	sb.bg_color = Color(0.06, 0.035, 0.05, 0.97)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 7
	sb.content_margin_bottom = 9
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(16, 262)
	panel.custom_minimum_size = Vector2(608, 90)
	panel.size = Vector2(608, 90)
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
	text_label.custom_minimum_size = Vector2(584, 40)
	vb.add_child(text_label)

	arrow = Label.new()
	arrow.text = "▼"
	arrow.add_theme_color_override("font_color", Game.C_BRASS)
	arrow.position = Vector2(602, 334)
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
		var opt = options[i]
		if opt is Dictionary:
			b.text = str(opt.get("text", ""))
			b.disabled = bool(opt.get("disabled", false))
		else:
			b.text = str(opt)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(280, 0)
		var idx := i
		b.pressed.connect(func(): choice_made.emit(idx))
		b.focus_entered.connect(func(): Game.sfx("blip", -6.0))
		choice_box.add_child(b)
		buttons.append(b)
	await get_tree().process_frame
	choice_box.position = Vector2(624 - choice_box.size.x, panel.position.y - 4 - choice_box.size.y)
	choosing = true
	var first_enabled := 0
	for i in buttons.size():
		if not buttons[i].disabled:
			first_enabled = i
			break
	if buttons.size() > 0:
		buttons[first_enabled].grab_focus()
	var picked: int
	if Game.auto_advance:
		await get_tree().process_frame
		picked = Game.test_choice if Game.test_choice >= 0 and Game.test_choice < buttons.size() and not buttons[Game.test_choice].disabled else first_enabled
	else:
		picked = await choice_made
	choosing = false
	Game.sfx("select")
	for c in choice_box.get_children():
		c.queue_free()
	visible = false
	return picked


func _type(text: String, speaker: String) -> void:
	line_shown.emit(speaker, text)
	name_label.text = speaker
	name_label.visible = speaker != ""
	text_label.text = text
	text_label.visible_characters = 0
	arrow.visible = false
	# grow upwards if a line needs more room, so text never spills off-screen
	panel.size = Vector2(608, 90)
	await get_tree().process_frame
	panel.size.y = maxf(90.0, panel.get_combined_minimum_size().y)
	panel.position.y = 352.0 - panel.size.y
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
