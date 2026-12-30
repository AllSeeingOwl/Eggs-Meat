extends Node3D
## Round controller shared by every level (Riff-Raff Records, The Foundry of
## Force, The Steam-Powered Press). Each level scene uses this script and sets
## the exports below; level objects report progress with add_score().
##   Eggheads win by reaching `goal` before the clock runs out.
##   The Meathead wins by running out the clock; it earns Heat for chaos.
## Spawns 1 player Egghead + bots (the 10:1 ratio, scaled down) and builds the HUD.
## The first round opens on the title / level-select screen (game paused behind
## it), where you pick a level and the Meathead side picks a pre-match Firewall.
## R rematches straight away with the same Firewall; T goes back to the title.

@export var level_id: String = "foundry" ## Key into Levels.LIST.
@export var level_title: String = "THE FOUNDRY OF FORCE"
@export var round_time: float = 180.0
@export var goal: int = 5
@export var score_label: String = "IQ (blocks)" ## Short label for the HUD.
@export var score_noun: String = "Blocks tempered" ## For the end screen.
@export_multiline var intro_message: String = "Push iron blocks into the FORGE, then type to temper them!"
@export var bot_count: int = 9
@export var block_count: int = 8
@export var egghead_scene: PackedScene = preload("res://egghead.tscn")
@export var block_scene: PackedScene = preload("res://foundry_block.tscn")
@export var show_title: bool = true ## Tests turn this off to start immediately.
@export var rng_seed: int = 0 ## Non-zero = reproducible match (tests); 0 = random.
@export var switch_scenes: bool = true ## Tests turn this off: picking another level only emits level_switch_requested.

signal level_switch_requested(scene_path: String)

const LIBRARY_SPAWN := Vector3(-15, 0.7, 12) # Where Eggheads (re)spawn.

var time_left: float
var score: int = 0
var heat: int = 0
var round_active: bool = false
var round_clock: float = 0.0 ## Seconds since the round started.
var firewall: String = "NONE" ## Meathead's pre-match sabotage: "NONE" or "NO_VOWELS".
var title_screen: CanvasLayer

# Rematch state must survive a scene reload. It lives in Engine metadata rather
# than static vars: a static var keeps this script (and its preloaded scenes)
# alive past engine shutdown, which shows up as false "leaked" warnings.
const META_SKIP_TITLE := &"evm_skip_title_once"
const META_FIREWALL := &"evm_last_firewall"
const META_TRAINING := &"evm_training_once" ## Start the guided round (Riff-Raff only).
const TRAINING_LEVEL := "music"
var training: Training = null ## The guided first round, while it runs.
var winner: String = ""
var player: Node3D
## Glossary terms the player typed this round, in order: the end screen's
## "words you learned" card.
var learned: Array[String] = []
const RECAP_ROWS := 8 ## More than this and the card says "...and N more".

@onready var meathead: Node3D = $Meathead
@onready var camera: Camera3D = $Camera3D

var _hud_top: Label
var _hud_prompt: Label
var _hud_flash: Label
var _hud_help: Label
var _hud_end: Label
var _hud_keys: Label ## "R rematch  T title screen" under the end cards.
var _recap_panel: PanelContainer
var _recap_title: Label
var _recap_grid: GridContainer
var _end_box: VBoxContainer ## Result card, recap card and keys, centred together.
var _end_dim: ColorRect ## Darkens the arena behind the end screen.
var _flash_timer: float = 0.0
var _flash_panel: PanelContainer ## Parchment card behind _hud_flash.
var _top_panel: PanelContainer
var _prompt_panel: PanelContainer
var _end_panel: PanelContainer
var _overlay: Control ## Start-of-match control overlay ("which keys do I use?").
var _overlay_timer: float = 0.0
var _aura_rect: ColorRect ## Full-screen desaturation when the Meathead looms.
const OVERLAY_TIME := 7.0

## Seed here, not in _ready: child level objects (e.g. the press casting its
## type) use randomness in their own _ready, which runs before ours.
func _enter_tree() -> void:
	if rng_seed != 0:
		seed(rng_seed)
	else:
		randomize()

func _ready() -> void:
	add_to_group("game")
	time_left = round_time
	ArenaDressing.dress(self, level_id, LIBRARY_SPAWN, meathead.global_position)
	StationLook.decorate(self)
	Look.style_labels(self)
	_build_hud()

	player = _spawn_egghead(true, LIBRARY_SPAWN)
	for i in bot_count:
		var p := LIBRARY_SPAWN + Vector3((i % 3) * 1.6 + 1.5, 0, -(i / 3) * 1.6 - 1.5)
		_spawn_egghead(false, p)
	for i in block_count: # Foundry iron blocks (other levels set block_count = 0).
		var b := block_scene.instantiate()
		add_child(b)
		b.global_position = Vector3(-10 + i * 3.0 + randf_range(-0.8, 0.8), 0.6, randf_range(-12, -4))

	if camera.follow_targets:
		camera.target1 = player
		camera.target2 = meathead

	if show_title and not Engine.get_meta(META_SKIP_TITLE, false):
		title_screen = preload("res://title_screen.gd").new()
		title_screen.level_index = Levels.index_of(level_id)
		title_screen.start_requested.connect(_on_title_start)
		add_child(title_screen)
		_hud_help.visible = false # The title screen explains the controls.
		get_tree().paused = true
	elif Engine.get_meta(META_TRAINING, false) and level_id == TRAINING_LEVEL:
		start_training()
	else:
		start_round(Engine.get_meta(META_FIREWALL, "NONE"))
	Engine.set_meta(META_SKIP_TITLE, false)
	Engine.set_meta(META_TRAINING, false)
	print("EVM: %s ready" % level_id) # The CI browser smoke test waits for these markers.

## Title screen "start": either begin this level, or load the one picked.
func _on_title_start(chosen_level: String, chosen_firewall: String) -> void:
	var wants_training := chosen_level == "training"
	if wants_training:
		chosen_level = TRAINING_LEVEL
		if level_id == TRAINING_LEVEL:
			start_training()
			return
	elif chosen_level == level_id:
		start_round(chosen_firewall)
		return
	var path: String = Levels.LIST[Levels.index_of(chosen_level)].scene
	Engine.set_meta(META_TRAINING, wants_training)
	Engine.set_meta(META_SKIP_TITLE, true)
	Engine.set_meta(META_FIREWALL, chosen_firewall)
	level_switch_requested.emit(path)
	if switch_scenes:
		get_tree().paused = false
		get_tree().change_scene_to_file(path)

func start_round(chosen_firewall: String = "NONE") -> void:
	firewall = chosen_firewall
	Engine.set_meta(META_FIREWALL, chosen_firewall)
	time_left = round_time
	round_clock = 0.0
	round_active = true
	learned.clear()
	if title_screen:
		title_screen.queue_free()
		title_screen = null
	get_tree().paused = false
	_hud_help.visible = true
	_overlay_timer = OVERLAY_TIME
	if firewall == "NO_VOWELS":
		flash("FIREWALL: NO VOWELS!  The words are missing their vowels...", 5.0)
	else:
		flash(intro_message, 5.0)
	SoundFX.play_sfx("respawn", 0.0, 0.0)
	print("EVM: %s round started" % level_id)

## The guided first round (training.gd): a round with the clock frozen, a coach
## card, and a Meathead that only does what each lesson needs. When it ends
## (Enter at the last step, or Tab), the real round starts in place.
func start_training() -> void:
	start_round("NONE")
	training = Training.new()
	training.name = "Training"
	training.finished.connect(func(): training = null)
	add_child(training)

func _spawn_egghead(is_player: bool, pos: Vector3) -> Node3D:
	var e := egghead_scene.instantiate()
	e.is_player = is_player
	e.name = "PlayerEgghead" if is_player else "EggBot"
	e.position = pos
	add_child(e)
	e.spawn_point = LIBRARY_SPAWN + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
	return e

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_meathead_ai"):
		meathead.ai_enabled = not meathead.ai_enabled
		flash("Meathead: " + ("AI" if meathead.ai_enabled else "HUMAN (arrows / gamepad)"))
	if Input.is_action_just_pressed("toggle_shake"):
		camera.shake_enabled = not camera.shake_enabled
		camera.trauma = 0.0
		flash("Screen shake " + ("ON" if camera.shake_enabled else "OFF"))
	if Input.is_action_just_pressed("toggle_mute"):
		flash("Sound " + ("OFF" if SoundFX.toggle_mute_sfx() else "ON"))
	if not round_active and winner != "":
		if Input.is_action_just_pressed("restart"):
			Engine.set_meta(META_SKIP_TITLE, true)
			get_tree().reload_current_scene()
			return
		if Input.is_action_just_pressed("to_title"):
			get_tree().reload_current_scene()
			return

	if round_active:
		round_clock += delta
		var before := ceili(time_left)
		time_left -= delta
		if ceili(time_left) < before and before <= 10 and time_left > 0.0:
			SoundFX.play_sfx("tick", -4.0, 0.0) # Final countdown.
		if time_left <= 0.0:
			time_left = 0.0
			end_round("MEATHEADS")

	_flash_timer -= delta
	_hud_flash.visible = _flash_timer > 0.0
	_flash_panel.visible = _hud_flash.visible
	_flash_panel.modulate.a = clampf(_flash_timer * 3.0, 0.0, 1.0)
	_overlay_timer -= delta
	_overlay.visible = _overlay_timer > 0.0 and round_active
	_overlay.modulate.a = clampf(_overlay_timer, 0.0, 1.0)
	_hud_help.modulate.a = 0.0 if _overlay.visible else 0.75
	_update_aura(delta)
	_update_hud()

# --- Events reported by gameplay objects -----------------------------------

## One step toward the Eggheads' goal. `term` is the word that earned it: its
## meaning is flashed under the message (the "Rosetta Stone").
func add_score(term: String, message: String) -> void:
	if not round_active:
		return
	score += 1
	juice("lock", 0.2)
	var text := "%s (%d/%d)" % [message, score, goal]
	if Levels.meaning(term) != "":
		text += "\n" + Levels.rosetta(term)
	flash(text, 3.5, "egg")
	if score >= goal:
		end_round("EGGHEADS")

## A station reports a phrase the player typed. Glossary terms are kept for the
## end screen (once each); other phrases are ignored.
func learn(term: String) -> void:
	if round_active and Levels.meaning(term) != "" and not learned.has(term):
		learned.append(term)

func on_block_locked(_block: Node3D, word: String) -> void:
	add_score(word, "%s! Block tempered" % word)

func on_egghead_cracked(e: Node3D) -> void:
	juice("crack", 0.55 if e == player else 0.35)
	Fx.popup(self, e.global_position, "CRACK!", Color(1, 0.85, 0.3))
	# Bots' cracks are shown in the world (popup + confetti); only yours gets a card.
	add_heat(2, "CRACK! You were cracked - respawning in the Library..." if e == player else "")

func on_egghead_wall_splat(e: Node3D) -> void:
	juice("splat", 0.4 if e == player else 0.25)
	Fx.popup(self, e.global_position, "SPLAT!", Color(1, 0.5, 0.35))
	add_heat(1, "SPLAT! You hit the wall" if e == player else "")

func on_belly_flop(_m: Node3D, hits: int) -> void:
	juice("flop", 0.5 + 0.1 * hits)
	if hits > 0:
		add_heat(hits, "BELLY-FLOP! x%d" % hits)

func add_heat(amount: int, message: String = "") -> void:
	if not round_active:
		return
	heat += amount
	if message != "":
		flash(message, 1.5, "meat")

func end_round(who: String) -> void:
	if not round_active:
		return
	round_active = false
	winner = who
	juice("win" if who == "EGGHEADS" else "lose", 0.3)
	for s in get_tree().get_nodes_in_group("station"):
		s.stop_typing()
	_flash_timer = 0.0 # The last point's card would sit on top of the result.
	_hud_end.text = "%s WIN!\n%s: %d/%d    Heat: %d" % [who, score_noun, score, goal, heat]
	_hud_end.add_theme_font_override("font", Look.serif() if who == "EGGHEADS" else Look.punch())
	_end_panel.add_theme_stylebox_override("panel", _card(Look.PARCHMENT if who == "EGGHEADS" else Color(0.35, 0.05, 0.06, 0.95),
		Look.EGG_GOLD if who == "EGGHEADS" else Look.MEAT_RED, 4))
	_hud_end.add_theme_color_override("font_color", Look.INK if who == "EGGHEADS" else Color(1, 0.9, 0.85))
	_hud_end.add_theme_constant_override("outline_size", 0 if who == "EGGHEADS" else 8)
	_fill_recap()
	_end_dim.visible = true
	_end_box.visible = true
	_hud_end.visible = true

## The end screen's "words you learned" card: each term typed this round, with
## its meaning and how to say it, so the round ends on what it taught.
func _fill_recap() -> void:
	for c in _recap_grid.get_children():
		_recap_grid.remove_child(c)
		c.queue_free()
	if learned.is_empty():
		_recap_title.text = "No words typed this round"
		_recap_grid.columns = 1
		_recap_grid.add_child(_recap_cell("Stand on a station and type its word: you'll learn what it means.", 19, Look.serif(), Look.INK))
		return
	_recap_title.text = "WORDS YOU LEARNED THIS ROUND" if learned.size() > 1 else "THE WORD YOU LEARNED THIS ROUND"
	_recap_grid.columns = 3
	for term in learned.slice(0, RECAP_ROWS):
		_recap_grid.add_child(_recap_cell(term, 21, Look.serif_bold(), Look.INK))
		_recap_grid.add_child(_recap_cell(Levels.meaning(term), 19, Look.serif(), Look.INK))
		var say := Levels.say(term)
		_recap_grid.add_child(_recap_cell(say if say.to_upper() != term else "", 17, Look.serif(), Color(Look.INK, 0.65)))
	if learned.size() > RECAP_ROWS:
		_recap_grid.add_child(_recap_cell("...and %d more" % (learned.size() - RECAP_ROWS), 17, Look.serif(), Color(Look.INK, 0.65)))

func _recap_cell(text: String, size: int, font: Font, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

## Play a sound and kick the camera. Central so every impact feels consistent.
func juice(sound: String, shake: float = 0.0, volume_db: float = 0.0) -> void:
	SoundFX.play_sfx(sound, volume_db)
	if shake > 0.0 and camera:
		camera.add_trauma(shake)

## Show a message card. style "egg" = parchment Rosetta Stone (knowledge),
## "meat" = red poster in the wrestling font (chaos), "" = neutral.
func flash(text: String, seconds: float = 2.5, style: String = "") -> void:
	if _hud_flash == null:
		return
	_hud_flash.text = text
	_flash_timer = seconds
	match style:
		"egg":
			_flash_panel.add_theme_stylebox_override("panel", _card(Look.PARCHMENT, Look.PARCHMENT_EDGE, 3))
			_hud_flash.add_theme_font_override("font", Look.serif_bold())
			_hud_flash.add_theme_color_override("font_color", Look.INK)
			_hud_flash.add_theme_constant_override("outline_size", 0)
			_hud_flash.add_theme_font_size_override("font_size", 28)
		"meat":
			_flash_panel.add_theme_stylebox_override("panel", _card(Color(0.45, 0.06, 0.07, 0.92), Color(1, 0.75, 0.2), 3))
			_hud_flash.add_theme_font_override("font", Look.punch())
			_hud_flash.add_theme_color_override("font_color", Color(1, 0.92, 0.6))
			_hud_flash.add_theme_constant_override("outline_size", 8)
			_hud_flash.add_theme_font_size_override("font_size", 40)
		_:
			_flash_panel.add_theme_stylebox_override("panel", _card(Color(0.08, 0.07, 0.1, 0.85), Look.EGG_GOLD, 2))
			_hud_flash.add_theme_font_override("font", Look.serif_bold())
			_hud_flash.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
			_hud_flash.add_theme_constant_override("outline_size", 0)
			_hud_flash.add_theme_font_size_override("font_size", 26)

# --- HUD -------------------------------------------------------------------

func _label(size: int, preset: Control.LayoutPreset, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = align
	l.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_KEEP_SIZE, 12)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	return l

static func _card(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb

## A card that sizes to its label and stays centred on an anchor.
func _panel(root: Control, label: Label, preset: Control.LayoutPreset, y: float, style: StyleBoxFlat) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.add_child(label)
	root.add_child(p)
	p.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH if preset == Control.PRESET_CENTER else (Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_END)
	p.offset_top += y
	p.offset_bottom += y
	return p

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Intimidation Aura: drains the colour from the screen as the Meathead looms.
	_aura_rect = ColorRect.new()
	_aura_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_aura_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aura_mat := ShaderMaterial.new()
	aura_mat.shader = preload("res://intimidation.gdshader")
	_aura_rect.material = aura_mat
	_aura_rect.visible = false
	root.add_child(_aura_rect)

	_hud_top = _label(22, Control.PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_top.add_theme_font_override("font", Look.serif_bold())
	_hud_top.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	_hud_top.add_theme_constant_override("outline_size", 0)
	var top_style := _card(Color(0.07, 0.06, 0.09, 0.78), Color(Look.EGG_GOLD, 0.7), 2)
	top_style.content_margin_top = 4
	top_style.content_margin_bottom = 6
	_top_panel = _panel(root, _hud_top, Control.PRESET_CENTER_TOP, 8, top_style)

	_hud_flash = _label(30, Control.PRESET_CENTER, HORIZONTAL_ALIGNMENT_CENTER)
	_flash_panel = _panel(root, _hud_flash, Control.PRESET_CENTER, -150, _card(Look.PARCHMENT, Look.PARCHMENT_EDGE, 3))
	_flash_panel.visible = false

	_hud_prompt = _label(36, Control.PRESET_CENTER_BOTTOM, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_prompt.add_theme_font_override("font", Look.serif_bold())
	_hud_prompt.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	_hud_prompt.add_theme_constant_override("outline_size", 0)
	_prompt_panel = _panel(root, _hud_prompt, Control.PRESET_CENTER_BOTTOM, -70, _card(Color(0.07, 0.06, 0.09, 0.85), Look.EGG_GOLD, 3))
	_prompt_panel.visible = false

	_hud_help = _label(14, Control.PRESET_BOTTOM_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	_hud_help.grow_horizontal = Control.GROW_DIRECTION_END
	_hud_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud_help.add_theme_constant_override("outline_size", 4)
	_hud_help.text = "EGGHEAD (you, gold): WASD move | stand on a station & type | Esc step away | mash WASD to escape a grab\n" \
		+ "MEATHEAD: Arrows move | Enter charge | R-Shift grab/yeet | R-Ctrl grease | / belly-flop (or gamepad) | F2 toggle AI | F3 shake | F4 mute"
	root.add_child(_hud_help)

	_overlay = ControlOverlay.build()
	_overlay.visible = false
	root.add_child(_overlay)

	# End screen: the result, the words learned, then the keys, centred as one.
	_end_dim = ColorRect.new()
	_end_dim.color = Color(0, 0, 0, 0.55)
	_end_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_dim.visible = false
	root.add_child(_end_dim)
	_end_box = VBoxContainer.new()
	_end_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_box.add_theme_constant_override("separation", 14)
	root.add_child(_end_box)
	_end_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_end_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_end_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_end_box.visible = false

	_hud_end = _label(40, Control.PRESET_CENTER, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_end.visible = false
	_end_panel = PanelContainer.new()
	_end_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_panel.add_theme_stylebox_override("panel", _card(Look.PARCHMENT, Look.EGG_GOLD, 4))
	_end_panel.add_child(_hud_end)
	_end_box.add_child(_end_panel)

	_recap_panel = PanelContainer.new()
	_recap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var recap_style := _card(Look.PARCHMENT, Look.PARCHMENT_EDGE, 3)
	recap_style.content_margin_top = 12
	recap_style.content_margin_bottom = 16
	_recap_panel.add_theme_stylebox_override("panel", recap_style)
	var recap := VBoxContainer.new()
	recap.add_theme_constant_override("separation", 10)
	_recap_panel.add_child(recap)
	_recap_title = Label.new()
	_recap_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_recap_title.add_theme_font_override("font", Look.serif_bold())
	_recap_title.add_theme_font_size_override("font_size", 17)
	_recap_title.add_theme_color_override("font_color", Look.PARCHMENT_EDGE.darkened(0.35))
	recap.add_child(_recap_title)
	_recap_grid = GridContainer.new()
	_recap_grid.add_theme_constant_override("h_separation", 26)
	_recap_grid.add_theme_constant_override("v_separation", 6)
	recap.add_child(_recap_grid)
	_end_box.add_child(_recap_panel)

	_hud_keys = _label(22, Control.PRESET_CENTER, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_keys.add_theme_font_override("font", Look.serif_bold())
	_hud_keys.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	_hud_keys.add_theme_constant_override("outline_size", 0)
	_hud_keys.text = "R  rematch        T  title screen"
	var keys_style := _card(Color(0.07, 0.06, 0.09, 0.85), Color(Look.EGG_GOLD, 0.7), 2)
	keys_style.content_margin_top = 4
	keys_style.content_margin_bottom = 6
	var keys_panel := PanelContainer.new()
	keys_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keys_panel.add_theme_stylebox_override("panel", keys_style)
	keys_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keys_panel.add_child(_hud_keys)
	_end_box.add_child(keys_panel)

## Screen desaturation from the Meathead's Intimidation Aura (Blueprint doc):
## a warning you feel before you see it.
func _update_aura(_delta: float) -> void:
	var strength := 0.0
	if round_active and player and not player.is_cracked and meathead:
		var d: float = Vector2(player.global_position.x - meathead.global_position.x,
			player.global_position.z - meathead.global_position.z).length()
		strength = clampf((9.0 - d) / 6.0, 0.0, 1.0)
		if player.is_held:
			strength = 1.0
	_aura_rect.visible = strength > 0.01
	(_aura_rect.material as ShaderMaterial).set_shader_parameter("strength", strength)

func _update_hud() -> void:
	var mins := int(time_left) / 60
	var secs := int(time_left) % 60
	_hud_top.text = "%s    %d:%02d    %s: %d/%d    HEAT: %d    Meathead: %s" % [
		level_title, mins, secs, score_label, score, goal, heat, "AI" if meathead.ai_enabled else "HUMAN"]
	for n in get_tree().get_nodes_in_group("hud_status"):
		_hud_top.text += "\n" + n.hud_status()
	if firewall == "NO_VOWELS":
		_hud_top.text += "\nFIREWALL: NO VOWELS"

	var prompt := ""
	for s in get_tree().get_nodes_in_group("station"):
		if s.is_typing():
			prompt = "TYPE:  %s\n%s_" % [s.display_phrase(), s.current_input]
	if player and player.is_held:
		prompt = "GRABBED! Mash WASD to wriggle free  [%s]" % ("#".repeat(int(player.struggle_progress() * 10)) + "-".repeat(10 - int(player.struggle_progress() * 10)))
	elif player and player.is_cracked:
		prompt = "Cracked! Respawning in the Library..."
	_hud_prompt.text = prompt
	_prompt_panel.visible = prompt != ""
