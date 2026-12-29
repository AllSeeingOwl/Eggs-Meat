class_name ArenaDressing
## Dresses the shared 40 x 40 arena for each level so it reads as a *place*:
##   music   - Riff-Raff Records: checkerboard shop floor, neon, vinyl on the walls
##   foundry - The Foundry of Force: riveted steel, soot-black brick, pipes, furnace glow
##   press   - The Steam-Powered Press: plank floor, panelling, bookshelves, drying lines
## Every level also gets the Blueprint's two spawn rooms: "THE LIBRARY" (Egghead
## spawn, rug and bookshelves) and "THE GYM" (Meathead spawn, a wrestling mat).
## Purely cosmetic: nothing here has collision.

const WALL_IN := 19.5 ## Inner face of the walls.
const WALL_TOP := 4.5

static func dress(game: Node3D, theme: String, library: Vector3, gym: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Dressing"
	game.add_child(root)
	var floor_mi := game.get_node_or_null("Arena/Floor/MeshInstance3D") as MeshInstance3D
	var walls: Array[MeshInstance3D] = []
	for w in ["WallN", "WallS", "WallE", "WallW"]:
		var mi := game.get_node_or_null("Arena/%s/MeshInstance3D" % w) as MeshInstance3D
		if mi:
			walls.append(mi)
	var env := _environment(game)
	var sun := game.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	match theme:
		"music": _music(root, floor_mi, walls, env, sun)
		"press": _press(root, floor_mi, walls, env, sun)
		_: _foundry(root, floor_mi, walls, env, sun)
	_library(root, library)
	_gym(root, gym)

# --- helpers -----------------------------------------------------------------

static func _surface(pattern: int, a: Color, b: Color, line: Color, scale: float, rough := 0.75, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://arena_surface.gdshader")
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("line_color", line)
	m.set_shader_parameter("scale", scale)
	m.set_shader_parameter("roughness_value", rough)
	m.set_shader_parameter("metallic_value", metal)
	return m

static func _environment(game: Node3D) -> Environment:
	var we := game.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we == null:
		return null
	we.environment = we.environment.duplicate() # Don't edit the shared resource.
	return we.environment

static func _mood(env: Environment, bg: Color, ambient: Color, energy: float) -> void:
	if env == null:
		return
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy

static func _omni(root: Node3D, pos: Vector3, color: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	root.add_child(l)
	return l

static func _label(root: Node3D, text: String, pos: Vector3, font: Font, size: int, color: Color, flat := false, rot_y := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 10
	l.outline_modulate = Color(0.05, 0.03, 0.03, 0.85)
	l.position = pos
	if flat:
		l.rotation_degrees = Vector3(-90, rot_y, 0)
	else:
		l.rotation_degrees = Vector3(0, rot_y, 0)
	root.add_child(l)
	return l

## Many small coloured boxes in one draw call (book spines, record sleeves).
static func _multi(root: Node3D, size: Vector3, xforms: Array, colors: Array, rough := 0.8) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Look.box(size)
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	mmi.material_override = m
	root.add_child(mmi)
	return mmi

## Point on a wall's inner face: `side` N/E/W, `t` metres along it, height y.
## Returns [position, yaw] with the yaw facing into the arena.
static func _on_wall(side: String, t: float, y: float, out := 0.0) -> Array:
	match side:
		"N": return [Vector3(t, y, -WALL_IN + out), 0.0]
		"E": return [Vector3(WALL_IN - out, y, t), -90.0]
		_: return [Vector3(-WALL_IN + out, y, t), 90.0]

static func _bookshelf(root: Node3D, side: String, t: float, width: float, shelves: int, wood: Color) -> void:
	var p: Array = _on_wall(side, t, 0.0, 0.35)
	var shelf := Node3D.new()
	shelf.position = p[0]
	shelf.rotation_degrees.y = p[1]
	root.add_child(shelf)
	var h := 0.75 * shelves + 0.2
	var wood_m := Look.mat(wood, 0.85)
	Look.part(shelf, Look.box(Vector3(width, h, 0.7)), Look.mat(wood.darkened(0.55), 0.9), Vector3(0, h / 2.0, -0.05))
	for s in shelves + 1:
		Look.part(shelf, Look.box(Vector3(width + 0.1, 0.08, 0.72)), wood_m, Vector3(0, 0.1 + s * 0.75, 0))
	for side_x in [-1.0, 1.0]:
		Look.part(shelf, Look.box(Vector3(0.1, h, 0.72)), wood_m, Vector3(side_x * width / 2.0, h / 2.0, 0))
	var spines := [Color(0.55, 0.1, 0.1), Color(0.1, 0.25, 0.45), Color(0.15, 0.35, 0.18), Color(0.45, 0.3, 0.1),
		Color(0.3, 0.12, 0.35), Color(0.75, 0.6, 0.3), Color(0.12, 0.12, 0.14)]
	var xf: Array = []
	var cols: Array = []
	for s in shelves:
		var x := -width / 2.0 + 0.12
		while x < width / 2.0 - 0.15:
			var bw := Look.rng.randf_range(0.09, 0.16)
			var bh := Look.rng.randf_range(0.45, 0.62)
			var tilt := 0.0 if Look.rng.randf() > 0.08 else 0.25
			var b := Basis(Vector3.BACK, tilt).scaled(Vector3(bw / 0.12, bh / 0.55, 1.0))
			xf.append(Transform3D(b, Vector3(x + bw / 2.0, 0.14 + s * 0.75 + bh / 2.0, 0.05)))
			cols.append(spines[Look.rng.randi() % spines.size()].lightened(Look.rng.randf_range(0.0, 0.2)))
			x += bw + 0.01
	var books := _multi(shelf, Vector3(0.12, 0.55, 0.5), xf, cols)
	books.position = Vector3.ZERO

# --- themes ------------------------------------------------------------------

static func _music(root: Node3D, floor_mi: MeshInstance3D, walls: Array[MeshInstance3D], env: Environment, sun: DirectionalLight3D) -> void:
	if floor_mi:
		floor_mi.material_override = _surface(0, Color(0.08, 0.07, 0.1), Color(0.86, 0.8, 0.68), Color(0.02, 0.02, 0.03), 2.5, 0.45)
	var wall_m := _surface(2, Color(0.22, 0.08, 0.28), Color(0.3, 0.12, 0.36), Color(0.08, 0.02, 0.1), 1.6, 0.8)
	for w in walls:
		w.material_override = wall_m
	_mood(env, Color(0.08, 0.04, 0.1), Color(0.75, 0.6, 0.85), 0.55)
	if sun:
		sun.light_color = Color(1.0, 0.88, 0.95)
		sun.light_energy = 0.75
	_omni(root, Vector3(-10, 6, -6), Color(1.0, 0.3, 0.75), 2.2, 18.0)
	_omni(root, Vector3(10, 6, -6), Color(0.3, 0.85, 1.0), 2.2, 18.0)
	_omni(root, Vector3(0, 6, 10), Color(1.0, 0.75, 0.35), 1.2, 16.0)
	# Neon strips along the top of the walls.
	var pink := Look.mat(Color(1, 0.3, 0.75), 0.3, 0.0, Color(1, 0.25, 0.7), 2.5)
	var cyan := Look.mat(Color(0.3, 0.9, 1), 0.3, 0.0, Color(0.25, 0.85, 1), 2.5)
	Look.part(root, Look.box(Vector3(38.5, 0.14, 0.14)), pink, Vector3(0, WALL_TOP - 0.35, -WALL_IN + 0.08))
	Look.part(root, Look.box(Vector3(0.14, 0.14, 38.5)), cyan, Vector3(WALL_IN - 0.08, WALL_TOP - 0.35, 0))
	Look.part(root, Look.box(Vector3(0.14, 0.14, 38.5)), cyan, Vector3(-WALL_IN + 0.08, WALL_TOP - 0.35, 0))
	# Framed vinyl and gig posters on the back wall (band names are music terms).
	var vinyl := Look.mat(Color(0.03, 0.03, 0.04), 0.25, 0.3)
	var label_cols := [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.8, 1), Color(0.5, 1, 0.5), Color(1, 0.5, 0.9)]
	var bands := ["THE\nSTACCATOS", "LEGATO\nLADS", "DJ\nRUBATO", "CODA\nKIDS", "OCTAVE\nOCTOPUS"]
	for i in 11:
		var x := -16.5 + i * 3.3
		if i % 2 == 0:
			var disc := Look.part(root, Look.cylinder(0.85, 0.85, 0.05, 28), vinyl, Vector3(x, 2.6, -WALL_IN + 0.06), Vector3(90, 0, 0))
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Look.part(root, Look.cylinder(0.32, 0.32, 0.06, 20), Look.mat(label_cols[(i / 2) % label_cols.size()], 0.5), Vector3(x, 2.6, -WALL_IN + 0.09), Vector3(90, 0, 0))
		else:
			var c: Color = label_cols[(i * 2 + 1) % label_cols.size()]
			Look.part(root, Look.box(Vector3(1.9, 2.5, 0.04)), Look.mat(c.darkened(0.3), 0.9), Vector3(x, 2.4, -WALL_IN + 0.05))
			var l := _label(root, bands[(i / 2) % bands.size()] + "\nLIVE!", Vector3(x, 2.4, -WALL_IN + 0.1), Look.punch(), 64, Color(1, 0.97, 0.88))
			l.outline_size = 6
	# Record crates along the side walls.
	var sleeve_cols := [Color(0.9, 0.3, 0.2), Color(0.2, 0.5, 0.9), Color(0.95, 0.8, 0.2), Color(0.3, 0.75, 0.4),
		Color(0.85, 0.85, 0.8), Color(0.6, 0.25, 0.7), Color(0.1, 0.1, 0.1)]
	var crate_m := Look.mat(Color(0.55, 0.38, 0.2), 0.85)
	for side in ["E", "W"]:
		for t in [-12.0, -6.5, 6.5, 12.0]:
			var p: Array = _on_wall(side, t, 0.0, 0.75)
			var crate := Node3D.new()
			crate.position = p[0]
			crate.rotation_degrees.y = p[1]
			root.add_child(crate)
			Look.part(crate, Look.box(Vector3(2.4, 0.7, 1.1)), crate_m, Vector3(0, 0.35, 0))
			var xf: Array = []
			var cols: Array = []
			for k in 14:
				xf.append(Transform3D(Basis(Vector3.RIGHT, Look.rng.randf_range(-0.25, 0.15)), Vector3(-1.05 + k * 0.16, 0.95, 0)))
				cols.append(sleeve_cols[Look.rng.randi() % sleeve_cols.size()])
			_multi(crate, Vector3(0.03, 0.9, 0.9), xf, cols, 0.6)
	_label(root, "RIFF-RAFF RECORDS", Vector3(0, 4.05, -WALL_IN + 0.12), Look.punch(), 150, Color(1, 0.4, 0.8)).outline_modulate = Color(0.15, 0.0, 0.2)

static func _foundry(root: Node3D, floor_mi: MeshInstance3D, walls: Array[MeshInstance3D], env: Environment, sun: DirectionalLight3D) -> void:
	if floor_mi:
		floor_mi.material_override = _surface(1, Color(0.33, 0.34, 0.37), Color(0.5, 0.48, 0.45), Color(0.12, 0.12, 0.13), 4.0, 0.55, 0.55)
	var wall_m := _surface(3, Color(0.42, 0.17, 0.12), Color(0.55, 0.25, 0.16), Color(0.16, 0.13, 0.12), 1.2, 0.9)
	for w in walls:
		w.material_override = wall_m
	_mood(env, Color(0.09, 0.06, 0.05), Color(0.8, 0.7, 0.6), 0.5)
	if sun:
		sun.light_color = Color(1.0, 0.9, 0.8)
		sun.light_energy = 0.85
	_omni(root, Vector3(14, 3.5, 6), Color(1.0, 0.5, 0.15), 3.0, 12.0) # The forge's glow.
	_omni(root, Vector3(-8, 5, -12), Color(1.0, 0.55, 0.25), 1.3, 14.0)
	# Pipework.
	var pipe := Look.mat(Color(0.45, 0.42, 0.38), 0.4, 0.8)
	var copper := Look.mat(Color(0.72, 0.42, 0.25), 0.35, 0.9)
	Look.part(root, Look.cylinder(0.22, 0.22, 39.0, 12), pipe, Vector3(0, 3.7, -WALL_IN + 0.3), Vector3(0, 0, 90))
	Look.part(root, Look.cylinder(0.14, 0.14, 39.0, 10), copper, Vector3(0, 3.15, -WALL_IN + 0.25), Vector3(0, 0, 90))
	for side in ["E", "W"]:
		var p: Array = _on_wall(side, 0.0, 3.7, 0.3)
		Look.part(root, Look.cylinder(0.22, 0.22, 39.0, 12), pipe, p[0], Vector3(90, 0, 0))
	for x in [-15.0, -5.0, 5.0, 15.0]:
		Look.part(root, Look.cylinder(0.18, 0.18, 3.6, 10), pipe, Vector3(x, 1.85, -WALL_IN + 0.3))
		Look.part(root, Look.torus(0.22, 0.36), Look.mat(Color(0.75, 0.1, 0.1), 0.5, 0.4), Vector3(x, 1.4, -WALL_IN + 0.55), Vector3(90, 0, 0))
	# Furnace vents glowing through grilles.
	var glow := Look.mat(Color(1, 0.5, 0.1), 0.4, 0.0, Color(1, 0.45, 0.05), 3.0)
	var iron := Look.mat(Color(0.12, 0.11, 0.11), 0.6, 0.6)
	for x in [-10.0, 0.0, 10.0]:
		Look.part(root, Look.box(Vector3(2.6, 1.3, 0.05)), glow, Vector3(x, 1.0, -WALL_IN + 0.04))
		for k in 6:
			Look.part(root, Look.box(Vector3(0.1, 1.4, 0.12)), iron, Vector3(x - 1.1 + k * 0.44, 1.0, -WALL_IN + 0.1))
		Look.part(root, Look.box(Vector3(2.9, 0.15, 0.2)), iron, Vector3(x, 1.7, -WALL_IN + 0.1))
	# Hazard stripes along the base of the walls.
	var yellow := Look.mat(Color(0.95, 0.75, 0.1), 0.6)
	for i in 20:
		Look.part(root, Look.box(Vector3(0.9, 0.3, 0.05)), yellow, Vector3(-19 + i * 2.0, 0.15, -WALL_IN + 0.03), Vector3(0, 0, 35))
	_label(root, "THE FOUNDRY OF FORCE", Vector3(0, 4.15, -WALL_IN + 0.1), Look.serif_bold(), 110, Color(1, 0.7, 0.3))

static func _press(root: Node3D, floor_mi: MeshInstance3D, walls: Array[MeshInstance3D], env: Environment, sun: DirectionalLight3D) -> void:
	if floor_mi:
		floor_mi.material_override = _surface(2, Color(0.42, 0.27, 0.15), Color(0.6, 0.42, 0.25), Color(0.18, 0.1, 0.05), 1.4, 0.8)
	var wall_m := _surface(2, Color(0.25, 0.15, 0.09), Color(0.33, 0.2, 0.12), Color(0.1, 0.06, 0.03), 1.0, 0.85)
	for w in walls:
		w.material_override = wall_m
	_mood(env, Color(0.08, 0.06, 0.04), Color(0.85, 0.75, 0.6), 0.55)
	if sun:
		sun.light_color = Color(1.0, 0.92, 0.78)
		sun.light_energy = 0.85
	_omni(root, Vector3(13, 5, 0), Color(1.0, 0.8, 0.5), 1.8, 14.0)
	_omni(root, Vector3(-10, 5, -6), Color(1.0, 0.8, 0.55), 1.4, 14.0)
	var wood := Color(0.45, 0.28, 0.15)
	for t in [-14.0, -8.0, 8.0, 14.0]:
		_bookshelf(root, "N", t, 5.0, 5, wood)
	for t in [-6.0]:
		_bookshelf(root, "W", t, 5.0, 5, wood)
	# Drying lines of freshly printed sheets.
	var line_m := Look.mat(Color(0.3, 0.25, 0.2), 0.9)
	var paper := Look.mat(Color(0.96, 0.93, 0.84), 0.95)
	for z in [-17.0]:
		Look.part(root, Look.cylinder(0.025, 0.025, 30.0, 6), line_m, Vector3(0, 4.4, z), Vector3(0, 0, 90))
		for i in 12:
			var sheet := Look.part(root, Look.box(Vector3(1.1, 1.4, 0.02)), paper, Vector3(-13.5 + i * 2.45, 3.65, z), Vector3(Look.rng.randf_range(-6, 6), 0, Look.rng.randf_range(-4, 4)))
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var l := _label(sheet, ["FIAT", "WAFT", "FLAW", "1440", "MAINZ", "NEWS"][i % 6], Vector3(0, 0.25, 0.02), Look.serif_bold(), 40, Look.INK)
			l.outline_size = 0
	_label(root, "THE STEAM-POWERED PRESS", Vector3(0, 4.15, -WALL_IN + 0.1), Look.serif_bold(), 100, Look.EGG_GOLD)

# --- spawn rooms ---------------------------------------------------------------

static func _library(root: Node3D, at: Vector3) -> void:
	var c := Vector3(at.x + 2.0, 0.0, at.z - 2.0) # Centre on the spawned crowd.
	var rug := Look.part(root, Look.box(Vector3(7.0, 0.03, 6.4)), Look.mat(Color(0.42, 0.08, 0.1), 0.95), c + Vector3(0, 0.02, 0))
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gold := Look.mat(Look.EGG_GOLD, 0.6, 0.3)
	var navy := Look.mat(Color(0.1, 0.12, 0.3), 0.95)
	Look.part(root, Look.box(Vector3(6.2, 0.035, 5.6)), navy, c + Vector3(0, 0.025, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.part(root, Look.box(Vector3(5.6, 0.04, 5.0)), Look.mat(Color(0.42, 0.08, 0.1), 0.95), c + Vector3(0, 0.03, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var medallion := Look.part(root, Look.cylinder(0.9, 0.9, 0.045, 24), gold, c + Vector3(0, 0.035, 0))
	medallion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bookshelf(root, "W", at.z - 1.5, 6.0, 3, Color(0.4, 0.24, 0.12))
	# A reading lamp.
	var lamp := Node3D.new()
	lamp.position = Vector3(-18.6, 0, at.z + 3.6)
	root.add_child(lamp)
	Look.part(lamp, Look.cylinder(0.04, 0.04, 1.8, 8), Look.mat(Color(0.7, 0.55, 0.2), 0.3, 0.9), Vector3(0, 0.9, 0))
	Look.part(lamp, Look.cylinder(0.18, 0.4, 0.4, 12), Look.mat(Color(0.2, 0.45, 0.25), 0.6, 0.0, Color(1, 0.85, 0.5), 0.6), Vector3(0, 1.9, 0))
	_omni(root, Vector3(-18.2, 2.2, at.z + 3.6), Color(1, 0.85, 0.55), 1.0, 6.0)
	var l := _label(root, "THE LIBRARY", c + Vector3(0, 0.06, 3.9), Look.serif_bold(), 110, Look.EGG_GOLD, true)
	l.outline_modulate = Color(0.1, 0.06, 0.0, 0.9)

static func _gym(root: Node3D, at: Vector3) -> void:
	var c := Vector3(at.x, 0.0, at.z)
	var mat := Look.part(root, Look.box(Vector3(6.5, 0.04, 4.6)), Look.mat(Color(0.15, 0.3, 0.7), 0.9), c + Vector3(0, 0.02, 0.4))
	mat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var white := Look.mat(Color(0.95, 0.95, 0.95), 0.8)
	for side in [-1.0, 1.0]:
		Look.part(root, Look.box(Vector3(6.5, 0.05, 0.12)), white, c + Vector3(0, 0.03, 0.4 + side * 2.2))
		Look.part(root, Look.box(Vector3(0.12, 0.05, 4.6)), white, c + Vector3(side * 3.2, 0.03, 0.4))
	# Corner turnbuckles: one red corner, one blue.
	for corner in [Vector3(-3.2, 0, -1.8), Vector3(3.2, 0, -1.8)]:
		var col := Look.MEAT_RED if corner.x < 0 else Color(0.2, 0.35, 0.9)
		Look.part(root, Look.cylinder(0.12, 0.12, 1.4, 10), Look.mat(Color(0.75, 0.75, 0.78), 0.3, 0.9), c + corner + Vector3(0, 0.7, 0))
		Look.part(root, Look.box(Vector3(0.32, 0.5, 0.32)), Look.mat(col, 0.6), c + corner + Vector3(0, 1.15, 0))
	# Dumbbells.
	var iron := Look.mat(Color(0.15, 0.15, 0.17), 0.4, 0.7)
	for k in 2:
		var d := Node3D.new()
		d.position = c + Vector3(-4.3, 0.18, -0.5 + k * 1.1)
		root.add_child(d)
		Look.part(d, Look.cylinder(0.05, 0.05, 1.0, 8), iron, Vector3.ZERO, Vector3(0, 0, 90))
		for s in [-0.42, 0.42]:
			Look.part(d, Look.cylinder(0.18, 0.18, 0.14, 12), iron, Vector3(s, 0, 0), Vector3(0, 0, 90))
	var l := _label(root, "THE GYM", c + Vector3(0, 0.07, 2.0), Look.punch(), 130, Color(1, 0.3, 0.25), true)
	l.outline_modulate = Color(0.1, 0.0, 0.0, 0.9)
