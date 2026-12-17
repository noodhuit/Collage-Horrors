extends Node
## The player's persistent game data: attributes, health, satchel and standing
## with the two factions. Lives under the Game autoload as Game.stats, so it
## survives every scene change, including battles.

signal hp_changed(hp: int, max_hp: int)
signal attribute_changed(id: String, levels_gained: int, xp_gained: int)
signal inventory_changed
signal standing_changed

const MAX_LEVEL := 10

const ATTRIBUTE_ORDER := ["intelligence", "charisma", "strength", "speed"]
const ATTRIBUTES := {
	"intelligence": {
		"name": "Intelligence",
		"desc": "Academic ability, problem-solving and knowledge.",
		"icon": "res://assets/ui/icon_intelligence.png",
		"color": Color("8fb0d8"),
	},
	"charisma": {
		"name": "Charisma",
		"desc": "Persuasion, social influence and how well words land.",
		"icon": "res://assets/ui/icon_charisma.png",
		"color": Color("d88fb0"),
	},
	"strength": {
		"name": "Strength",
		"desc": "Physical power, endurance and combat effectiveness.",
		"icon": "res://assets/ui/icon_strength.png",
		"color": Color("d8a46a"),
	},
	"speed": {
		"name": "Speed",
		"desc": "Movement, agility, reflexes and battle initiative.",
		"icon": "res://assets/ui/icon_speed.png",
		"color": Color("9ad08a"),
	},
}

const ITEMS := {
	"tea": {
		"name": "Chamomile Tea",
		"desc": "A warm flask from home. Restores 15 health.",
		"heal": 15,
	},
	"student_id": {
		"name": "Torn Student ID",
		"desc": "Issued 1962. The name is scratched out, but the photo is unmistakably you.",
	},
}

## Speed of the first boss. If your Speed is at least this, you act first.
const BOSS_SPEED := 2

var attributes := {}       # id -> {"level": int, "xp": int}
var hp := 36
var inventory := {}        # item id -> count
var society_trust := 0
var journalism_trust := 0
var suspicion := 0
var _claimed := {}         # reward source id -> true; stops repeat rewards

var max_hp: int:
	get:
		return 32 + 4 * level("strength")


func reset() -> void:
	attributes = {}
	for id in ATTRIBUTE_ORDER:
		attributes[id] = {"level": 1, "xp": 0}
	inventory = {"tea": 3}
	society_trust = 0
	journalism_trust = 0
	suspicion = 0
	_claimed = {}
	hp = max_hp
	hp_changed.emit(hp, max_hp)
	inventory_changed.emit()
	standing_changed.emit()
	for id in ATTRIBUTE_ORDER:
		attribute_changed.emit(id, 0, 0)


# ---------------------------------------------------------------- attributes
func level(id: String) -> int:
	return int(attributes.get(id, {"level": 1}).level)


func xp(id: String) -> int:
	return int(attributes.get(id, {"xp": 0}).xp)


## Experience needed to go from this level to the next.
func xp_needed(lvl: int) -> int:
	return 2 + lvl


func has_claimed(source: String) -> bool:
	return _claimed.has(source)


func claim(source: String) -> bool:
	if _claimed.has(source):
		return false
	_claimed[source] = true
	return true


## Adds experience to an attribute. A non-empty source id makes the reward
## one-time only. Returns the number of levels gained, or -1 if the reward
## was already claimed.
func grant_xp(id: String, amount: int, source := "") -> int:
	if source != "" and not claim(source):
		return -1
	var a: Dictionary = attributes[id]
	if int(a.level) >= MAX_LEVEL:
		return 0
	var before_max := max_hp
	a.xp = int(a.xp) + amount
	var gained := 0
	while int(a.level) < MAX_LEVEL and int(a.xp) >= xp_needed(int(a.level)):
		a.xp = int(a.xp) - xp_needed(int(a.level))
		a.level = int(a.level) + 1
		gained += 1
	if int(a.level) >= MAX_LEVEL:
		a.xp = 0
	if max_hp != before_max:
		hp += max_hp - before_max
		hp_changed.emit(hp, max_hp)
	attribute_changed.emit(id, gained, amount)
	return gained


# ---------------------------------------------------------------- gameplay effects
func walk_speed() -> float:
	return 84.0 + 6.0 * level("speed")


func detection_radius() -> float:
	return maxf(34.0, 78.0 - 7.0 * level("speed"))


func latin_power() -> int:
	return 5 + 3 * level("intelligence")


func strength_multiplier() -> float:
	return 1.0 + 0.25 * (level("strength") - 1)


func run_chance() -> float:
	return clampf(0.25 + 0.12 * level("speed"), 0.0, 0.95)


func acts_first() -> bool:
	return level("speed") >= BOSS_SPEED


## Charisma 3+ makes Sharp Retort lower the enemy's attack by two stages.
func retort_stages() -> int:
	return 2 if level("charisma") >= 3 else 1


func effect_text(id: String) -> String:
	match id:
		"intelligence":
			return "Recite Latin power %d. Scholarly answers open at level 3." % latin_power()
		"charisma":
			return "Persuasion options at level 2. Sharp Retort hits harder at 3."
		"strength":
			return "Textbook Bash deals %d%% damage. Maximum health %d." % [roundi(strength_multiplier() * 100), max_hp]
		"speed":
			var first := "You strike first." if acts_first() else "Reach level %d to strike first." % BOSS_SPEED
			return "Faster walking, harder to spot. " + first
	return ""


# ---------------------------------------------------------------- health
func set_hp(value: int) -> void:
	hp = clampi(value, 0, max_hp)
	hp_changed.emit(hp, max_hp)


func heal(amount: int) -> int:
	var before := hp
	set_hp(hp + amount)
	return hp - before


func damage(amount: int) -> void:
	set_hp(hp - amount)


func full_heal() -> void:
	set_hp(max_hp)


# ---------------------------------------------------------------- satchel
func item_count(id: String) -> int:
	return int(inventory.get(id, 0))


func has_item(id: String) -> bool:
	return item_count(id) > 0


func add_item(id: String, count := 1) -> void:
	inventory[id] = item_count(id) + count
	inventory_changed.emit()


func remove_item(id: String, count := 1) -> bool:
	if item_count(id) < count:
		return false
	inventory[id] = item_count(id) - count
	if int(inventory[id]) <= 0:
		inventory.erase(id)
	inventory_changed.emit()
	return true


func item_name(id: String) -> String:
	return str(ITEMS.get(id, {"name": id.capitalize()}).name)


## Uses a consumable. Returns a player-facing message, or "" if nothing happened.
func use_item(id: String) -> String:
	if not has_item(id):
		return ""
	var data: Dictionary = ITEMS.get(id, {})
	if data.has("heal"):
		if hp >= max_hp:
			return "You're already at full health."
		remove_item(id)
		var healed := heal(int(data.heal))
		return "You drink the %s and recover %d health." % [item_name(id).to_lower(), healed]
	return ""


# ---------------------------------------------------------------- standing
func change_standing(faction: String, delta: int) -> void:
	match faction:
		"society":
			society_trust = clampi(society_trust + delta, -5, 5)
		"journalism":
			journalism_trust = clampi(journalism_trust + delta, -5, 5)
		"suspicion":
			suspicion = clampi(suspicion + delta, 0, 5)
	standing_changed.emit()


static func standing_word(value: int) -> String:
	if value <= -3:
		return "Hostile"
	if value < 0:
		return "Wary"
	if value == 0:
		return "Neutral"
	if value < 3:
		return "Friendly"
	return "Trusted"


static func suspicion_word(value: int) -> String:
	match value:
		0: return "Unnoticed"
		1: return "Watched"
		2: return "Suspected"
	return "Marked"
