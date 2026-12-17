class_name GameState
extends Node2D
## Base class for every game state. Provides a temporary text HUD (top-left).

var _hud_label: Label

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud_label = Label.new()
	_hud_label.position = Vector2(4, 2)
	_hud_label.size = Vector2(312, 24)
	_hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_label.add_theme_font_size_override("font_size", 8)
	_hud_label.add_theme_color_override("font_color", Palette.WALL_CREAM)
	_hud_label.add_theme_color_override("font_outline_color", Palette.OUTLINE)
	_hud_label.add_theme_constant_override("outline_size", 3)
	layer.add_child(_hud_label)

func _process(_delta: float) -> void:
	_hud_label.text = hud_text()

## Called by the StateManager after the state is added to the tree.
func enter() -> void:
	pass

## Called by the StateManager just before the state is removed.
func exit() -> void:
	pass

func hud_text() -> String:
	return ""
