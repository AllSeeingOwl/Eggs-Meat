extends Area3D
## Meathead grease: Eggheads that touch it lose all traction and slide.
## As INK (sprayed by a jammed printing press) it slows them down instead.

@export var duration: float = 10.0
@export var is_ink: bool = false

func _ready() -> void:
	if is_ink:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.08, 0.4)
		mat.roughness = 0.1
		for c in get_children():
			if c is MeshInstance3D:
				c.material_override = mat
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
