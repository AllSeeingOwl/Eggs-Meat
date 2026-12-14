extends TypingStation
## The LIGATURE anvil. Push both halves of a ligature (e.g. F and I) onto the
## hot anvil, then stand on it and type LIGATURE: they are cast as one block,
## heavier to push but strong enough for the press.

@export var phrase: String = "LIGATURE"

func _ready() -> void:
	super._ready()
	target_phrase = phrase
	add_to_group("anvil")
	add_to_group("objective")

## The two halves of one ligature that are both on the anvil, or [].
func ready_pair() -> Array:
	var halves := {}
	for b in trigger_area.get_overlapping_bodies():
		if b.is_in_group("type_block") and b.is_ligature_half():
			if halves.has(b.lig_id) and halves[b.lig_id] != b:
				return [halves[b.lig_id], b]
			halves[b.lig_id] = b
	return []

func can_activate() -> bool:
	var game = get_tree().get_first_node_in_group("game")
	if game and not game.round_active:
		return false
	return ready_pair().size() == 2

func choose_phrase() -> String:
	return phrase

func idle_text() -> String:
	if ready_pair().size() == 2:
		return "LIGATURE ANVIL\nboth halves here: step on & type!"
	for b in trigger_area.get_overlapping_bodies():
		if b.is_in_group("type_block") and b.is_ligature_half():
			return "LIGATURE ANVIL\n%s is here - bring its partner" % b.letters
	return "LIGATURE ANVIL\n(fuse fragile letter pairs)"

func on_success() -> void:
	var pair := ready_pair()
	var press := get_tree().get_first_node_in_group("chase")
	if pair.size() != 2 or press == null:
		return
	var fused: Node3D = press.fuse(pair[0], pair[1], global_position + Vector3(-1.8, 0, 0))
	var game = get_tree().get_first_node_in_group("game")
	if game:
		game.juice("fuse", 0.25)
		game.flash("%s cast as one block!\n%s" % [fused.letters, Levels.rosetta("LIGATURE")], 3.0)

func holds_block(b: Node3D) -> bool:
	return trigger_area.overlaps_body(b)

## The two halves aim for opposite sides of the anvil so they don't jam each other.
func block_target(b: Node3D = null) -> Vector3:
	if b == null or b.indices.is_empty():
		return global_position
	var first: bool = b.lig_id != "" and b.letters == b.lig_id[0]
	return global_position + Vector3(-1.2 if first else 1.2, 0, 0)
