extends Node
## Lose-and-restart test. Plays into the real boss fight with low health,
## loses for real, checks the game-over screen, presses Play again and
## checks that every piece of the night was reset. Exit code 0 = pass.
## Run: godot --headless res://tests/restart_test.tscn

func _ready() -> void:
	var r := Node.new()
	r.set_script(load("res://tests/restart_test_runner.gd"))
	get_tree().root.add_child.call_deferred(r)
