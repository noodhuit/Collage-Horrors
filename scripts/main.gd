extends Node
## Entry point. Registers input, tells the state manager where to mount states, starts on the title.

func _ready() -> void:
	InputSetup.register()
	States.host = self
	States.change_state(States.Id.TITLE)

func _unhandled_input(event: InputEvent) -> void:
	# Debug nudges for the double-agent metrics (remove once dialogue drives them).
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1: Session.metrics.add_journalism_trust(10)
			KEY_F2: Session.metrics.add_society_trust(10)
			KEY_F3: Session.metrics.add_suspicion(10)
