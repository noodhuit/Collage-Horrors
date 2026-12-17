class_name GameClock
extends RefCounted
## Action-driven clock (no real-time ticking). Day runs WAKE_MINUTE..DAY_END_MINUTE.

enum Action { CLASS, INVESTIGATE, SLEEP }

const WAKE_MINUTE := 8 * 60
const DAY_END_MINUTE := 23 * 60
const COSTS := { Action.CLASS: 90, Action.INVESTIGATE: 60, Action.SLEEP: 0 }

signal time_changed
signal event_fired(event_id: String)
signal new_day_started(day: int)

var day := 1
var minute_of_day := WAKE_MINUTE
var _events: Array[Dictionary] = []

func is_day_over() -> bool:
	return minute_of_day >= DAY_END_MINUTE

func time_string() -> String:
	return "%02d:%02d" % [minute_of_day / 60, minute_of_day % 60]

func schedule(id: String, on_day: int, hour: int, minute: int = 0) -> void:
	_events.append({"id": id, "day": on_day, "minute": hour * 60 + minute, "fired": false})

func can_perform(action: Action) -> bool:
	return action == Action.SLEEP or minute_of_day + COSTS[action] <= DAY_END_MINUTE

func perform(action: Action) -> bool:
	if not can_perform(action):
		return false
	if action == Action.SLEEP:
		day += 1
		minute_of_day = WAKE_MINUTE
		new_day_started.emit(day)
	else:
		_advance(COSTS[action])
	time_changed.emit()
	return true

func _advance(minutes: int) -> void:
	var from := minute_of_day
	minute_of_day = mini(minute_of_day + minutes, DAY_END_MINUTE)
	for e in _events:
		if not e.fired and e.day == day and e.minute > from and e.minute <= minute_of_day:
			e.fired = true
			event_fired.emit(e.id)
