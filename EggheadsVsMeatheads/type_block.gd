extends RigidBody3D
## A giant piece of movable type for The Steam-Powered Press. Built entirely in
## code so one script covers every kind:
##   * plain letter: push it into the CHASE and it sets in its slot.
##   * KERN letter (red spur sticking out): its overhang collides with the
##     neighbouring letter, so the chase rejects it until it has been pushed
##     through the mortising SAW, which notches it ("kerning").
##   * LIGATURE half (purple, chained): too fragile on its own, so the chase
##     rejects it. Push both halves onto the ANVIL and type LIGATURE to cast
##     them as one heavier, unbreakable block that fills two slots.

const UNIT := 1.2 ## Width of one letter.
const GAP := 0.1

var letters: String = "A"
var indices: Array = [0] ## Which slots of the pamphlet word this block fills.
var needs_kern: bool = false
var mortised: bool = false
var lig_id: String = "" ## e.g. "FI" for either half of an F+I ligature.
var is_fused: bool = false
var is_set: bool = false ## Locked into the chase.
var reject_cooldown: float = 0.0
@export var stray_time: float = 25.0 ## Stuck this long away from its station: back to the type case.
var _stuck_time: float = 0.0
var _stuck_anchor := Vector3.ZERO

var _mat: StandardMaterial3D
var _label: Label3D
var _spur: MeshInstance3D

func is_block() -> bool:
	return true

func is_ligature_half() -> bool:
	return lig_id != "" and not is_fused

func needs_mortise() -> bool:
	return needs_kern and not mortised

func width() -> float:
	return letters.length() * UNIT + (letters.length() - 1) * GAP

## Configure before adding to the tree.
func setup(p_letters: String, p_indices: Array, p_kern := false, p_lig := "", p_fused := false) -> void:
	letters = p_letters
	indices = p_indices
	needs_kern = p_kern
	lig_id = p_lig
	is_fused = p_fused

func _ready() -> void:
	add_to_group("block")
	add_to_group("type_block")
	mass = 2.0 if is_fused else 0.8
	linear_damp = 2.0
	angular_damp = 3.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	physics_material_override = pm

	var size := Vector3(UNIT, UNIT, width()) # Words run along Z (the chase's slots).
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	_mat = StandardMaterial3D.new()
	_mat.metallic = 0.5
	mesh.material_override = _mat
	add_child(mesh)

	if needs_kern:
		_spur = MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.5, 0.5, 0.6)
		_spur.mesh = sm
		var spur_mat := StandardMaterial3D.new()
		spur_mat.albedo_color = Color(0.9, 0.15, 0.1)
		spur_mat.emission_enabled = true
		spur_mat.emission = Color(0.8, 0.1, 0.05)
		spur_mat.emission_energy_multiplier = 0.4
		_spur.material_override = spur_mat
		_spur.position = Vector3(0, 0.25, size.z / 2.0 + 0.3) # The overhanging kern.
		add_child(_spur)

	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.012
	_label.font_size = 110
	_label.outline_size = 18
	_label.position = Vector3(0, 1.4, 0)
	add_child(_label)
	_refresh()

func _refresh() -> void:
	var tag := ""
	if is_set:
		_mat.albedo_color = Color(0.95, 0.75, 0.25)
	elif is_fused:
		_mat.albedo_color = Color(0.55, 0.35, 0.85)
		tag = "\nLIGATURE"
	elif is_ligature_half():
		_mat.albedo_color = Color(0.7, 0.55, 0.9)
		tag = "\n(fragile: %s+%s)" % [lig_id[0], lig_id[1]]
	elif needs_mortise():
		_mat.albedo_color = Color(0.55, 0.5, 0.48)
		tag = "\nKERN: saw me"
	elif needs_kern:
		_mat.albedo_color = Color(0.4, 0.65, 0.7)
		tag = "\nkerned"
	else:
		_mat.albedo_color = Color(0.5, 0.5, 0.55)
	_label.text = letters + ("" if is_set else tag)
	_label.font_size = 110 if tag == "" else 80
	if _spur:
		_spur.visible = needs_mortise()

## The SAW cut a notch: the overhang can now nestle against its neighbour.
func mortise() -> void:
	mortised = true
	_refresh()

func set_in_chase(pos: Vector3) -> void:
	is_set = true
	freeze = true
	global_transform = Transform3D(Basis(), pos)
	linear_velocity = Vector3.ZERO
	remove_from_group("block")
	_refresh()

const EDGE := 17.5 ## Inside the 40x40 arena's walls (inner faces at +/-19.5).

func _physics_process(delta: float) -> void:
	reject_cooldown = maxf(0.0, reject_cooldown - delta)
	# The factory floor is cambered at the edges: type shoved against a wall
	# slides back out, so there's always room to get behind it and push.
	if not freeze:
		var inward := Vector3(
			-signf(global_position.x) if absf(global_position.x) > EDGE else 0.0, 0,
			-signf(global_position.z) if absf(global_position.z) > EDGE else 0.0)
		if inward != Vector3.ZERO:
			sleeping = false # A sleeping body ignores forces.
			apply_central_force(inward * 8.0 * mass) # > friction (0.5 * g), so it actually slides.
	if global_position.y < -10.0:
		return_to_case()
	# Stray type: hasn't got anywhere for a long time (wedged in a corner or
	# against a prop). The compositor puts it back in the type case.
	if is_set or freeze or not needs_push():
		_stuck_time = 0.0
		_stuck_anchor = global_position
	elif global_position.distance_to(_stuck_anchor) > 2.0:
		_stuck_time = 0.0
		_stuck_anchor = global_position
	else:
		_stuck_time += delta
		if _stuck_time >= stray_time:
			return_to_case()
			var game = get_tree().get_first_node_in_group("game")
			if game:
				game.flash("Stray type: the %s was put back in the TYPE CASE." % letters, 2.0)

func return_to_case() -> void:
	global_position = Vector3(randf_range(-13, -8), 1, randf_range(-8, -2))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_stuck_time = 0.0
	_stuck_anchor = global_position

# --- Bot interface -------------------------------------------------------------

## Where this block has to go next: the saw, the anvil, or the chase.
func next_station() -> Node3D:
	if needs_mortise():
		return get_tree().get_first_node_in_group("saw")
	if is_ligature_half():
		return get_tree().get_first_node_in_group("anvil")
	return get_tree().get_first_node_in_group("chase")

func needs_push() -> bool:
	if is_set:
		return false
	var st := next_station()
	return st != null and not st.holds_block(self)

func push_goal() -> Vector3:
	var st := next_station()
	return st.block_target(self) if st else global_position
