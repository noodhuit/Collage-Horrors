class_name PlayerStats
extends RefCounted

enum Skill { STRENGTH, STEALTH, CHARISMA }

const MIN_VALUE := 1
const MAX_VALUE := 10  # ASSUMPTION: tune after playtesting

signal changed

var strength := MIN_VALUE
var stealth := MIN_VALUE
var charisma := MIN_VALUE

func get_skill(skill: Skill) -> int:
	match skill:
		Skill.STRENGTH: return strength
		Skill.STEALTH: return stealth
		_: return charisma

func train(skill: Skill, amount: int = 1) -> void:
	var v := clampi(get_skill(skill) + amount, MIN_VALUE, MAX_VALUE)
	match skill:
		Skill.STRENGTH: strength = v
		Skill.STEALTH: stealth = v
		Skill.CHARISMA: charisma = v
	changed.emit()
