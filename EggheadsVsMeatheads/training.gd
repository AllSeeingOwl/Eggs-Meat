class_name Training
extends Node
## The guided first round, in Riff-Raff Records. A coach card walks a new
## player through the core loop one step at a time, and each step waits until
## they have actually done it:
##   1. walk to the turntable under the arrow (WASD)
##   2. let it spin up, type the term (and read what the word means)
##   3. get grabbed, wriggle free     (mash WASD)
##   4. sidestep a charge
##   5. ready: Enter starts the real round (the clock, the bots and the AI)
## The round clock is frozen, the other Eggheads wait in the Library, and the
## Meathead only does what the current step needs. Tab skips to the real round.

signal finished

const DONE_FILE := "user://evm.cfg"

enum Step { WALK, TYPE, GRAB, CHARGE, READY }

var game: Node
var step: int = Step.WALK
var table: Node3D ## The turntable the lesson uses.
var _arrow: Node3D
var _card: PanelContainer
var _title: Label
var _body: Label
var _count: Label
var _t := 0.0 ## Seconds in the current step.
var _was_held := false
var _charged := false
var _meat_start: Vector3
var _spin_rate := 0.0
var _scored_at := -1.0
var _moves: Array = [] ## [body, position]: applied in _physics_process.
var _finishing := false

## Move a body. Done on the next physics tick (like the game's own respawn):
## a position set outside the physics step can be overwritten by it.
func _move(body: Node3D, pos: Vector3) -> void:
	_moves.append([body, pos])

## Has this browser / machine finished (or skipped) training before?
static func done_before() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(DONE_FILE) == OK and cfg.get_value("training", "done", false)

static func mark_done() -> void:
	var cfg := ConfigFile.new()
	cfg.load(DONE_FILE)
	cfg.set_value("training", "done", true)
	cfg.save(DONE_FILE)

func _ready() -> void:
	game = get_parent()
	var p: Node3D = game.player
	# The lesson's turntable: the frontmost one, the biggest on screen and easy to spot.
	for t in get_tree().get_nodes_in_group("turntable"):
		if table == null or t.global_position.z > table.global_position.z:
			table = t
	_spin_rate = table.spin_per_egg
	table.spin_per_egg = 0.3 # Alone it would take 20 s to spin up; keep the lesson brisk.
	# Classmates wait in the Library until the real round.
	for e in get_tree().get_nodes_in_group("egghead"):
		if not e.is_player:
			e.process_mode = Node.PROCESS_MODE_DISABLED
	# The Meathead dozes a short walk from the lesson.
	var m: Node3D = game.meathead
	_meat_start = m.global_position
	var away := (table.global_position - p.global_position)
	away.y = 0
	var doze := table.global_position + away.normalized() * 6.0
	doze.x = clampf(doze.x, -14.0, 14.0)
	doze.z = clampf(doze.z, -14.0, 14.0)
	_move(m, Vector3(doze.x, m.global_position.y, doze.z))
	m.scripted_intent = _meat_intent
	game._overlay_timer = 0.0
	game._flash_timer = 0.0
	game._hud_help.visible = false
	_build_arrow()
	_build_card()
	_enter(Step.WALK)

func _exit_tree() -> void:
	if game and is_instance_valid(game.meathead):
		game.meathead.scripted_intent = null

# --- Steps ---------------------------------------------------------------------

func _enter(s: int) -> void:
	step = s
	_t = 0.0
	match s:
		Step.WALK:
			_say("Welcome to the studio!", "You're the gold egg in the mortarboard.  Walk with  W A S D  to the turntable under the arrow.")
		Step.TYPE:
			_say("Spin it, then spell it", "Standing on a turntable spins it up (more eggs spin it faster). When the word appears, type it. A typo starts the word again.")
		Step.GRAB:
			_say("Uh-oh: the Meathead!", "He wants to stop the music. If he grabs you, mash  W A S D  to wriggle free!")
		Step.CHARGE:
			_charged = false
			_say("Watch out for the charge", "He charges in a straight line, and a hit CRACKS you (you'd respawn in the Library). Step out of the way!")
		Step.READY:
			_say("You're ready!", "The real round: play 6 records before the clock runs out. Your classmates help, and the Meathead plays for real.\n\nPress  ENTER  to start.")
	_count.text = "STEP %d OF %d  ·  TAB SKIPS" % [s + 1, Step.size()]

func _process(delta: float) -> void:
	_t += delta
	game.time_left = game.round_time # The clock waits for the lesson.
	var p: Node3D = game.player
	var m: Node3D = game.meathead
	_arrow.visible = step in [Step.WALK, Step.TYPE]
	_arrow.global_position = table.global_position + Vector3(0, 5.2 + 0.4 * sin(_t * 4.0), 0)
	_arrow.rotate_y(delta * 2.0)
	# Top-left, under the HUD bar: clear of the lesson turntable (front right),
	# the game's word cards (top centre) and its prompt bar (bottom).
	_card.reset_size()
	_card.position = Vector2(16, 58)
	# The game's own cards (like a word's meaning) are the lesson while they show.
	_card.visible = game._flash_timer <= 0.0
	match step:
		Step.WALK:
			if _on_table(p):
				_enter(Step.TYPE)
		Step.TYPE:
			if game.score >= 1:
				if _scored_at < 0.0:
					_scored_at = _t
					_say("That's a record!", "Every word comes with its meaning and how to say it, like the card you just read.")
				elif _t - _scored_at > 1.0 and game._flash_timer <= 0.0:
					_enter(Step.GRAB)
		Step.GRAB:
			if p.is_held:
				_was_held = true
				_say("Wriggle!", "Mash  W A S D  as fast as you can!")
			elif _was_held and _t > 0.5:
				_was_held = false
				_say("Free!", "Nice. He's winded for a moment...")
				_enter_later(Step.CHARGE, 1.8)
			elif not _was_held and _t > 12.0:
				_say("Slippery!", "You kept away from him. If he ever does grab you, mash  W A S D.")
				_enter_later(Step.CHARGE, 2.5)
		Step.CHARGE:
			if _charged and not m.is_charging and _t > 0.5:
				if p.is_cracked:
					_say("CRACK!", "He got you, but that's fine: you respawn in the Library. Next time, step aside sooner.")
				else:
					_say("Dodged!", "That's how you survive the Meathead.")
				_charged = false
				_enter_later(Step.READY, 3.0)

var _pending := -1
var _pending_at := 0.0

func _enter_later(s: int, seconds: float) -> void:
	_pending = s
	_pending_at = seconds
	step = -1 # Nothing advances while we wait.
	_t = 0.0

func _physics_process(_delta: float) -> void:
	for mv in _moves:
		mv[0].global_position = mv[1]
		mv[0].linear_velocity = Vector3.ZERO
	_moves.clear()
	if _finishing:
		_finish_now()
		return
	if _pending >= 0 and _t >= _pending_at:
		var s := _pending
		_pending = -1
		_enter(s)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skip_training") or (step == Step.READY and
			(event.is_action_pressed("ui_accept") or event.is_action_pressed("meathead_charge"))):
		get_viewport().set_input_as_handled()
		finish()

## Hand over to the real round: everyone back to their places, the AI on.
## (Takes effect on the next physics tick, where the moves stick.)
func finish() -> void:
	_finishing = true

func _finish_now() -> void:
	mark_done()
	table.spin_per_egg = _spin_rate
	for t in get_tree().get_nodes_in_group("turntable"):
		if not t.is_typing():
			t.spin = 0.0
	for e in get_tree().get_nodes_in_group("egghead"):
		e.process_mode = Node.PROCESS_MODE_INHERIT
	var p: Node3D = game.player
	if p.is_typing:
		for t in get_tree().get_nodes_in_group("station"):
			if t.is_typing() and t.active_egghead == p:
				t.stop_typing()
	var m: Node3D = game.meathead
	if m.held_object:
		m.release()
	m.scripted_intent = null
	m.ai_enabled = true
	for body_pos in [[m, _meat_start], [p, game.LIBRARY_SPAWN]]:
		body_pos[0].global_position = body_pos[1]
		body_pos[0].linear_velocity = Vector3.ZERO
	game.score = 0
	game.heat = 0
	game.start_round("NONE")
	finished.emit()
	queue_free()

# --- The Meathead's part ------------------------------------------------------

func _meat_intent(_delta: float) -> Dictionary:
	var i := {"move": Vector3.ZERO, "charge": false, "grab": false, "grease": false, "flop": false, "any_input": false}
	var m: Node3D = game.meathead
	var p: Node3D = game.player
	var to := p.global_position - m.global_position
	to.y = 0
	match step:
		Step.GRAB:
			if m.held_object == null and not _was_held and m.stun_timer <= 0.0:
				if to.length() > m.grab_range - 0.6:
					i.move = to.normalized()
				else:
					i.grab = true
		Step.CHARGE:
			# Square up from a few metres away, pause so it can be read, then go.
			if not _charged:
				if to.length() < 6.0 and _t < 1.0:
					i.move = -to.normalized() # Back off to give room to react.
				elif _t > 2.2 and m.cooldown_timer <= 0.0 and m.stun_timer <= 0.0:
					m.facing = to.normalized()
					m.start_charge(to.normalized())
					_charged = true
	return i

func _on_table(p: Node3D) -> bool:
	return table.trigger_area.get_overlapping_bodies().has(p)

# --- Presentation -------------------------------------------------------------

func _build_arrow() -> void:
	_arrow = Node3D.new()
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.1
	mesh.bottom_radius = 0.0
	mesh.height = 2.0
	cone.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Look.EGG_GOLD
	mat.emission_enabled = true
	mat.emission = Look.EGG_GOLD
	mat.emission_energy_multiplier = 1.2
	cone.material_override = mat
	_arrow.add_child(cone)
	game.add_child(_arrow)

func _build_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Look.PARCHMENT, 0.96)
	sb.border_color = Look.PARCHMENT_EDGE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 20; sb.content_margin_right = 20
	sb.content_margin_top = 12; sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	_card.add_theme_stylebox_override("panel", sb)
	layer.add_child(_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_card.add_child(v)
	_count = Label.new()
	_count.add_theme_font_override("font", Look.serif())
	_count.add_theme_font_size_override("font_size", 15)
	_count.add_theme_color_override("font_color", Look.PARCHMENT_EDGE)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(_count)
	_title = Label.new()
	_title.add_theme_font_override("font", Look.serif_bold())
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", Look.INK)
	v.add_child(_title)
	_body = Label.new()
	_body.add_theme_font_size_override("font_size", 19)
	_body.add_theme_color_override("font_color", Look.INK)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(330, 0)
	v.add_child(_body)

func _say(title: String, body: String) -> void:
	_title.text = title
	_body.text = body
	_card.reset_size()
