extends Area3D
## Meathead grease: Eggheads that touch it lose all traction and slide.
## As INK (sprayed by a jammed printing press) it slows them down instead.

@export var duration: float = 10.0
@export var is_ink: bool = false

func _ready() -> void:
	# A glossy slick (engine-oil brown, or printer's-ink blue) with a lumpy edge.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.1, 0.08, 0.4, 0.9) if is_ink else Color(0.2, 0.14, 0.04, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic = 0.35
	mat.metallic_specular = 1.0
	var radius := 3.0
	for c in get_children():
		if c is MeshInstance3D:
			c.material_override = mat
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if c.mesh is CylinderMesh:
				radius = (c.mesh as CylinderMesh).top_radius
	for k in 6:
		var a := TAU * k / 6.0 + Look.rng.randf_range(-0.4, 0.4)
		var blob := Look.part(self, Look.cylinder(1.0, 1.0, 0.04, 20), mat,
			Vector3(cos(a), 0, sin(a)) * radius * Look.rng.randf_range(0.75, 0.95))
		blob.scale = Vector3.ONE * Look.rng.randf_range(0.5, 0.9)
		blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var timer := Timer.new()
	timer.wait_time = duration
	timer.one_shot = true
	timer.autostart = true
	timer.timeout.connect(_on_timeout)
	add_child(timer)

func _apply(body: Node, on: bool) -> void:
	if is_ink and body.has_method("set_inked"):
		body.set_inked(on)
	elif not is_ink and body.has_method("set_greased"):
		body.set_greased(on)

func _on_body_entered(body: Node) -> void:
	_apply(body, true)

func _on_body_exited(body: Node) -> void:
	_apply(body, false)

func _on_timeout() -> void:
	for body in get_overlapping_bodies():
		_apply(body, false)
	queue_free()
