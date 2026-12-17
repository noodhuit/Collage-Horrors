class_name DoubleAgentMetrics
extends RefCounted
## Journalism / Society trust and suspicion. All clamped to 0..100.

const MIN_VALUE := 0
const MAX_VALUE := 100

signal changed

var journalism_trust := 0
var society_trust := 0
var suspicion_level := 0

func add_journalism_trust(d: int) -> void:
	journalism_trust = clampi(journalism_trust + d, MIN_VALUE, MAX_VALUE)
	changed.emit()

func add_society_trust(d: int) -> void:
	society_trust = clampi(society_trust + d, MIN_VALUE, MAX_VALUE)
	changed.emit()

func add_suspicion(d: int) -> void:
	suspicion_level = clampi(suspicion_level + d, MIN_VALUE, MAX_VALUE)
	changed.emit()
