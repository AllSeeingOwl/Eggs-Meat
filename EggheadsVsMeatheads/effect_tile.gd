extends Area3D
## A stealth-learning floor tile.
##   ALLEGRO  (music):   Eggheads standing here move faster.
##   OBSIDIAN (geology): Eggheads standing here ignore the Meathead's belly-flop slam.
##   ADAGIO   (music):   Eggheads standing here are slow but heavy: they can't be
##                       grabbed, and a charging Meathead bounces off them.
##   PIANO    (music):   Eggheads standing here are hushed (faded): the Meathead
##                       AI can't find them and nobody can grab them. A blind
##                       charge or belly-flop still hurts.

enum Kind { ALLEGRO, OBSIDIAN, ADAGIO, PIANO }

@export var kind: Kind = Kind.ALLEGRO
@export var speed_bonus: float = 1.8
@export var adagio_speed: float = 0.5

func _ready() -> void:
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	var label := $Label3D as Label3D
	var col: Color
	var term: String
	var effect: String
	# Each tile carries a 3D icon so players can pattern-match without reading
	# (Blueprint doc: Allegro = fast-forward, Adagio = anvil).
	var icon := Node3D.new()
	icon.name = "Icon"
	icon.position = Vector3(0, 0.07, 0)
	add_child(icon)
	match kind:
		Kind.ALLEGRO:
			col = Color(0.2, 0.8, 0.35)
			term = "ALLEGRO"
			effect = "fast"
			_icon_fast_forward(icon)
		Kind.OBSIDIAN:
			col = Color(0.35, 0.2, 0.55)
			term = "OBSIDIAN"
			effect = "slam-proof"
			_icon_obsidian(icon)
		Kind.ADAGIO:
			col = Color(0.65, 0.4, 0.2)
			term = "ADAGIO"
			effect = "slow, heavy: grab-proof"
			StationLook.anvil(icon, Vector3.ZERO, 0.9)
		Kind.PIANO:
			col = Color(0.8, 0.85, 0.95)
			term = "PIANO"
			effect = "hushed: can't be found"
			_icon_piano(icon)
	# Rosetta Stone on the tile: the term, then what it does and how to say it.
	label.text = term
	label.font = Look.serif_bold()
	label.position.y = 2.05
	var say := Levels.say(term)
	if true:
		var sub := Label3D.new()
		sub.text = effect if say == "" else "%s  (%s)" % [effect, say]
		sub.font = Look.hand()
		sub.font_size = 64
		sub.pixel_size = 0.012
		sub.outline_size = 14
		sub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sub.no_depth_test = true
		sub.modulate = Color(1, 0.93, 0.75)
		sub.position = label.position + Vector3(0, -0.6, 0)
		add_child(sub)
	$MeshInstance3D.material_override = StationLook.pad_material(col, 2.0, true)

func _icon_fast_forward(icon: Node3D) -> void:
	var m := Look.mat(Color(0.85, 1, 0.85), 0.4, 0.0, Color(0.4, 1, 0.5), 1.2)
	for k in 2:
		var p := PrismMesh.new()
		p.size = Vector3(1.1, 1.1, 0.12)
		# A prism lying flat with its point toward +X: the >> of fast-forward.
		Look.part(icon, p, m, Vector3(-0.45 + k * 0.85, 0.08, 0), Vector3(-90, 0, -90))

func _icon_obsidian(icon: Node3D) -> void:
	var glass := Look.mat(Color(0.08, 0.04, 0.12), 0.05, 0.6)
	var spots := [Vector3(0, 0, 0), Vector3(0.45, 0, 0.3), Vector3(-0.4, 0, 0.25), Vector3(0.1, 0, -0.45)]
	for i in spots.size():
		var h := 1.1 - i * 0.2
		var c := Look.part(icon, Look.cylinder(0.0, 0.22, h, 5), glass, spots[i] + Vector3(0, h / 2.0, 0), Vector3(Look.rng.randf_range(-12, 12), i * 40.0, Look.rng.randf_range(-12, 12)))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _icon_piano(icon: Node3D) -> void:
	var white := Look.mat(Color(0.97, 0.97, 0.95), 0.3)
	var black := Look.mat(Color(0.05, 0.05, 0.06), 0.3)
	for k in 7:
		Look.part(icon, Look.box(Vector3(0.24, 0.08, 1.2)), white, Vector3(-0.78 + k * 0.26, 0.04, 0))
	for k in [0, 1, 3, 4, 5]:
		Look.part(icon, Look.box(Vector3(0.14, 0.1, 0.7)), black, Vector3(-0.65 + k * 0.26, 0.1, -0.25))

func _on_enter(body: Node) -> void:
	if not body.has_method("is_egghead"):
		return
	match kind:
		Kind.ALLEGRO: body.speed_multiplier = speed_bonus
		Kind.OBSIDIAN: body.slam_immune = true
		Kind.ADAGIO:
			body.speed_multiplier = adagio_speed
			body.anchored = true
		Kind.PIANO: body.set_hushed(true)

func _on_exit(body: Node) -> void:
	if not body.has_method("is_egghead"):
		return
	match kind:
		Kind.ALLEGRO: body.speed_multiplier = 1.0
		Kind.OBSIDIAN: body.slam_immune = false
		Kind.ADAGIO:
			body.speed_multiplier = 1.0
			body.anchored = false
		Kind.PIANO: body.set_hushed(false)
