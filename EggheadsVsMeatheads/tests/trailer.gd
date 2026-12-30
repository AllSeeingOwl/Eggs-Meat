extends SceneTree
## Records the README gameplay video: a directed ~35 s tour of the title
## screen and the three levels, played by the real game (real movement,
## typing, AI and effects), with captions. Saves one PNG per frame at 30 fps;
## ci/make_trailer.sh turns them into docs/trailer.mp4 and a shorter docs/trailer.gif.
## Needs a real renderer, like tests/screenshots.gd:
##
##   OUT=/tmp/frames xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##     --resolution 1280x720 --fixed-fps 30 -s res://tests/trailer.gd
##
## SEGMENTS=music,foundry records only some segments (for quick previews).

const FPS := 30
const SEGMENTS := ["title", "music", "foundry", "press", "end"]

var main: Node
var out := ""
var frame := 0
var caption: Label
var caption_panel: PanelContainer
var layer: CanvasLayer
## Camera direction: glide after this node, keeping cam_offset from it.
var cam_follow: Node3D = null
var cam_offset := Vector3(0, 8.5, 8.0)
var _cam_look := Vector3.ZERO

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	out = OS.get_environment("OUT")
	if out == "":
		out = ProjectSettings.globalize_path("user://trailer")
	DirAccess.make_dir_recursive_absolute(out)
	for f in DirAccess.get_files_at(out):
		if f.ends_with(".png"):
			DirAccess.remove_absolute(out.path_join(f))
	_build_caption()
	var only := OS.get_environment("SEGMENTS").split(",", false)
	for s in SEGMENTS:
		if only.is_empty() or only.has(s):
			print("segment %s %d" % [s, frame]) # ci/make_trailer.sh cuts the GIF from these.
			await call("seg_" + s)
			await _unload()
	print("segment done %d" % frame)
	print("Trailer: %d frames saved to %s" % [frame, out])
	quit(0)

# --- Recording helpers --------------------------------------------------------

## Advance the game n frames, saving each one.
func rec(seconds: float) -> void:
	for i in int(round(seconds * FPS)):
		_steer_camera()
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out.path_join("%05d.png" % frame))
		frame += 1

func _steer_camera() -> void:
	if main == null or cam_follow == null or not is_instance_valid(cam_follow):
		return
	var cam: Camera3D = main.camera
	var at := cam_follow.global_position
	at.y = 0.6
	cam.global_position = cam.global_position.lerp(at + cam_offset, 0.07)
	_cam_look = _cam_look.lerp(at, 0.09)
	cam.look_at(_cam_look)

## Start the camera gliding after a node (from wherever it is now).
func follow(node: Node3D, offset := Vector3(0, 8.5, 8.0)) -> void:
	if cam_follow == null:
		var cam: Camera3D = main.camera
		_cam_look = cam.global_position + -cam.global_transform.basis.z * 20.0
	cam_follow = node
	cam_offset = offset

## Advance without recording (setting a scene up off camera).
func skip(seconds: float) -> void:
	for i in int(round(seconds * FPS)):
		await process_frame

func load_level(scene: String, title := false) -> void:
	Engine.set_meta(&"evm_skip_title_once", false)
	Engine.set_meta(&"evm_last_firewall", "NONE")
	paused = false
	main = load(scene).instantiate()
	main.show_title = title
	main.switch_scenes = false
	main.rng_seed = 3
	root.add_child(main)
	await skip(0.1)
	if not title:
		main._overlay_timer = 0.0 # The control card would cover the action.
		main._flash_timer = 0.0
		main._hud_help.visible = false # Too small to read in a video; the captions explain.

func _unload() -> void:
	cam_follow = null
	_release_keys()
	say("")
	if main:
		main.queue_free()
		main = null
	await process_frame
	await process_frame

func _build_caption() -> void:
	layer = CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	caption_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Look.INK, 0.82)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 26; sb.content_margin_right = 26
	sb.content_margin_top = 10; sb.content_margin_bottom = 12
	sb.border_color = Look.EGG_GOLD
	sb.set_border_width_all(2)
	caption_panel.add_theme_stylebox_override("panel", sb)
	caption_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caption_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caption_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caption_panel.position.y -= 64
	layer.add_child(caption_panel)
	caption = Label.new()
	caption.add_theme_font_override("font", Look.serif_bold())
	caption.add_theme_font_size_override("font_size", 30)
	caption.add_theme_color_override("font_color", Look.PARCHMENT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_panel.add_child(caption)
	say("")

func say(text: String) -> void:
	caption.text = text
	caption_panel.visible = text != ""
	# Re-centre after the text changes width.
	caption_panel.reset_size()
	caption_panel.position.x = (1280 - caption_panel.size.x) / 2.0
	caption_panel.position.y = 720 - 64 - caption_panel.size.y

# --- Driving the game like a player would -------------------------------------

const EGG_KEYS := ["egghead_move_left", "egghead_move_right", "egghead_move_up", "egghead_move_down"]
const MEAT_KEYS := ["meathead_move_left", "meathead_move_right", "meathead_move_up", "meathead_move_down"]

func _press_dir(keys: Array, d: Vector3) -> void:
	d.y = 0
	d = d.normalized()
	for k in keys:
		Input.action_release(k)
	if d.x < -0.1: Input.action_press(keys[0], -d.x)
	if d.x > 0.1: Input.action_press(keys[1], d.x)
	if d.z < -0.1: Input.action_press(keys[2], -d.z)
	if d.z > 0.1: Input.action_press(keys[3], d.z)

func _release_keys() -> void:
	for k in EGG_KEYS + MEAT_KEYS:
		Input.action_release(k)

## Walk a body (the player with WASD, or the Meathead with the arrows) to a
## point, recording as it goes.
func walk(body: Node3D, keys: Array, to: Vector3, max_seconds := 4.0, near := 0.6) -> void:
	for i in int(max_seconds * FPS):
		var d := to - body.global_position
		d.y = 0
		if d.length() < near:
			break
		_press_dir(keys, d)
		await rec(1.0 / FPS)
	for k in keys:
		Input.action_release(k)

## Type at a station letter by letter, like a quick typist.
func type_word(station: Node3D, word: String, cps := 7.0) -> void:
	for c in word:
		if not station.is_typing():
			return
		station.type_char(c)
		await rec(1.0 / cps)

## Of the candidate points, the one farthest from any effect tile (eggs on
## Adagio or Obsidian are charge- and flop-proof, which would spoil the shot).
func open_floor(candidates: Array) -> Vector3:
	var tiles := main.get_children().filter(func(n): return n.name.ends_with("Tile"))
	var best: Vector3 = candidates[0]
	var best_d := -1.0
	for c in candidates:
		if absf(c.x) > 14.0 or absf(c.z) > 14.0:
			continue
		var d := 1e9
		for t in tiles:
			d = minf(d, Vector2(c.x, c.z).distance_to(Vector2(t.global_position.x, t.global_position.z)))
		if d > best_d:
			best_d = d
			best = c
	return best

func calm_meathead() -> void:
	main.meathead.ai_enabled = false
	main.meathead.linear_velocity = Vector3.ZERO

# --- Segments -----------------------------------------------------------------

func seg_title() -> void:
	await load_level("res://music.tscn", true)
	await skip(0.5)
	await rec(2.6)

func seg_music() -> void:
	await load_level("res://music.tscn")
	await skip(2.0) # Let the bots spread out.
	var tables := get_nodes_in_group("turntable")
	var t: Node3D = tables[2]
	t.spin = 1.0 # The crowd has already spun this record up.
	var p: Node3D = main.player
	p.global_position = t.global_position + Vector3(5.0, 0.7, 3.5)
	p.linear_velocity = Vector3.ZERO
	calm_meathead() # Keep the scoring moment (and its meaning card) uninterrupted.
	main.meathead.global_position = t.global_position + Vector3(-5.0, 1, -3.0)
	follow(p, Vector3(0, 9.0, 8.5))
	say("Eggheads score by typing real terms at stations...")
	await walk(p, EGG_KEYS, t.global_position + Vector3(1.3, 0.7, 0.6), 3.0, 0.5)
	for i in 30:
		if t.is_typing(): break
		await rec(1.0 / FPS)
	await rec(0.4)
	await type_word(t, t.target_phrase, 6.0)
	say("...and every one comes with its meaning and how to say it.")
	await rec(3.2)

func seg_foundry() -> void:
	await load_level("res://main.tscn")
	await skip(1.5)
	calm_meathead()
	var m: Node3D = main.meathead
	var eggs := get_nodes_in_group("egghead").filter(func(e): return not e.is_player)
	var a: Node3D = eggs[0]
	var b: Node3D = eggs[1]
	m.global_position = Vector3(6, 1, 2)
	a.global_position = Vector3(9.5, 0.7, 3.5); a.linear_velocity = Vector3.ZERO
	a.process_mode = Node.PROCESS_MODE_DISABLED
	# A knot of eggs in the open, for the belly-flop finale (placed now, off the
	# recording, so nobody pops into view later; a placement only sticks while paused).
	var grid := []
	for gx in range(-8, 9, 2):
		for gz in range(-8, 9, 2):
			grid.append(Vector3(gx, 0, gz))
	var crowd_c := open_floor(grid)
	var crowd := eggs.slice(2, 6)
	for i in crowd.size():
		var e: Node3D = crowd[i]
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.global_position = crowd_c + Vector3(cos(i * TAU / 4 + 0.4) * 1.3, 0.7, sin(i * TAU / 4 + 0.4) * 1.3)
		e.linear_velocity = Vector3.ZERO
	# The egg to charge, waiting near where the yeet leaves the Meathead.
	var after_yeet := Vector3(8, 1, 3)
	var spots := []
	for k in 8:
		var sp := after_yeet + Vector3(cos(k * TAU / 8) * 4.5, 0, sin(k * TAU / 8) * 4.5)
		if absf(sp.x) < 10.0 and absf(sp.z) < 10.0 and sp.distance_to(crowd_c) > 4.0:
			spots.append(sp)
	var spot := open_floor(spots if not spots.is_empty() else [Vector3(4, 0, 6)])
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.global_position = Vector3(spot.x, 0.7, spot.z); b.linear_velocity = Vector3.ZERO
	await skip(1.0 / FPS)
	follow(m, Vector3(0, 8.0, 8.0))
	say("The Meathead hunts them down: grab...")
	await walk(m, MEAT_KEYS, a.global_position, 2.0, 2.2)
	a.process_mode = Node.PROCESS_MODE_INHERIT
	m.grab(a)
	await rec(0.9)
	say("...yeet into the wall...")
	m.yeet(Vector3(1, 0, 0.25).normalized())
	await rec(1.6)
	# Charge a second egg: a cracked egg bursts and respawns in the Library.
	say("...charge...")
	await rec(0.4)
	m.cooldown_timer = 0.0
	m.start_charge((b.global_position - m.global_position).normalized())
	b.process_mode = Node.PROCESS_MODE_INHERIT
	await rec(1.8)
	# Lumber over to the crowd waiting in the open.
	say("...and belly-flop.")
	await walk(m, MEAT_KEYS, crowd_c, 3.0, 1.0)
	for e in crowd:
		e.process_mode = Node.PROCESS_MODE_INHERIT
	m.stun_timer = 0.0
	m.flop_cooldown_timer = 0.0
	await rec(0.4)
	m.belly_flop()
	await rec(2.2)

func seg_press() -> void:
	await load_level("res://press.tscn")
	await skip(1.0)
	calm_meathead()
	main.meathead.global_position = Vector3(-12, 1, 10)
	var press: Node3D = get_nodes_in_group("chase")[0]
	# Off camera: the crew has printed the first pamphlet (a press term at the
	# lever) and set the last one's type in the chase (LIGATURE at the anvil).
	# Count those words as typed, so the end screen's word list matches.
	main.score = main.goal - 1
	main.learn("PLATEN")
	main.learn("LIGATURE")
	for bl in get_nodes_in_group("type_block"):
		if bl.needs_mortise():
			bl.mortise()
	var halves := get_nodes_in_group("type_block").filter(func(x): return x.is_ligature_half())
	if halves.size() == 2:
		press.fuse(halves[0], halves[1], Vector3.ZERO)
		await skip(0.05)
	for bl in get_nodes_in_group("type_block"):
		if not bl.is_set:
			bl.global_position = press.chase_area.global_position
			bl.linear_velocity = Vector3.ZERO
			await skip(0.07)
	var lever: Node3D = press.lever
	var p: Node3D = main.player
	p.global_position = lever.global_position + Vector3(4.0, 0.7, 3.0)
	p.linear_velocity = Vector3.ZERO
	follow(p, Vector3(0, 9.0, 8.5))
	say("Each level teaches a subject. This one: printing.")
	await walk(p, EGG_KEYS, lever.global_position + Vector3(1.4, 0.7, 0.4), 3.0, 0.5)
	for i in 30:
		if lever.is_typing(): break
		await rec(1.0 / FPS)
	await rec(0.3)
	await type_word(lever, lever.target_phrase, 6.0)
	say("")
	await rec(3.2)

func seg_end() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.06, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	bg.add_child(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	for part in [["EGGHEADS", Look.serif_bold(), Look.EGG_GOLD, 72], ["vs", Look.hand(), Look.PARCHMENT, 56], ["MEATHEADS", Look.punch(), Look.MEAT_RED, 84]]:
		var l := Label.new()
		l.text = part[0]
		l.add_theme_font_override("font", part[1])
		l.add_theme_color_override("font_color", part[2])
		l.add_theme_font_size_override("font_size", part[3])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
	for line in [["Play it in your browser", Look.hand(), 40, Look.PARCHMENT], ["allseeingowl.github.io/Eggs-Meat", Look.serif(), 34, Look.EGG_GOLD]]:
		var l := Label.new()
		l.text = line[0]
		l.add_theme_font_override("font", line[1])
		l.add_theme_font_size_override("font_size", line[2])
		l.add_theme_color_override("font_color", line[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	await rec(3.0)
	bg.queue_free()
