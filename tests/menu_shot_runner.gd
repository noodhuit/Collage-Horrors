extends Node
func _ready() -> void:
	Game.auto_advance = true
	Game.new_game()
	Game.flags["intro"] = true
	Game.change_room(Game.DORM, "start")
	await get_tree().create_timer(1.5).timeout
	Game.stats.grant_xp("charisma", 4)
	Game.stats.add_item("student_id")
	Game.stats.change_standing("society", 2)
	await get_tree().create_timer(3.5).timeout
	Game.open_character_menu()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/record.png")
	get_tree().quit()
