extends RefCounted
## Checks that a restart produced a genuinely fresh night. The expected values
## are written out by hand (start spot, 36 health, 3 teas, level 1 everywhere)
## rather than read back from the game's own constants, so if a reset step
## breaks or a starting value changes, these checks fail.

const START_POS := Vector2(320, 250)
const START_HP := 36
const START_TEA := 3

## Returns a list of failure messages; empty means the restart was correct.
static func fresh_night_failures(tree: SceneTree) -> Array:
	var f := []
	var st = Game.stats
	var room := tree.current_scene
	if room == null or room.name != "Dorm":
		f.append("restart did not return to the dorm (%s)" % [room.name if room else "none"])
		return f
	if room.player.position.distance_to(START_POS) > 0.5:
		f.append("player starts at %s, expected %s" % [room.player.position, START_POS])
	if st.hp != START_HP or st.max_hp != START_HP:
		f.append("health %d/%d, expected %d/%d" % [st.hp, st.max_hp, START_HP, START_HP])
	if st.item_count("tea") != START_TEA:
		f.append("tea %d, expected %d" % [st.item_count("tea"), START_TEA])
	if st.has_item("student_id"):
		f.append("student ID still in the satchel")
	for id in ["intelligence", "charisma", "strength", "speed"]:
		if st.level(id) != 1 or st.xp(id) != 0:
			f.append("%s is level %d (%d xp), expected level 1" % [id, st.level(id), st.xp(id)])
	if st.society_trust != 0 or st.journalism_trust != 0 or st.suspicion != 0:
		f.append("standing not reset (%d, %d, %d)" % [st.society_trust, st.journalism_trust, st.suspicion])
	for flag in ["boss_defeated", "got_student_id", "society_choice", "society_q1", "class_seen", "laptop_replied"]:
		if Game.flags.has(flag):
			f.append("story flag '%s' survived the restart" % flag)
	if Game.day != 1:
		f.append("day %d, expected 1" % Game.day)
	if Game.hud_objective.text != "Objective: Investigate the east wing hallway":
		f.append("objective reads '%s'" % Game.hud_objective.text)
	if Game.ended or Game.end_screen.visible:
		f.append("end state still active")
	# no duplicated UI: Game owns exactly one of each layer
	var end_screens := 0
	for c in Game.get_children():
		if c.get_script() == Game.end_screen.get_script():
			end_screens += 1
	if end_screens != 1:
		f.append("%d end screens exist" % end_screens)
	if Game.notice_box.get_child_count() > 1:
		f.append("%d old notices left on screen" % Game.notice_box.get_child_count())
	return f
