extends Node3D
class_name EggLook
## The visible Egghead: an egg-shaped shell with eyes and an academic "Hair"
## cosmetic (the Egghead half of the docs' "Hair vs. Heel" progression). It
## turns to face where it's going, waddles while it walks, squints and sees
## stars when stunned, and spreads hairline cracks across the shell.
## The player is the gold-leaf egg in the mortarboard.

enum Hair { MORTARBOARD, JUDGE_WIG, EINSTEIN, BERET, BUN_PENCIL, SPECTACLES, LAUREL }

const RADIUS := 0.47
const HEIGHT := 1.3

var shell: MeshInstance3D
var shell_mat: ShaderMaterial
var body: Node3D ## Tilts and squashes; the shell, eyes and hair hang off it.
var _eyes: Array[Node3D] = []
var _stars: Node3D
var _yaw: float = PI ## Idle eggs face the camera (+Z).
var _walk_phase: float = 0.0
var _blink: float = 2.0
var _stunned: bool = false
var _hair: int = 0

static var _egg_mesh: ArrayMesh

## Radius of the egg at height y (wider at the bottom, like a real egg).
static func radius_at(y: float) -> float:
	var t := acos(clampf(-2.0 * y / HEIGHT, -1.0, 1.0))
	return RADIUS * sin(t) * (1.0 + 0.14 * cos(t))

static func egg_mesh() -> ArrayMesh:
	if _egg_mesh:
		return _egg_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 18
	var segs := 24
	var pts := []
	for i in rings + 1:
		var t := PI * i / rings
		var y := -cos(t) * HEIGHT / 2.0
		var r := RADIUS * sin(t) * (1.0 + 0.14 * cos(t))
		var row := []
		for j in segs + 1:
			var a := TAU * j / segs
			row.append(Vector3(cos(a) * r, y, sin(a) * r))
		pts.append(row)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			for v in [a, c, b, a, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	_egg_mesh = st.commit()
	return _egg_mesh

func setup(is_player: bool, hair: int) -> void:
	_hair = hair
	body = Node3D.new()
	add_child(body)
	shell = MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = egg_mesh()
	shell_mat = ShaderMaterial.new()
	shell_mat.shader = preload("res://egg_shell.gdshader")
	shell_mat.set_shader_parameter("base_color", Look.EGG_SHELL if not is_player else Color(1.0, 0.92, 0.7))
	shell_mat.set_shader_parameter("gold_veins", 1.0 if is_player else 0.0)
	shell.material_override = shell_mat
	body.add_child(shell)
	_build_eyes()
	_build_hair(Hair.MORTARBOARD if is_player else hair, is_player)
	_stars = Node3D.new()
	_stars.position = Vector3(0, HEIGHT / 2.0 + 0.35, 0)
	_stars.visible = false
	var star_mat := Look.mat(Color(1, 0.9, 0.3), 0.5, 0.0, Color(1, 0.8, 0.2), 0.6)
	for k in 3:
		var a := TAU * k / 3.0
		Look.part(_stars, Look.sphere(0.07, -1.0, 8), star_mat, Vector3(cos(a) * 0.32, 0, sin(a) * 0.32))
	body.add_child(_stars)

func _build_eyes() -> void:
	var white := Look.mat(Color(1, 1, 1), 0.3)
	var pupil := Look.mat(Look.INK, 0.2)
	var y := 0.2
	var r := radius_at(y)
	for side in [-1.0, 1.0]:
		var eye := Node3D.new()
		var a: float = deg_to_rad(18.0) * side
		eye.position = Vector3(sin(a) * r * 0.93, y, -cos(a) * r * 0.93)
		Look.part(eye, Look.sphere(0.085, -1.0, 12), white)
		Look.part(eye, Look.sphere(0.05, -1.0, 10), pupil, Vector3(0, 0, -0.055))
		body.add_child(eye)
		_eyes.append(eye)

func _build_hair(style: int, is_player: bool) -> void:
	var top := HEIGHT / 2.0
	var h := Node3D.new()
	h.name = "Hair"
	body.add_child(h)
	match style:
		Hair.MORTARBOARD:
			var cap := Look.mat(Color(0.08, 0.08, 0.1), 0.6)
			var gold := Look.mat(Look.EGG_GOLD, 0.3, 0.8, Look.EGG_GOLD, 0.3 if is_player else 0.0)
			Look.part(h, Look.cylinder(0.27, 0.3, 0.16, 16), cap, Vector3(0, top - 0.06, 0))
			Look.part(h, Look.box(Vector3(0.72, 0.04, 0.72)), cap, Vector3(0, top + 0.04, 0), Vector3(0, 45, 0))
			Look.part(h, Look.sphere(0.04, -1.0, 8), gold, Vector3(0, top + 0.07, 0))
			Look.part(h, Look.box(Vector3(0.025, 0.3, 0.025)), gold, Vector3(0.33, top - 0.1, 0.0))
		Hair.JUDGE_WIG:
			var wig := Look.mat(Color(0.95, 0.95, 0.93), 0.95)
			Look.part(h, Look.sphere(0.36, 0.3, 16), wig, Vector3(0, top - 0.08, 0.03))
			for side in [-1.0, 1.0]:
				for k in 3:
					Look.part(h, Look.sphere(0.1, -1.0, 10), wig, Vector3(side * 0.36, top - 0.2 - k * 0.15, 0.05))
		Hair.EINSTEIN:
			var grey := Look.mat(Color(0.82, 0.82, 0.85), 0.95)
			for k in 9:
				var a := TAU * k / 9.0
				var tuft := Look.part(h, Look.cylinder(0.0, 0.08, 0.32, 6), grey,
					Vector3(cos(a) * 0.22, top - 0.12, sin(a) * 0.22 + 0.04))
				tuft.look_at_from_position(tuft.position, tuft.position + Vector3(cos(a), 0.6, sin(a)), Vector3.UP)
				tuft.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
		Hair.BERET:
			Look.part(h, Look.sphere(0.34, 0.16, 16), Look.mat(Color(0.75, 0.12, 0.15), 0.9), Vector3(0.04, top - 0.02, 0.02), Vector3(0, 0, -14))
			Look.part(h, Look.cylinder(0.0, 0.03, 0.08, 6), Look.mat(Color(0.5, 0.08, 0.1)), Vector3(0.04, top + 0.08, 0.02))
		Hair.BUN_PENCIL:
			var brown := Look.mat(Color(0.35, 0.2, 0.1), 0.9)
			Look.part(h, Look.sphere(0.3, 0.22, 16), brown, Vector3(0, top - 0.07, 0.04))
			Look.part(h, Look.sphere(0.14, -1.0, 12), brown, Vector3(0, top + 0.03, 0.12))
			Look.part(h, Look.cylinder(0.02, 0.02, 0.45, 6), Look.mat(Color(1, 0.8, 0.1)), Vector3(0, top + 0.05, 0.12), Vector3(0, 0, 70))
		Hair.SPECTACLES:
			Look.part(h, Look.sphere(0.33, 0.18, 16), Look.mat(Color(0.12, 0.1, 0.1), 0.9), Vector3(0, top - 0.05, 0.05))
			var rim := Look.mat(Color(0.65, 0.5, 0.15), 0.3, 0.9)
			var y := 0.2
			var r := radius_at(y)
			for side in [-1.0, 1.0]:
				var a: float = deg_to_rad(18.0) * side
				Look.part(h, Look.torus(0.08, 0.11), rim, Vector3(sin(a) * r, y, -cos(a) * r - 0.04), Vector3(90, 0, 0))
			Look.part(h, Look.box(Vector3(0.1, 0.02, 0.02)), rim, Vector3(0, y + 0.02, -r - 0.06))
		Hair.LAUREL:
			var leaf := Look.mat(Color(0.3, 0.6, 0.2), 0.7)
			Look.part(h, Look.torus(0.29, 0.33), Look.mat(Color(0.25, 0.45, 0.15)), Vector3(0, top - 0.17, 0))
			for k in 10:
				var a := TAU * k / 10.0
				Look.part(h, Look.sphere(0.07, 0.16, 8), leaf, Vector3(cos(a) * 0.32, top - 0.13, sin(a) * 0.32), Vector3(0, -rad_to_deg(a), 30))

func set_tint(c: Color) -> void:
	shell_mat.set_shader_parameter("base_color", c)

func set_hush(amount: float) -> void:
	shell_mat.set_shader_parameter("hush", amount)
	for n in body.find_children("*", "MeshInstance3D", true, false):
		if n != shell:
			n.visible = amount < 0.5 # Hair and eyes vanish; the faded shell remains.

func hush_amount() -> float:
	return shell_mat.get_shader_parameter("hush")

func set_stunned(on: bool) -> void:
	_stunned = on
	_stars.visible = on
	shell_mat.set_shader_parameter("crack", 1.0 if on else 0.0)

func is_stunned() -> bool:
	return _stunned

func _process(delta: float) -> void:
	var rb := get_parent() as RigidBody3D
	if rb == null:
		return
	var v := Vector3(rb.linear_velocity.x, 0, rb.linear_velocity.z)
	var speed := v.length()
	if speed > 0.4:
		var target := atan2(-v.x, -v.z) # Face -Z along the motion.
		_yaw = lerp_angle(_yaw, target, minf(1.0, delta * 10.0))
	rotation.y = _yaw
	# Waddle: rock side to side and bob with walking speed.
	_walk_phase += delta * (4.0 + speed * 2.2)
	var amount := clampf(speed / 7.0, 0.0, 1.0)
	body.rotation.z = sin(_walk_phase) * 0.18 * amount
	body.position.y = absf(sin(_walk_phase)) * 0.08 * amount
	if _stunned:
		_stars.rotate_y(delta * 6.0)
		body.rotation.z = sin(_walk_phase * 2.0) * 0.12
	# Blink now and then; squint while stunned.
	_blink -= delta
	var lid := 1.0
	if _stunned:
		lid = 0.25
	elif _blink < 0.12:
		lid = 0.15
		if _blink <= 0.0:
			_blink = Look.rng.randf_range(2.0, 5.0)
	for e in _eyes:
		e.scale.y = lerpf(e.scale.y, lid, minf(1.0, delta * 25.0))
