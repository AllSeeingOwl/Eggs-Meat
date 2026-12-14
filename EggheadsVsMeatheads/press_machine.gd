extends Node3D
## The Steam-Powered Press: the Egghead objective of the Printing level.
##
## Each pamphlet is a short word cast as giant letter blocks. Eggheads push the
## blocks into the CHASE (the iron bed); each correct block snaps into its slot.
## The chase rejects, with a shove and a lesson:
##   * a KERN block whose overhang hasn't been notched at the SAW yet;
##   * a lone LIGATURE half (too fragile: fuse both halves on the ANVIL first).
## When every slot is set, the player types a printing term at the LEVER, the
## platen slams down and the pamphlet is printed (score +1). The next word's
## blocks are then cast into the type case.
##
## THE LUDDITE (Meathead) leaning on the GEARBOX for a moment jams the press:
## it can't print for a while and sprays ink that slows Eggheads down.

## Every pamphlet uses both lessons: one kern letter and one ligature pair.
const PAMPHLETS := [
	{"word": "FIAT", "kern": 3, "lig": [0, 1]}, # FI ligature, A-T kerning pair.
	{"word": "WAFT", "kern": 0, "lig": [2, 3]}, # W-A kerning pair, FT ligature.
	{"word": "FLAW", "kern": 3, "lig": [0, 1]}, # FL ligature, A-W kerning pair.
]
const SLOT_SPACING := 1.3

@export var press_terms: PackedStringArray = ["PLATEN", "TYMPAN", "FRISKET", "QUOIN", "COMPOSITOR", "MATRIX", "GUTENBERG"]
@export var jam_time: float = 8.0
@export var jam_lean_time: float = 1.0 ## Seconds the Meathead must lean on the gearbox.
@export var jam_grace: float = 6.0 ## After a jam clears, it can't be re-jammed for this long.
@export var type_case_min := Vector2(-14, -9) ## XZ box where new letter blocks are cast.
@export var type_case_max := Vector2(-7, -1)
@export var block_script: Script = preload("res://type_block.gd")
@export var ink_scene: PackedScene = preload("res://grease_spill.tscn")

var pamphlet_index: int = 0
var slots: Array = [] ## Per letter of the current word: the block set there, or null.
var jam_timer: float = 0.0
var jam_grace_timer: float = 0.0
var _lean: float = 0.0
var _platen_drop: float = 0.0
var _next_spawn: float = -1.0

@onready var chase_area: Area3D = $ChaseArea
@onready var gearbox_area: Area3D = $GearboxArea
@onready var platen: Node3D = $Platen
@onready var lever = $Lever
@onready var label: Label3D = $Label3D
@onready var _platen_rest_y: float = $Platen.position.y

func _ready() -> void:
	add_to_group("chase")
	add_to_group("objective")
	add_to_group("meathead_lure")
	add_to_group("hud_status")
	lever.press = self
	spawn_pamphlet(0)

func current() -> Dictionary:
	return PAMPHLETS[pamphlet_index]

func word() -> String:
	return current().word

func is_full() -> bool:
	return not slots.is_empty() and not slots.has(null)

func is_jammed() -> bool:
	return jam_timer > 0.0

func slot_position(i: int) -> Vector3:
	var n: int = slots.size()
	return chase_area.global_position + Vector3(0, 0.6, (i - (n - 1) / 2.0) * SLOT_SPACING)

## Cast the blocks for pamphlet `index` into the type case.
func spawn_pamphlet(index: int) -> void:
	pamphlet_index = index % PAMPHLETS.size()
	var p := current()
	var w: String = p.word
	slots = []
	slots.resize(w.length())
	slots.fill(null)
	for i in w.length():
		var b := RigidBody3D.new()
		b.set_script(block_script)
		var lig_id := ""
		if p.lig.has(i):
			lig_id = w[p.lig[0]] + w[p.lig[1]]
		b.setup(w[i], [i], i == p.kern, lig_id)
		b.name = "Type_%s_%d" % [w[i], i]
		get_parent().add_child.call_deferred(b)
		b.position = Vector3(
			randf_range(type_case_min.x, type_case_max.x), 0.7,
			lerpf(type_case_min.y, type_case_max.y, (i + randf_range(0.1, 0.9)) / w.length()))

func _physics_process(delta: float) -> void:
	_check_chase()
	_update_jam(delta)
	_platen_drop = maxf(0.0, _platen_drop - delta * 1.5)
	platen.position.y = _platen_rest_y - 2.2 * sin(_platen_drop * PI)
	if _next_spawn > 0.0:
		_next_spawn -= delta
		if _next_spawn <= 0.0:
			_next_spawn = -1.0
			spawn_pamphlet(pamphlet_index + 1)
	label.text = "THE CHASE\n" + slot_text() + ("\nJAMMED %ds" % ceili(jam_timer) if is_jammed() else "")

## "F I _ _" for the HUD and the label above the bed.
func slot_text() -> String:
	var parts := []
	for i in slots.size():
		parts.append(word()[i] if slots[i] != null else "_")
	return " ".join(parts)

func hud_status() -> String:
	var p := current()
	var w: String = p.word
	var s := "PAMPHLET \"%s\"   chase: %s   (kern the %s, fuse %s+%s)" % [
		w, slot_text(), w[p.kern], w[p.lig[0]], w[p.lig[1]]]
	if is_jammed():
		s += "   PRESS JAMMED %ds!" % ceili(jam_timer)
	return s

func _check_chase() -> void:
	for b in chase_area.get_overlapping_bodies():
		if not b.is_in_group("type_block") or b.is_set:
			continue
		if b.needs_mortise():
			_reject(b, "KERN COLLISION! The %s's overhang hits its neighbour.\nPush it through the SAW to notch it first." % b.letters)
		elif b.is_ligature_half():
			_reject(b, "TOO FRAGILE! A lone %s would snap under the press.\nFuse %s+%s into a LIGATURE on the ANVIL." % [b.letters, b.lig_id[0], b.lig_id[1]])
		else:
			_set_block(b)

func _set_block(b: Node3D) -> void:
	var free := true
	for i in b.indices:
		if i >= slots.size() or slots[i] != null:
			free = false
	if not free:
		_reject(b, "")
		return
	var pos := Vector3.ZERO
	for i in b.indices:
		slots[i] = b
		pos += slot_position(i)
	b.set_in_chase(pos / b.indices.size())
	SoundFX.play_sfx("key", 0.0, 0.0)
	if is_full():
		var game = get_tree().get_first_node_in_group("game")
		if game:
			game.flash("The chase is full! Type at the PRESS lever to print \"%s\"." % word())

func _reject(b: Node3D, message: String) -> void:
	var away: Vector3 = b.global_position - chase_area.global_position
	away.y = 0
	away.x = minf(away.x, -1.5) # Always back out of the open (west) side.
	b.linear_velocity = Vector3.ZERO
	b.apply_central_impulse((away.normalized() * 7.0 + Vector3(0, 3, 0)) * b.mass)
	if b.reject_cooldown <= 0.0:
		b.reject_cooldown = 1.5
		var game = get_tree().get_first_node_in_group("game")
		if game:
			game.juice("reject", 0.1)
			if message != "":
				game.flash(message, 3.5)

## Called by the lever once the player types the press term.
func print_pamphlet(term: String) -> void:
	if not is_full():
		return
	var printed := word()
	for b in slots:
		if is_instance_valid(b) and b.is_inside_tree():
			b.queue_free()
	slots.fill(null)
	_platen_drop = 1.0
	var game = get_tree().get_first_node_in_group("game")
	if game:
		game.juice("press", 0.4)
		game.add_score(term, "%s! The \"%s\" pamphlet rolls off the press" % [term, printed])
		if game.round_active:
			_next_spawn = 1.2

## Fuse two ligature halves (called by the anvil) into one heavier block.
func fuse(a: Node3D, b: Node3D, at: Vector3) -> Node3D:
	var first: Node3D = a if a.indices[0] < b.indices[0] else b
	var second: Node3D = b if first == a else a
	var fused := RigidBody3D.new()
	fused.set_script(block_script)
	fused.setup(first.letters + second.letters, [first.indices[0], second.indices[0]], false, first.lig_id, true)
	fused.name = "Ligature_" + first.lig_id
	a.queue_free()
	b.queue_free()
	get_parent().add_child(fused)
	fused.global_position = at + Vector3(0, 0.7, 0)
	return fused

# --- The Luddite's sabotage -----------------------------------------------------

func _update_jam(delta: float) -> void:
	if is_jammed():
		jam_timer = maxf(0.0, jam_timer - delta)
		if jam_timer <= 0.0:
			jam_grace_timer = jam_grace
		return
	jam_grace_timer = maxf(0.0, jam_grace_timer - delta)
	var leaning := false
	for b in gearbox_area.get_overlapping_bodies():
		if b.is_in_group("meathead"):
			leaning = true
	_lean = _lean + delta if leaning else 0.0
	if _lean >= jam_lean_time and jam_grace_timer <= 0.0:
		jam()

func jam() -> void:
	_lean = 0.0
	jam_timer = jam_time
	var ink := ink_scene.instantiate()
	ink.is_ink = true
	get_parent().add_child(ink)
	ink.global_position = Vector3(lever.global_position.x - 2.0, 0.05, lever.global_position.z - 1.0)
	var game = get_tree().get_first_node_in_group("game")
	if game:
		game.juice("jam", 0.35)
		game.add_heat(2, "WRENCH IN THE WORKS! The Luddite jammed the press - ink everywhere!")

# --- Interfaces for blocks / bots / the Meathead AI ------------------------------

func holds_block(b: Node3D) -> bool:
	return b.is_set

## Aim each block at the front (west edge) of its own slot.
func block_target(b: Node3D = null) -> Vector3:
	if b == null or b.indices.is_empty() or slots.is_empty():
		return chase_area.global_position
	var z := 0.0
	for i in b.indices:
		z += slot_position(mini(i, slots.size() - 1)).z
	return Vector3(chase_area.global_position.x, 0, z / b.indices.size())

func wants_meathead() -> bool:
	return not is_jammed() and jam_grace_timer <= 0.0 and slots.count(null) <= slots.size() - 2

func lure_position() -> Vector3:
	return gearbox_area.global_position
