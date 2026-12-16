extends Node
## NPC test: Wren (Journalism Club) and Teddy (Cricket Team).
## Run: godot --headless res://tests/npc_test.tscn   (exit code 0 = pass)

func _ready() -> void:
	var r := Node.new()
	r.set_script(load("res://tests/npc_test_runner.gd"))
	get_tree().root.add_child.call_deferred(r)
