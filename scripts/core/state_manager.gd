extends Node
## Autoload "States": registers states and switches between them with a short fade.

enum Id { TITLE, DORM, CLASSROOM, STEALTH_MISSION }

const STATE_SCRIPTS := {
	Id.TITLE: preload("res://scripts/states/title_screen_state.gd"),
	Id.DORM: preload("res://scripts/states/dorm_state.gd"),
	Id.CLASSROOM: preload("res://scripts/states/classroom_state.gd"),
	Id.STEALTH_MISSION: preload("res://scripts/states/stealth_mission_state.gd"),
}

signal state_changed(id: Id)

var host: Node                 ## Node that states are mounted under (set by main.gd).
var current: GameState
var current_id: Id = Id.TITLE
var fade_time := 0.15

var _busy := false
var _pending: Variant = null
var _fade_rect: ColorRect

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Palette.OUTLINE
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade_rect)

func is_busy() -> bool:
	return _busy

## Requests a switch. If one is in progress the latest request wins afterwards.
func change_state(id: Id) -> void:
	_pending = id
	if not _busy:
		_run_pending()

func _run_pending() -> void:
	_busy = true
	while _pending != null:
		var id: Id = _pending
		_pending = null
		await _fade(1.0)
		if current:
			current.exit()
			current.queue_free()
			current = null
		current = STATE_SCRIPTS[id].new()
		host.add_child(current)
		current_id = id
		current.enter()
		state_changed.emit(id)
		await _fade(0.0)
	_busy = false

func _fade(target_alpha: float) -> void:
	if fade_time <= 0.0:
		_fade_rect.modulate.a = target_alpha
		return
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", target_alpha, fade_time)
	await tw.finished
