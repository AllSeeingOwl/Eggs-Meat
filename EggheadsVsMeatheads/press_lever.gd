extends TypingStation
## The press lever: once the chase is full, stand here and type the printing
## term shown to bring the platen down and print the pamphlet.

var press: Node3D ## Set by press_machine.gd.

func _ready() -> void:
	super._ready()
	add_to_group("objective")

func can_activate() -> bool:
	var game = get_tree().get_first_node_in_group("game")
	if game and not game.round_active:
		return false
	return press != null and press.is_full() and not press.is_jammed()

func choose_phrase() -> String:
	return press.press_terms[randi() % press.press_terms.size()]

func idle_text() -> String:
	if press == null:
		return ""
	if press.is_jammed():
		return "THE PRESS\nJAMMED! (%ds)" % ceili(press.jam_timer)
	if press.is_full():
		return "THE PRESS\nready - step on & type!"
	return "THE PRESS\nfill the chase first"

func on_success() -> void:
	press.print_pamphlet(target_phrase)
