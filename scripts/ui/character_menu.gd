extends CanvasLayer
## "Student Record": the RPG character screen. Shows the four attributes
## with level, experience bar and what each one does, plus health,
## standing with the two factions and the satchel. Open with C / Tab / I.

const HealthBar := preload("res://scripts/ui/health_bar.gd")

var root: Control
var day_label: Label
var rows := {}           # attribute id -> {level, bar, xp, effect}
var health  # health_bar.gd
var society_bar: ProgressBar
var society_word: Label
var journalism_bar: ProgressBar
var journalism_word: Label
var suspicion_word: Label
var items_box: VBoxContainer
var item_desc: Label
var is_open := false


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	Game.stats.attribute_changed.connect(func(_a, _b, _c): _refresh())
	Game.stats.inventory_changed.connect(_refresh)
	Game.stats.standing_changed.connect(_refresh)
	Game.stats.hp_changed.connect(func(_h, _m): _refresh())


func open() -> void:
	if is_open:
		return
	is_open = true
	Game.busy = true
	Game.sfx("select")
	_refresh()
	visible = true
	var first := items_box.get_child(0) if items_box.get_child_count() > 0 else null
	if first is Button:
		first.grab_focus()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	Game.sfx("select", -6.0)
	await get_tree().process_frame
	Game.busy = false


func _unhandled_input(event: InputEvent) -> void:
	if is_open:
		if event.is_action_pressed("character_menu") or event.is_action_pressed("cancel"):
			get_viewport().set_input_as_handled()
			close()
	elif event.is_action_pressed("character_menu"):
		get_viewport().set_input_as_handled()
		Game.open_character_menu()


# ---------------------------------------------------------------- building
func _label(text: String, color := Game.C_PARCH) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	return l


func _section(title: String) -> Label:
	var l := _label(title, Game.C_BRASS)
	return l


func _build() -> void:
	root = Control.new()
	root.theme = Game.theme
	root.size = Vector2(640, 360)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.size = Vector2(640, 360)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(12, 6)
	panel.size = Vector2(616, 348)
	panel.custom_minimum_size = Vector2(616, 348)
	root.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	panel.add_child(outer)

	var head := HBoxContainer.new()
	outer.add_child(head)
	var title := Label.new()
	title.text = "Student Record"
	title.add_theme_font_override("font", Game.title_font)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("e2c890"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	day_label = _label("", Color("a08a6a"))
	day_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(day_label)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	outer.add_child(cols)

	# left: attributes
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(350, 0)
	left.add_theme_constant_override("separation", 2)
	cols.add_child(left)
	for id in Game.stats.ATTRIBUTE_ORDER:
		left.add_child(_attribute_row(id))

	# right: health, standing, satchel
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(232, 0)
	right.add_theme_constant_override("separation", 3)
	cols.add_child(right)
	health = HealthBar.new("Health", 0.0)
	right.add_child(health)
	right.add_child(HSeparator.new())
	right.add_child(_section("Standing"))
	var s := _standing_row("The Society")
	society_bar = s[0]
	society_word = s[1]
	right.add_child(s[2])
	var j := _standing_row("Journalism Club")
	journalism_bar = j[0]
	journalism_word = j[1]
	right.add_child(j[2])
	var sus := HBoxContainer.new()
	var sl := _label("Suspicion")
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sus.add_child(sl)
	suspicion_word = _label("", Color("d88f8f"))
	sus.add_child(suspicion_word)
	right.add_child(sus)
	right.add_child(HSeparator.new())
	right.add_child(_section("Satchel"))
	items_box = VBoxContainer.new()
	items_box.add_theme_constant_override("separation", 2)
	right.add_child(items_box)
	item_desc = _label("", Color("b8a88a"))
	item_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_desc.custom_minimum_size = Vector2(232, 0)
	right.add_child(item_desc)



func _attribute_row(id: String) -> Control:
	var info: Dictionary = Game.stats.ATTRIBUTES[id]
	var box := PanelContainer.new()
	var sb: StyleBoxFlat = Game._box(Color(0.12, 0.07, 0.08, 0.9), Color("4a3020"), 1)
	sb.set_content_margin_all(3)
	sb.content_margin_left = 5
	box.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	box.add_child(h)
	var icon := TextureRect.new()
	icon.texture = load(info.icon)
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var name_l := _label(info.name, info.color)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)
	var lvl := _label("")
	top.add_child(lvl)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	var fill: StyleBoxFlat = Game.theme.get_stylebox("fill", "ProgressBar").duplicate()
	fill.bg_color = info.color.darkened(0.15)
	fill.border_color = fill.bg_color
	bar.add_theme_stylebox_override("fill", fill)
	v.add_child(bar)
	var effect := _label("", Color("b8a88a"))
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.custom_minimum_size = Vector2(300, 0)
	effect.add_theme_constant_override("line_spacing", -3)
	v.add_child(effect)
	rows[id] = {"level": lvl, "bar": bar, "effect": effect}
	return box


func _standing_row(title: String) -> Array:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var top := HBoxContainer.new()
	v.add_child(top)
	var l := _label(title)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	var word := _label("", Game.C_BRASS)
	top.add_child(word)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = -5
	bar.max_value = 5
	bar.custom_minimum_size = Vector2(0, 6)
	var fill: StyleBoxFlat = Game.theme.get_stylebox("fill", "ProgressBar").duplicate()
	fill.bg_color = Color("a0303c")
	fill.border_color = fill.bg_color
	bar.add_theme_stylebox_override("fill", fill)
	v.add_child(bar)
	return [bar, word, v]


# ---------------------------------------------------------------- refresh
func _refresh() -> void:
	if root == null:
		return
	var st = Game.stats
	day_label.text = "Day %d of term     C  to close" % Game.day
	for id in st.ATTRIBUTE_ORDER:
		var r: Dictionary = rows[id]
		var lvl: int = st.level(id)
		if lvl >= st.MAX_LEVEL:
			r.level.text = "Level %d  (max)" % lvl
			r.bar.max_value = 1
			r.bar.value = 1
		else:
			r.level.text = "Level %d   %d / %d" % [lvl, st.xp(id), st.xp_needed(lvl)]
			r.bar.max_value = st.xp_needed(lvl)
			r.bar.value = st.xp(id)
		r.effect.text = st.effect_text(id)
	health.set_values(st.hp, st.max_hp)
	society_bar.value = st.society_trust
	society_word.text = st.standing_word(st.society_trust)
	journalism_bar.value = st.journalism_trust
	journalism_word.text = st.standing_word(st.journalism_trust)
	suspicion_word.text = st.suspicion_word(st.suspicion)
	_refresh_items()


func _refresh_items() -> void:
	for c in items_box.get_children():
		items_box.remove_child(c)
		c.queue_free()
	var st = Game.stats
	if st.inventory.is_empty():
		items_box.add_child(_label("Empty, apart from lecture notes.", Color("8a7a6a")))
		item_desc.text = ""
		return
	for id in st.inventory.keys():
		var b := Button.new()
		var count: int = st.item_count(id)
		b.text = st.item_name(id) + ("  x%d" % count if count > 1 else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sb: StyleBoxFlat = Game._box(Color("2a1218"), Color("6e4a2a"), 1)
		sb.set_content_margin_all(2)
		b.add_theme_stylebox_override("normal", sb)
		var item_id: String = id
		b.focus_entered.connect(func(): _describe(item_id))
		b.mouse_entered.connect(func(): _describe(item_id))
		b.pressed.connect(func(): _use(item_id))
		items_box.add_child(b)
	_describe(st.inventory.keys()[0])


func _describe(id: String) -> void:
	var data: Dictionary = Game.stats.ITEMS.get(id, {})
	var hint := "  (press to use)" if data.has("heal") else ""
	item_desc.text = str(data.get("desc", "")) + hint


func _use(id: String) -> void:
	var msg: String = Game.stats.use_item(id)
	if msg == "":
		item_desc.text = "You can't use that here."
		return
	Game.sfx("heal")
	item_desc.text = msg
	Game.notice(msg)
