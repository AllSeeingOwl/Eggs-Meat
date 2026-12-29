class_name StationLook
## Turns the flat coloured pads into "stations" and gives the key spots a prop,
## so the floor reads as a map of things to do:
##   - every "Pad" gets a glowing pulsing rim (pad.gdshader) in its own colour
##   - the Forge gets an anvil, a hammer and glowing coals
##   - Habeas Corpus gets a lectern with an unrolled writ
##   - the Witness Stand gets its railing
## Cosmetic only: no collision is added.

static func decorate(game: Node) -> void:
	for n in game.find_children("Pad", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var col := _pad_color(mi)
		var half := 3.0
		var square := false
		if mi.mesh is CylinderMesh:
			half = (mi.mesh as CylinderMesh).top_radius
		elif mi.mesh is BoxMesh:
			half = (mi.mesh as BoxMesh).size.x / 2.0
			square = true
		mi.material_override = pad_material(col, half, square)
	var forge := game.get_node_or_null("Forge") as Node3D
	if forge:
		_forge(forge)
	var term := game.get_node_or_null("Terminal") as Node3D
	if term:
		_lectern(term)
	var stand := game.get_node_or_null("WitnessStand") as Node3D
	if stand:
		_witness(stand)

static func pad_material(col: Color, half: float, square: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://pad.gdshader")
	m.set_shader_parameter("base_color", col)
	m.set_shader_parameter("half_size", half)
	m.set_shader_parameter("square", square)
	return m

static func _pad_color(mi: MeshInstance3D) -> Color:
	var mat: Material = mi.material_override
	if mat == null and mi.mesh:
		mat = mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null
	if mat == null and mi.mesh is PrimitiveMesh:
		mat = (mi.mesh as PrimitiveMesh).material
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).albedo_color
	return Color(0.5, 0.6, 0.9)

static func anvil(parent: Node3D, pos: Vector3, scale := 1.0) -> Node3D:
	var a := Node3D.new()
	a.position = pos
	a.scale = Vector3.ONE * scale
	parent.add_child(a)
	var iron := Look.mat(Color(0.2, 0.2, 0.23), 0.35, 0.85)
	Look.part(a, Look.box(Vector3(0.9, 0.25, 0.6)), iron, Vector3(0, 0.12, 0))
	Look.part(a, Look.box(Vector3(0.45, 0.4, 0.35)), iron, Vector3(0, 0.45, 0))
	Look.part(a, Look.box(Vector3(1.3, 0.28, 0.5)), iron, Vector3(0.05, 0.78, 0))
	var horn := Look.part(a, Look.cylinder(0.0, 0.2, 0.6, 10), iron, Vector3(-0.85, 0.8, 0), Vector3(0, 0, 90))
	horn.scale = Vector3(1, 1, 0.9)
	return a

static func _forge(f: Node3D) -> void:
	anvil(f, Vector3(1.6, 0.06, -1.4), 1.0)
	var coal := Look.mat(Color(0.15, 0.05, 0.02), 0.8, 0.0, Color(1, 0.35, 0.05), 2.0)
	var stone := Look.mat(Color(0.3, 0.28, 0.26), 0.9)
	var hearth := Vector3(-1.5, 0.0, -1.6)
	Look.part(f, Look.cylinder(1.0, 1.1, 0.5, 16), stone, hearth + Vector3(0, 0.25, 0))
	for k in 9:
		var a := TAU * k / 9.0
		Look.part(f, Look.sphere(0.2, -1.0, 8), coal, hearth + Vector3(cos(a) * 0.5, 0.55, sin(a) * 0.5))
	Look.part(f, Look.sphere(0.25, -1.0, 8), coal, hearth + Vector3(0, 0.6, 0))
	# Hammer leaning on the anvil.
	var wood := Look.mat(Color(0.45, 0.3, 0.15), 0.8)
	var iron := Look.mat(Color(0.25, 0.25, 0.28), 0.3, 0.9)
	Look.part(f, Look.cylinder(0.05, 0.05, 1.0, 8), wood, Vector3(2.5, 0.5, -1.0), Vector3(0, 0, 25))
	Look.part(f, Look.box(Vector3(0.4, 0.18, 0.18)), iron, Vector3(2.3, 0.95, -1.0), Vector3(0, 0, 25))

static func _lectern(t: Node3D) -> void:
	var mesh := t.get_node_or_null("PhysicalTerminal/MeshInstance3D") as MeshInstance3D
	if mesh == null:
		return
	mesh.visible = false # Replace the blue box with a lectern of the same footprint.
	var root := t.get_node("PhysicalTerminal") as Node3D
	var wood := Look.mat(Color(0.35, 0.2, 0.1), 0.7)
	Look.part(root, Look.box(Vector3(0.9, 0.12, 0.8)), wood, Vector3(0, -0.44, 0))
	Look.part(root, Look.box(Vector3(0.45, 0.85, 0.45)), wood, Vector3(0, 0.0, 0))
	Look.part(root, Look.box(Vector3(1.0, 0.08, 0.75)), wood, Vector3(0, 0.48, 0.05), Vector3(-18, 0, 0))
	var paper := Look.mat(Look.PARCHMENT, 0.95)
	Look.part(root, Look.box(Vector3(0.7, 0.02, 0.55)), paper, Vector3(0, 0.54, 0.05), Vector3(-18, 0, 0))
	for s in [-0.36, 0.36]:
		Look.part(root, Look.cylinder(0.05, 0.05, 0.62, 8), paper, Vector3(s, 0.56, 0.05), Vector3(-18, 0, 0))
	var seal := Look.mat(Color(0.7, 0.08, 0.1), 0.4)
	Look.part(root, Look.cylinder(0.07, 0.07, 0.03, 12), seal, Vector3(0.15, 0.52, 0.22), Vector3(-18, 0, 0))

static func _witness(w: Node3D) -> void:
	var wood := Look.mat(Color(0.4, 0.22, 0.12), 0.7)
	for side in [Vector3(0, 0, -1.6), Vector3(-1.6, 0, 0), Vector3(1.6, 0, 0)]:
		var along_x: bool = absf(side.z) > 0.0
		Look.part(w, Look.box(Vector3(3.3 if along_x else 0.12, 0.1, 0.12 if along_x else 3.3)), wood, side + Vector3(0, 1.0, 0))
		for k in 5:
			var off := -1.4 + k * 0.7
			Look.part(w, Look.cylinder(0.05, 0.05, 1.0, 6), wood, side + Vector3(off if along_x else 0.0, 0.5, 0.0 if along_x else off))
