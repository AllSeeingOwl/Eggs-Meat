extends Node3D
## The mortising SAW (Kerning). Push a KERN block (the one with the red spur)
## through here: after a moment on the blade it is notched, so its overhang
## can nestle against its neighbour and the chase will accept it.

@export var cut_time: float = 0.8

var _progress := {} ## block -> seconds on the blade

@onready var zone: Area3D = $Zone
@onready var blade: Node3D = $Blade
@onready var label: Label3D = $Label3D

func _ready() -> void:
	add_to_group("saw")
	add_to_group("objective")
	label.text = "MORTISING SAW\n(kern blocks here)"

func _physics_process(delta: float) -> void:
	blade.rotate_object_local(Vector3.UP, delta * 12.0)
	var seen := {}
	for b in zone.get_overlapping_bodies():
		if not b.is_in_group("type_block") or not b.needs_mortise():
			continue
		seen[b] = true
		_progress[b] = _progress.get(b, 0.0) + delta
		if _progress[b] >= cut_time:
			b.mortise()
			_progress.erase(b)
			var game = get_tree().get_first_node_in_group("game")
			if game:
				game.juice("saw", 0.1)
				game.flash("The %s is notched!\n%s" % [b.letters, Levels.rosetta("KERNING")], 3.0)
	for b in _progress.keys():
		if not seen.has(b):
			_progress.erase(b)

func holds_block(b: Node3D) -> bool:
	return zone.overlaps_body(b)

func block_target(_b: Node3D = null) -> Vector3:
	return global_position
