extends Node
## Renders the Student Record and the battle move menu for a quick visual check.
func _ready() -> void:
	var r := Node.new()
	r.set_script(load("res://tests/menu_shot_runner.gd"))
	get_tree().root.add_child.call_deferred(r)
