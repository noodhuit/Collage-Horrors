extends Node
## Autoload "Session": all run state in one place (future save/load root).

var stats := PlayerStats.new()
var metrics := DoubleAgentMetrics.new()
var clock := GameClock.new()

func _ready() -> void:
	reset()

func reset() -> void:
	stats = PlayerStats.new()
	metrics = DoubleAgentMetrics.new()
	clock = GameClock.new()
	# Placeholder clash from the design doc: society meeting vs. a journalism lead.
	clock.schedule("society_meeting", 1, 17)
