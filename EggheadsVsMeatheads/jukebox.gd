extends Node3D
## The Victory Jukebox: shows how many records the Eggheads have played and
## bounces each time a new one goes on.

var _pulse: float = 0.0

@onready var label: Label3D = $Label3D
@onready var body: Node3D = $Body

func _ready() -> void:
	add_to_group("jukebox")

func pulse() -> void:
	_pulse = 1.0

func _process(delta: float) -> void:
	var game = get_tree().get_first_node_in_group("game")
	if game:
		label.text = "VICTORY JUKEBOX\n%d / %d records" % [game.score, game.goal]
	_pulse = maxf(0.0, _pulse - delta * 2.5)
	var s := 1.0 + 0.25 * _pulse
	body.scale = Vector3(s, s, s)
