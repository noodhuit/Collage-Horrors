extends VBoxContainer
## Shared health bar used by the battle screen and the exploration HUD,
## so both look like one UI system.

const C_GOOD := Color("5e9a5a")
const C_WARN := Color("d2aa5a")
const C_LOW := Color("c0303a")

var title_label: Label
var value_label: Label
var bar: ProgressBar
var show_numbers := true
var _tween: Tween


func _init(title := "Health", bar_width := 0.0) -> void:
	add_theme_constant_override("separation", 1)
	var row := HBoxContainer.new()
	add_child(row)
	title_label = Label.new()
	title_label.text = title
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_label)
	value_label = Label.new()
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(bar_width, 8)
	bar.max_value = 1
	bar.value = 1
	add_child(bar)


func _ready() -> void:
	var fill: StyleBoxFlat = get_theme_stylebox("fill", "ProgressBar").duplicate()
	bar.add_theme_stylebox_override("fill", fill)
	_recolor()


func set_values(current: int, maximum: int, animate := false) -> void:
	bar.max_value = maxi(1, maximum)
	value_label.text = "%d / %d" % [maxi(current, 0), maximum] if show_numbers else "? / ?"
	if _tween and _tween.is_valid():
		_tween.kill()
	if animate and is_inside_tree():
		_tween = create_tween()
		_tween.tween_property(bar, "value", float(current), 0.45)
		_tween.tween_callback(_recolor)
		await _tween.finished
	else:
		bar.value = current
		_recolor()


func _recolor() -> void:
	if not bar.has_theme_stylebox_override("fill"):
		return
	var ratio := bar.value / bar.max_value
	var c := C_GOOD
	if ratio <= 0.2:
		c = C_LOW
	elif ratio <= 0.5:
		c = C_WARN
	var sb: StyleBoxFlat = bar.get_theme_stylebox("fill")
	sb.bg_color = c
	sb.border_color = c
