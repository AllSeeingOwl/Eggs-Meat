extends Node3D
class_name MeatLook
## The visible Meathead: a masked wrestling "Heel" (the Meathead half of the
## docs' "Hair vs. Heel" progression), built from primitives. Poses follow the
## gameplay state so you can read what it's doing without UI:
##   charging   - leans in, arms swept back
##   holding    - both arms up, the victim held overhead
##   belly-flop - winded and squashed flat for a moment
##   stunned    - wobbles with stars
## Its Intimidation Aura is a pulsing red ring on the floor at belly-flop
## radius: it says "danger zone" and shows exactly how far a slam reaches.

const FEET_Y := -1.0 ## The 2 m collision box is centred on the body.

var body: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _head: Node3D
var _stars: Node3D
var _aura: MeshInstance3D
var _aura_mat: StandardMaterial3D
var _yaw: float = PI
var _t: float = 0.0
var _squash: float = 0.0

func setup(flop_radius: float) -> void:
	body = Node3D.new()
	add_child(body)
	var skin := Look.mat(Look.MEAT_SKIN, 0.6)
	var red := Look.mat(Look.MEAT_RED, 0.5)
	var dark := Look.mat(Color(0.12, 0.08, 0.1), 0.7)
	var gold := Look.mat(Look.EGG_GOLD, 0.25, 0.9)
	var white := Look.mat(Color(1, 1, 1), 0.4)

	# Legs and boots.
	for side in [-1.0, 1.0]:
		Look.part(body, Look.capsule(0.27, 0.95), skin, Vector3(side * 0.36, FEET_Y + 0.55, 0))
		Look.part(body, Look.cylinder(0.3, 0.32, 0.35), red, Vector3(side * 0.36, FEET_Y + 0.17, -0.05))
	# Trunks and the championship belt.
	Look.part(body, Look.cylinder(0.62, 0.55, 0.42), red, Vector3(0, FEET_Y + 1.05, 0))
	# Barrel chest.
	Look.part(body, Look.sphere(0.78, -1.0, 20), skin, Vector3(0, FEET_Y + 1.6, 0), Vector3.ZERO, Vector3(1.1, 0.95, 0.8))
	Look.part(body, Look.cylinder(0.72, 0.72, 0.2, 24), dark, Vector3(0, FEET_Y + 1.26, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.78))
	Look.part(body, Look.box(Vector3(0.55, 0.36, 0.08)), gold, Vector3(0, FEET_Y + 1.26, -0.58))
	Look.part(body, Look.sphere(0.12, -1.0, 12), Look.mat(Color(0.8, 0.1, 0.15), 0.2, 0.3), Vector3(0, FEET_Y + 1.26, -0.63), Vector3.ZERO, Vector3(1, 1, 0.4))

	# Arms hang from shoulder pivots so they can swing.
	_arm_l = _arm(-1.0, skin, red)
	_arm_r = _arm(1.0, skin, red)

	# Head in a luchador-style mask: red, white eye flames, angry brows.
	_head = Node3D.new()
	_head.position = Vector3(0, FEET_Y + 2.35, -0.08)
	body.add_child(_head)
	Look.part(_head, Look.sphere(0.36, -1.0, 16), red, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1))
	for side in [-1.0, 1.0]:
		Look.part(_head, Look.sphere(0.13, -1.0, 12), white, Vector3(side * 0.14, 0.05, -0.29), Vector3(0, 0, side * -25.0), Vector3(1.3, 0.8, 0.4))
		Look.part(_head, Look.sphere(0.05, -1.0, 8), dark, Vector3(side * 0.13, 0.05, -0.34))
		Look.part(_head, Look.box(Vector3(0.18, 0.05, 0.05)), dark, Vector3(side * 0.13, 0.16, -0.33), Vector3(0, 0, side * -22.0))
	Look.part(_head, Look.box(Vector3(0.2, 0.05, 0.05)), dark, Vector3(0, -0.15, -0.33)) # Scowl.
	Look.part(_head, Look.box(Vector3(0.05, 0.08, 0.5)), white, Vector3(0, 0.3, 0.0)) # Mask crest.

	_stars = Node3D.new()
	_stars.position = Vector3(0, FEET_Y + 2.95, 0)
	_stars.visible = false
	var star_mat := Look.mat(Color(1, 0.9, 0.3), 0.5, 0.0, Color(1, 0.8, 0.2), 0.6)
	for k in 4:
		var a := TAU * k / 4.0
		Look.part(_stars, Look.sphere(0.1, -1.0, 8), star_mat, Vector3(cos(a) * 0.5, 0, sin(a) * 0.5))
	body.add_child(_stars)

	# Intimidation Aura: flat ring on the floor at belly-flop range.
	_aura = MeshInstance3D.new()
	_aura.mesh = Look.torus(flop_radius - 0.25, flop_radius)
	_aura_mat = StandardMaterial3D.new()
	_aura_mat.albedo_color = Color(1, 0.15, 0.1, 0.35)
	_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura.material_override = _aura_mat
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura.position = Vector3(0, FEET_Y + 0.05, 0)
	_aura.scale = Vector3(1, 0.05, 1)
	add_child(_aura)

func _arm(side: float, skin: Material, red: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(side * 0.88, FEET_Y + 1.95, 0)
	body.add_child(pivot)
	Look.part(pivot, Look.sphere(0.3, -1.0, 12), skin) # Shoulder.
	Look.part(pivot, Look.capsule(0.22, 1.0), skin, Vector3(side * 0.08, -0.5, 0))
	Look.part(pivot, Look.cylinder(0.24, 0.24, 0.16), red, Vector3(side * 0.1, -0.78, 0)) # Wrist tape.
	Look.part(pivot, Look.sphere(0.24, -1.0, 12), skin, Vector3(side * 0.1, -1.05, 0)) # Fist.
	return pivot

## Called by the flop so the slam has a visible "SPLAT" squash.
func squash() -> void:
	_squash = 1.0

func _process(delta: float) -> void:
	var m := get_parent()
	if m == null or not ("facing" in m):
		return
	_t += delta
	var facing: Vector3 = m.facing
	if Vector2(facing.x, facing.z).length() > 0.1:
		_yaw = lerp_angle(_yaw, atan2(-facing.x, -facing.z), minf(1.0, delta * 8.0))
	rotation.y = _yaw
	_aura.rotation.y = -_yaw # Keep the ring still while the body turns.

	var rb := m as RigidBody3D
	var speed := Vector2(rb.linear_velocity.x, rb.linear_velocity.z).length() if rb else 0.0
	var stunned: bool = m.stun_timer > 0.0
	var holding: bool = m.held_object != null
	var charging: bool = m.is_charging

	# Stomping walk: heavy bob and a shoulder roll.
	var stride := sin(_t * (3.0 + speed * 0.9))
	var lean := 0.0
	var arm_x := stride * 0.5 * clampf(speed / 5.0, 0.0, 1.0)
	var arm_z := 0.15
	if charging:
		lean = -0.45
		arm_x = 1.3 # Swept back.
		arm_z = 0.35
	if holding:
		arm_x = -2.9 # Straight up, holding the victim overhead.
		arm_z = 0.25
	body.rotation.x = lerpf(body.rotation.x, lean, minf(1.0, delta * 10.0))
	body.position.y = absf(stride) * 0.08 * clampf(speed / 5.0, 0.0, 1.0)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, arm_x if (holding or charging) else -arm_x, minf(1.0, delta * 12.0))
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, arm_x, minf(1.0, delta * 12.0))
	_arm_l.rotation.z = lerpf(_arm_l.rotation.z, -arm_z, minf(1.0, delta * 12.0))
	_arm_r.rotation.z = lerpf(_arm_r.rotation.z, arm_z, minf(1.0, delta * 12.0))

	_stars.visible = stunned
	if stunned:
		_stars.rotate_y(delta * 5.0)
		body.rotation.z = sin(_t * 9.0) * 0.08
	else:
		body.rotation.z = lerpf(body.rotation.z, 0.0, minf(1.0, delta * 8.0))
	_squash = maxf(0.0, _squash - delta * 2.0)
	body.scale = Vector3(1.0 + 0.3 * _squash, 1.0 - 0.45 * _squash, 1.0 + 0.3 * _squash)

	# Aura pulses; it flares while the flop is ready and the Meathead is mobile.
	var ready: bool = m.flop_cooldown_timer <= 0.0 and not stunned
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	_aura_mat.albedo_color.a = (0.22 + 0.2 * pulse) if ready else 0.08
