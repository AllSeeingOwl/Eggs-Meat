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
var winner: String = ""
var player: Node3D

@onready var meathead: Node3D = $Meathead
@onready var camera: Camera3D = $Camera3D

var _hud_top: Label
var _hud_prompt: Label
var _hud_flash: Label
var _hud_help: Label
var _hud_end: Label
var _flash_timer: float = 0.0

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
	else:
		start_round(Engine.get_meta(META_FIREWALL, "NONE"))
	Engine.set_meta(META_SKIP_TITLE, false)

## Title screen "start": either begin this level, or load the one picked.
func _on_title_start(chosen_level: String, chosen_firewall: String) -> void:
	if chosen_level == level_id:
		start_round(chosen_firewall)
		return
	var path: String = Levels.LIST[Levels.index_of(chosen_level)].scene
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
	if title_screen:
		title_screen.queue_free()
		title_screen = null
	get_tree().paused = false
	_hud_help.visible = true
	if firewall == "NO_VOWELS":
		flash("FIREWALL: NO VOWELS!  The words are missing their vowels...", 5.0)
	else:
		flash(intro_message, 5.0)
	SoundFX.play_sfx("respawn", 0.0, 0.0)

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
	flash(text, 3.0)
	if score >= goal:
		end_round("EGGHEADS")

func on_block_locked(_block: Node3D, word: String) -> void:
	add_score(word, "%s! Block tempered" % word)

func on_egghead_cracked(e: Node3D) -> void:
	juice("crack", 0.55 if e == player else 0.35)
	add_heat(2, "CRACK! You were cracked - respawning in the Library..." if e == player else "CRACK!")

func on_egghead_wall_splat(e: Node3D) -> void:
	juice("splat", 0.4 if e == player else 0.25)
	add_heat(1, "SPLAT!")

func on_belly_flop(_m: Node3D, hits: int) -> void:
	juice("flop", 0.5 + 0.1 * hits)
	if hits > 0:
		add_heat(hits, "BELLY-FLOP! x%d" % hits)

func add_heat(amount: int, message: String = "") -> void:
	if not round_active:
		return
	heat += amount
	if message != "":
		flash(message, 1.5)

func end_round(who: String) -> void:
	if not round_active:
		return
	round_active = false
	winner = who
	juice("win" if who == "EGGHEADS" else "lose", 0.3)
	for s in get_tree().get_nodes_in_group("station"):
		s.stop_typing()
	_hud_end.text = "%s WIN!\n\n%s: %d/%d    Heat: %d\n\nR  rematch        T  title screen" % [who, score_noun, score, goal, heat]
	_hud_end.visible = true

## Play a sound and kick the camera. Central so every impact feels consistent.
func juice(sound: String, shake: float = 0.0, volume_db: float = 0.0) -> void:
	SoundFX.play_sfx(sound, volume_db)
	if shake > 0.0 and camera:
		camera.add_trauma(shake)

func flash(text: String, seconds: float = 2.5) -> void:
	if _hud_flash == null:
		return
	_hud_flash.text = text
	_flash_timer = seconds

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

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_hud_top = _label(26, Control.PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(_hud_top)
	_hud_flash = _label(30, Control.PRESET_CENTER, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_flash.offset_top = -140
	_hud_flash.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	root.add_child(_hud_flash)
	_hud_prompt = _label(36, Control.PRESET_CENTER_BOTTOM, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_prompt.offset_top = -170
	_hud_prompt.offset_bottom = -90
	root.add_child(_hud_prompt)
	_hud_help = _label(15, Control.PRESET_BOTTOM_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	_hud_help.grow_horizontal = Control.GROW_DIRECTION_END
	_hud_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud_help.text = "EGGHEAD (you, gold): WASD move | stand on a station & type | Esc step away | mash WASD to escape a grab\n" \
		+ "MEATHEAD: Arrows move | Enter charge | R-Shift grab/yeet | R-Ctrl grease | / belly-flop (or gamepad) | F2 toggle AI | F3 shake | F4 mute"
	root.add_child(_hud_help)
	_hud_end = _label(44, Control.PRESET_CENTER, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_end.visible = false
	root.add_child(_hud_end)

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
		prompt = "Cracked! Respawning..."
	_hud_prompt.text = prompt
