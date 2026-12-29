class_name Fx
## One-shot visual effects. Each builds a few nodes under `parent`, animates
## them with tweens or CPU particles, and frees them when done.
##   crack_burst  - a cracked Egghead bursts into confetti, shell shards and
##                  floating letter "Knowledge Particles" (from the Blueprint doc)
##   shockwave    - expanding ground ring (belly-flop, FORTISSIMO, press slam)
##   sparks       - hot sparks (tempering, sawing, fusing)
##   notes        - music notes rising (a record plays)
##   pamphlet     - a printed sheet flies off the press
##   popup        - a big comic word in the world ("SPLAT!", "YEET!")

static var enabled := true ## Tests may switch effects off; they're cosmetic.

static func _ok(parent: Node) -> bool:
	return enabled and parent != null and parent.is_inside_tree()

static func _free_after(node: Node, seconds: float) -> void:
	node.get_tree().create_timer(seconds, false).timeout.connect(node.queue_free)

static func _fade_mat(color: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = Color(color, 1.0)
		m.emission_energy_multiplier = emission
	return m

## A one-shot burst of small coloured pieces with gravity, bouncing to rest on
## the floor. Hand-rolled on a MultiMesh rather than CPUParticles3D: Godot
## 4.2's CPUParticles3D draws from the engine's global RNG, which would shift
## the seeded gameplay (bots, AI) every time an egg cracks. This uses Look.rng.
static func _particles(parent: Node, pos: Vector3, mesh: Mesh, amount: int, life: float, speed: Vector2, gravity: float, colors: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = amount
	var vel: Array[Vector3] = []
	var axis: Array[Vector3] = []
	var spin: Array[float] = []
	var size: Array[float] = []
	for i in amount:
		var a := Look.rng.randf() * TAU
		var tilt := Look.rng.randf_range(0.0, deg_to_rad(70.0))
		var dir := Vector3(sin(tilt) * cos(a), cos(tilt), sin(tilt) * sin(a))
		vel.append(dir * Look.rng.randf_range(speed.x, speed.y))
		axis.append(Vector3(Look.rng.randf_range(-1, 1), Look.rng.randf_range(-1, 1), Look.rng.randf_range(-1, 1)).normalized())
		spin.append(Look.rng.randf_range(-9.4, 9.4))
		size.append(Look.rng.randf_range(0.6, 1.2))
		mm.set_instance_color(i, colors[Look.rng.randi() % colors.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmi.material_override = m
	parent.add_child(mmi)
	mmi.global_position = pos
	var floor_y := 0.03 - pos.y # Local height of the arena floor.
	var step := func(t: float) -> void:
		for i in amount:
			var p := vel[i] * t + Vector3(0, -0.5 * gravity * t * t, 0)
			var landed := p.y < floor_y
			if landed:
				p.y = floor_y
			var b := Basis(axis[i], spin[i] * (minf(t, 0.6) if landed else t)).scaled(Vector3.ONE * size[i])
			mm.set_instance_transform(i, Transform3D(b, p))
	step.call(0.0)
	parent.get_tree().create_tween().tween_method(step, 0.0, life, life)
	_free_after(mmi, life + 0.1)
	return mmi

static func crack_burst(parent: Node, pos: Vector3) -> void:
	if not _ok(parent):
		return
	_particles(parent, pos + Vector3(0, 0.4, 0), Look.box(Vector3(0.12, 0.02, 0.08)), 36, 1.6, Vector2(4, 8), 9.0,
		[Color(1, 0.3, 0.35), Color(1, 0.85, 0.2), Color(0.35, 0.8, 1), Color(0.5, 1, 0.5), Color(0.9, 0.5, 1)])
	_particles(parent, pos + Vector3(0, 0.3, 0), Look.box(Vector3(0.16, 0.04, 0.12)), 10, 1.0, Vector2(3, 5), 14.0,
		[Look.EGG_SHELL, Color(0.9, 0.85, 0.75)])
	# Knowledge Particles: letters drift up out of the broken shell.
	var tree := parent.get_tree()
	for i in 6:
		var l := Label3D.new()
		l.text = char(65 + Look.rng.randi() % 26)
		l.font = Look.serif_bold()
		l.font_size = 72
		l.outline_size = 12
		l.pixel_size = 0.01
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.modulate = Color(Look.EGG_GOLD, 1.0)
		l.outline_modulate = Color(0.25, 0.15, 0.0, 1.0)
		parent.add_child(l)
		l.global_position = pos + Vector3(Look.rng.randf_range(-0.4, 0.4), 0.6, Look.rng.randf_range(-0.4, 0.4))
		var t := tree.create_tween().set_parallel()
		t.tween_property(l, "global_position", l.global_position + Vector3(Look.rng.randf_range(-1.5, 1.5), Look.rng.randf_range(2.5, 4.0), Look.rng.randf_range(-1.5, 1.5)), 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(l, "modulate:a", 0.0, 1.8).set_delay(0.6)
		t.tween_property(l, "outline_modulate:a", 0.0, 1.8).set_delay(0.6)
		_free_after(l, 2.0)

static func shockwave(parent: Node, pos: Vector3, radius: float, color: Color, seconds := 0.5) -> void:
	if not _ok(parent):
		return
	var ring := MeshInstance3D.new()
	ring.mesh = Look.torus(0.85, 1.0)
	var m := _fade_mat(Color(color, 0.85), 1.0)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = Vector3(pos.x, 0.12, pos.z)
	ring.scale = Vector3(0.3, 0.15, 0.3)
	var t := parent.get_tree().create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector3(radius, 0.15, radius), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(m, "albedo_color:a", 0.0, seconds)
	_free_after(ring, seconds + 0.1)

static func sparks(parent: Node, pos: Vector3, color := Color(1, 0.6, 0.15), amount := 24) -> void:
	if not _ok(parent):
		return
	_particles(parent, pos, Look.box(Vector3(0.05, 0.05, 0.18)), amount, 0.8, Vector2(3, 7), 12.0,
		[color, Color(1, 0.95, 0.6)])

static func _note_mesh_parent(parent: Node, pos: Vector3, color: Color) -> Node3D:
	var n := Node3D.new()
	var m := _fade_mat(color, 0.6)
	var head := MeshInstance3D.new()
	head.mesh = Look.sphere(0.16, 0.24, 10)
	head.material_override = m
	head.rotation_degrees = Vector3(0, 0, -25)
	n.add_child(head)
	var stem := MeshInstance3D.new()
	stem.mesh = Look.box(Vector3(0.04, 0.6, 0.04))
	stem.material_override = m
	stem.position = Vector3(0.13, 0.3, 0)
	n.add_child(stem)
	var flag := MeshInstance3D.new()
	flag.mesh = Look.box(Vector3(0.22, 0.06, 0.04))
	flag.material_override = m
	flag.position = Vector3(0.22, 0.56, 0)
	flag.rotation_degrees = Vector3(0, 0, -30)
	n.add_child(flag)
	parent.add_child(n)
	n.global_position = pos
	n.set_meta("mat", m)
	return n

static func notes(parent: Node, pos: Vector3, count := 5) -> void:
	if not _ok(parent):
		return
	var palette := [Color(1, 0.4, 0.8), Color(0.4, 0.9, 1), Color(1, 0.85, 0.3), Color(0.6, 1, 0.5)]
	var tree := parent.get_tree()
	for i in count:
		var n := _note_mesh_parent(parent, pos + Vector3(Look.rng.randf_range(-1, 1), 0.5, Look.rng.randf_range(-1, 1)), palette[i % palette.size()])
		var t := tree.create_tween().set_parallel()
		var drift := Vector3(Look.rng.randf_range(-1.2, 1.2), Look.rng.randf_range(2.5, 4.0), Look.rng.randf_range(-1.2, 1.2))
		t.tween_property(n, "global_position", n.global_position + drift, 1.6).set_delay(i * 0.08).set_ease(Tween.EASE_OUT)
		t.tween_property(n, "rotation:y", Look.rng.randf_range(-2.0, 2.0), 1.6)
		t.tween_property(n.get_meta("mat"), "albedo_color:a", 0.0, 1.0).set_delay(0.7 + i * 0.08)
		_free_after(n, 2.0)

static func pamphlet(parent: Node, pos: Vector3, word: String) -> void:
	if not _ok(parent):
		return
	var sheet := MeshInstance3D.new()
	sheet.mesh = Look.box(Vector3(1.4, 0.02, 1.9))
	var m := _fade_mat(Color(0.98, 0.95, 0.85), 0.2)
	sheet.material_override = m
	parent.add_child(sheet)
	sheet.global_position = pos
	var l := Label3D.new()
	l.text = word
	l.font = Look.serif_bold()
	l.font_size = 96
	l.pixel_size = 0.008
	l.modulate = Look.INK
	l.outline_size = 0
	l.rotation_degrees = Vector3(-90, 0, 0)
	l.position = Vector3(0, 0.02, 0)
	sheet.add_child(l)
	var t := parent.get_tree().create_tween().set_parallel()
	t.tween_property(sheet, "global_position", pos + Vector3(-4.0, 5.0, 1.5), 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(sheet, "rotation", Vector3(0.6, 2.5, 0.4), 1.6)
	t.tween_property(m, "albedo_color:a", 0.0, 0.6).set_delay(1.2)
	t.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(1.2)
	_free_after(sheet, 2.0)

static func popup(parent: Node, pos: Vector3, text: String, color: Color) -> void:
	if not _ok(parent):
		return
	var l := Label3D.new()
	l.text = text
	l.font = Look.punch()
	l.font_size = 120
	l.outline_size = 24
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = color
	l.outline_modulate = Color(0.08, 0.02, 0.02)
	parent.add_child(l)
	l.global_position = pos + Vector3(0, 2.2, 0)
	l.scale = Vector3.ONE * 0.3
	var t := parent.get_tree().create_tween()
	t.tween_property(l, "scale", Vector3.ONE * 1.1, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector3.ONE, 0.08)
	t.set_parallel()
	t.tween_property(l, "global_position", l.global_position + Vector3(0, 1.0, 0), 0.9).set_delay(0.2)
	t.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)
	t.tween_property(l, "outline_modulate:a", 0.0, 0.5).set_delay(0.6)
	_free_after(l, 1.3)
