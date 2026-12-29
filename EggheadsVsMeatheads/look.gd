class_name Look
## Shared art direction: palette, fonts and tiny helpers for building props out
## of primitives in code (the prototype ships no models or textures).
##
## The two sides read at a glance:
##   EGGHEADS  - ivory shells, gold leaf, classical serif (Cinzel).
##   MEATHEADS - raw red, wrestling-poster punch (Bangers).
##   Rosetta Stone translations are handwritten (Caveat).

const EGG_SHELL := Color(0.97, 0.93, 0.83)
const EGG_GOLD := Color(1.0, 0.78, 0.22)
const MEAT_RED := Color(0.82, 0.2, 0.18)
const MEAT_SKIN := Color(0.93, 0.56, 0.47)
const INK := Color(0.13, 0.1, 0.12)
const PARCHMENT := Color(0.97, 0.91, 0.76)
const PARCHMENT_EDGE := Color(0.55, 0.4, 0.22)
const KNOWLEDGE_BLUE := Color(0.55, 0.82, 1.0)

## Cosmetic randomness (book spines, confetti, blinks) uses its own generator
## so it never shifts the seeded gameplay RNG that tests and soaks rely on.
static var rng := RandomNumberGenerator.new()

static var _serif: Font
static var _serif_bold: Font
static var _punch: Font
static var _hand: Font

## Cinzel at regular weight: titles and academic terms.
static func serif() -> Font:
	if _serif == null:
		_serif = _variation("res://fonts/Cinzel.ttf", 500)
	return _serif

## Cinzel at heavy weight: small text that must stay legible (3D labels).
static func serif_bold() -> Font:
	if _serif_bold == null:
		_serif_bold = _variation("res://fonts/Cinzel.ttf", 800)
	return _serif_bold

## Bangers: Meathead voice, impacts, exclamations.
static func punch() -> Font:
	if _punch == null:
		_punch = load("res://fonts/Bangers.ttf")
	return _punch

## Caveat: the handwritten "translation" line of the Rosetta Stone.
static func hand() -> Font:
	if _hand == null:
		_hand = _variation("res://fonts/Caveat.ttf", 600)
	return _hand

static func _variation(path: String, weight: int) -> Font:
	var v := FontVariation.new()
	v.base_font = load(path)
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return v

static func mat(color: Color, roughness := 0.8, metallic := 0.0, emission := Color.BLACK, emission_energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	return m

## Add a MeshInstance3D child built from `mesh`, coloured with `material`.
static func part(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func sphere(radius: float, height := -1.0, segments := 16) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 if height < 0.0 else height
	s.radial_segments = segments
	s.rings = maxi(4, segments / 2)
	return s

static func cylinder(top: float, bottom: float, height: float, segments := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segments
	return c

static func capsule(radius: float, height: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 16
	c.rings = 6
	return c

static func torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 8
	return t

## Give every Label3D under `root` the house font (bold serif reads best small).
static func style_labels(root: Node) -> void:
	for n in root.find_children("*", "Label3D", true, false):
		var l := n as Label3D
		if l.font == null:
			l.font = serif_bold()
		l.outline_modulate = Color(0.05, 0.04, 0.06, 0.9)
