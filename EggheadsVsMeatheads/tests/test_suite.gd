extends SceneTree
## Headless gameplay tests. Run from the project folder:
##   godot --headless --fixed-fps 60 -s res://tests/test_suite.gd
## Each test loads a fresh copy of a level scene (main.tscn = The Foundry of
## Force unless the test loads music.tscn / press.tscn) and steps real physics.

var failures: Array[String] = []
var main: Node

func _initialize() -> void:
	# `-s` runs don't instantiate project autoloads, so install them like the game would.
	for a in [["Controls", "res://controls.gd"], ["Sfx", "res://sfx.gd"]]:
		var n: Node = load(a[1]).new()
		n.name = a[0]
		root.add_child(n)
		if a[0] == "Sfx":
			n.silent = true # Gameplay tests don't need audio; test_sounds_synthesized checks it.
	_run.call_deferred()

func _run() -> void:
	var tests := [
		"test_scene_setup", "test_grab_and_yeet_into_wall", "test_charge_cracks_and_respawns",
		"test_belly_flop_respects_obsidian", "test_allegro_speeds_up", "test_grease",
		"test_habeas_corpus_frees_captive", "test_escape_cancels_typing",
		"test_forge_locks_block_and_wins", "test_wrong_letter_resets", "test_timer_expiry",
		"test_struggle_free", "test_subpoena_hauls_meathead", "test_adagio_is_grab_and_charge_proof",
		"test_no_vowels_firewall", "test_title_screen_flow", "test_sounds_synthesized", "test_screen_shake", "test_effects_leave_gameplay_rng_alone", "test_ai_soak",
		# Level select + Riff-Raff Records (basic) + The Steam-Powered Press (advanced).
		"test_level_select", "test_glossary_covers_every_term",
		"test_music_setup", "test_turntable_spins_and_plays", "test_dj_scratch_reverses_word",
		"test_fortissimo_blasts_dj", "test_piano_hushes", "test_music_win", "test_words_learned_recap", "test_music_soak",
		"test_press_setup", "test_kern_block_needs_the_saw", "test_ligature_needs_the_anvil",
		"test_press_prints_pamphlet_and_wins", "test_gearbox_jam_and_ink", "test_stray_type_returns_to_case",
		"test_press_soak", "test_training_walkthrough", "test_title_offers_training",
	]
	var only := OS.get_environment("TESTS") # e.g. TESTS=test_grease,test_timer_expiry
	if only != "":
		tests = tests.filter(func(t): return only.split(",").has(t))
	for t in tests:
		await _fresh()
		var before := failures.size()
		await call(t)
		print(("PASS  " if failures.size() == before else "FAIL  ") + t)
	_teardown()
	var sfx := root.get_node_or_null("Sfx")
	if sfx:
		sfx.stop_all()
	# The audio server frees stopped playbacks on its own real-time mix thread;
	# --fixed-fps runs far faster than real time, so wait in wall-clock time.
	OS.delay_msec(250)
	await frames(2)
	if failures.is_empty():
		print("\nAll %d tests passed." % tests.size())
		quit(0)
	else:
		print("\n%d failure(s):\n  %s" % [failures.size(), "\n  ".join(failures)])
		quit(1)

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("CHECK FAILED: " + msg)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _teardown() -> void:
	if main and is_instance_valid(main):
		root.remove_child(main)
		main.free()
	main = null

func _fresh(scene := "res://main.tscn", seed_value := 0) -> void:
	_teardown()
	Engine.set_meta(&"evm_last_firewall", "NONE") # Don't leak a firewall between tests.
	Engine.set_meta(&"evm_skip_title_once", false)
	main = load(scene).instantiate()
	main.show_title = false
	main.rng_seed = seed_value
	root.add_child(main)
	await frames(2)

func meat() -> Node: return main.get_node("Meathead")
func bots() -> Array: return get_nodes_in_group("egghead").filter(func(e): return not e.is_player)

func place(body: Node3D, pos: Vector3) -> void:
	body.global_position = pos
	body.linear_velocity = Vector3.ZERO

func park_everyone_else(keep: Array) -> void:
	var i := 0
	for e in get_nodes_in_group("egghead"):
		if not keep.has(e):
			place(e, Vector3(-17 + (i % 4) * 1.2, 0.7, -17 + (i / 4) * 1.2))
			e.process_mode = Node.PROCESS_MODE_DISABLED
			i += 1

# --- Tests -----------------------------------------------------------------

func test_scene_setup() -> void:
	check(main.player != null and main.player.is_player, "player egghead spawned")
	check(bots().size() == 9, "9 bot eggheads (10:1 ratio scaled down), got %d" % bots().size())
	check(get_nodes_in_group("block").size() == 8, "8 foundry blocks")
	check(get_nodes_in_group("meathead").size() == 1, "one meathead")
	check(get_nodes_in_group("station").size() == 3, "terminal + subpoena + forge stations")
	check(main.round_active, "round starts active")

func test_grab_and_yeet_into_wall() -> void:
	var m := meat(); m.ai_enabled = false
	var e: Node3D = bots()[0]
	park_everyone_else([e])
	place(m, Vector3(14, 1, -14)); place(e, Vector3(12.5, 0.7, -14))
	await frames(3)
	check(m.try_grab(), "grab succeeds in range")
	check(m.held_object == e and e.is_held and e.freeze, "egghead is held & frozen")
	await frames(5)
	check(e.global_position.y > 2.0, "held egghead is carried above the meathead")
	var heat0: int = main.heat
	m.yeet(Vector3.RIGHT)
	check(m.held_object == null and not e.is_held and e.is_thrown, "yeet releases and flags thrown")
	check(main.heat == heat0 + 1, "yeet earns heat")
	for i in 120:
		await physics_frame
		if e.stun_timer > 0.0: break
	check(e.stun_timer > 0.0 and not e.is_thrown, "egghead stunned on hitting the wall")

func test_charge_cracks_and_respawns() -> void:
	var m := meat(); m.ai_enabled = false
	var e: Node3D = bots()[0]
	park_everyone_else([e])
	place(m, Vector3(0, 1, 0)); place(e, Vector3(0, 0.7, -5))
	await frames(3)
	check(m.start_charge(Vector3.FORWARD), "charge starts")
	for i in 90:
		await physics_frame
		if e.is_cracked: break
	check(e.is_cracked and not e.visible, "charged egghead cracks")
	check(main.heat >= 2, "crack earns heat")
	check(not m.start_charge(Vector3.FORWARD), "charge has a cooldown")
	await frames(int(e.respawn_time * 60) + 5)
	check(not e.is_cracked and e.visible and e.global_position.distance_to(main.LIBRARY_SPAWN) < 5.0, "egghead respawns in the Library")

func test_belly_flop_respects_obsidian() -> void:
	var m := meat(); m.ai_enabled = false
	var tile: Node3D = main.get_node("ObsidianTile")
	var safe: Node3D = bots()[0]
	var exposed: Node3D = bots()[1]
	park_everyone_else([safe, exposed])
	var c := tile.global_position
	place(m, c + Vector3(-3.2, 1, 0)); place(safe, c + Vector3(-1.2, 0.7, 0)); place(exposed, c + Vector3(-3.2, 0.7, 2.5))
	await frames(4)
	check(safe.slam_immune, "egghead on obsidian is slam-immune")
	var hits: int = m.belly_flop()
	check(hits == 1, "belly-flop hit exactly the exposed egghead (got %d)" % hits)
	check(exposed.stun_timer > 0.0 and safe.stun_timer <= 0.0, "obsidian egghead unaffected")
	check(m.stun_timer > 0.0, "meathead is winded after flopping")
	check(m.belly_flop() == 0, "belly-flop has a cooldown")

func test_allegro_speeds_up() -> void:
	var e: Node3D = bots()[0]
	park_everyone_else([e])
	place(e, main.get_node("AllegroTile").global_position + Vector3(0, 0.7, 0))
	await frames(3)
	check(e.speed_multiplier > 1.0, "allegro boosts speed")
	place(e, Vector3(0, 0.7, 0))
	await frames(3)
	check(e.speed_multiplier == 1.0, "boost ends when leaving the tile")

func test_grease() -> void:
	var m := meat(); m.ai_enabled = false
	var e: Node3D = bots()[0]
	park_everyone_else([e])
	place(m, Vector3(0, 1, 0)); place(e, Vector3(2, 0.7, 0))
	await frames(2)
	check(m.spill_grease(), "grease spills")
	await frames(3)
	check(e.is_greased and e.linear_damp == 0.0, "egghead in grease loses traction")
	place(e, Vector3(10, 0.7, 0))
	await frames(3)
	check(not e.is_greased and e.linear_damp == 5.0, "traction returns after leaving grease")

func _walk_player_onto(station: Node3D, offset := Vector3(1.5, 0.7, 0)) -> void:
	place(main.player, station.global_position + offset)
	for i in 30:
		await physics_frame
		if station.is_typing(): return

func _type(station: Node3D, text: String) -> void:
	for c in text:
		station.type_char(c)

func test_habeas_corpus_frees_captive() -> void:
	var m := meat(); m.ai_enabled = false
	var term: Node3D = main.get_node("Terminal")
	var captive: Node3D = bots()[0]
	park_everyone_else([captive, main.player])
	place(m, Vector3(5, 1, 0)); place(captive, Vector3(6.5, 0.7, 0))
	await frames(3)
	m.grab(captive)
	await _walk_player_onto(term)
	check(term.is_typing() and main.player.is_typing, "player starts typing at the terminal and is rooted")
	_type(term, "HABEAS CORPUS")
	check(m.held_object == null and not captive.is_held, "captive egghead freed")
	check(m.stun_timer > 0.0, "meathead stunned by the writ")
	check(term.barrier.visible, "barrier raised")
	check(not term.can_activate(), "terminal goes on cooldown")
	check(not main.player.is_typing, "player can move again")

func test_escape_cancels_typing() -> void:
	var term: Node3D = main.get_node("Terminal")
	park_everyone_else([main.player])
	await _walk_player_onto(term)
	check(term.is_typing(), "typing started")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	term._unhandled_key_input(ev)
	check(not term.is_typing() and not main.player.is_typing, "Esc releases the player")
	await frames(5)
	check(not term.is_typing(), "station doesn't re-trap the player while still standing on it")

func test_forge_locks_block_and_wins() -> void:
	var forge: Node3D = main.get_node("Forge")
	park_everyone_else([main.player])
	await _walk_player_onto(forge, Vector3(2, 0.7, 2))
	check(not forge.is_typing(), "forge stays idle with no block in it")
	var blocks := get_nodes_in_group("block")
	place(blocks[0], forge.global_position + Vector3(-1, 0.6, -1))
	for i in 30:
		await physics_frame
		if forge.is_typing(): break
	check(forge.is_typing(), "forge activates once a block is inside")
	main.score = main.goal - 1
	_type(forge, forge.target_phrase)
	check(blocks[0].is_locked and blocks[0].freeze, "block is tempered & fixed")
	check(main.score == main.goal, "score incremented")
	check(not main.round_active and main.winner == "EGGHEADS", "eggheads win at the target")

func test_wrong_letter_resets() -> void:
	var term: Node3D = main.get_node("Terminal")
	park_everyone_else([main.player])
	await _walk_player_onto(term)
	_type(term, "HAB")
	check(term.current_input == "HAB", "correct prefix accumulates")
	term.type_char("X")
	check(term.current_input == "", "wrong letter wipes the line")

func test_timer_expiry() -> void:
	main.time_left = 0.05
	await frames(10)
	check(not main.round_active and main.winner == "MEATHEADS", "meatheads win when time runs out")

func test_struggle_free() -> void:
	var m := meat(); m.ai_enabled = false
	park_everyone_else([main.player])
	place(m, Vector3(0, 1, 0)); place(main.player, Vector3(1.5, 0.7, 0))
	await frames(2)
	m.grab(main.player)
	for i in main.player.struggle_presses_needed:
		var ev := InputEventAction.new()
		ev.action = "egghead_move_left"
		ev.pressed = true
		main.player._unhandled_input(ev)
	await frames(2)
	check(not main.player.is_held and m.held_object == null, "mashing frees the player")

func test_subpoena_hauls_meathead() -> void:
	var m := meat(); m.ai_enabled = false
	var sub: Node3D = main.get_node("Subpoena")
	var stand: Vector3 = main.get_node("WitnessStand").global_position
	var captive: Node3D = bots()[0]
	park_everyone_else([captive, main.player])
	place(m, Vector3(12, 1, -8)); place(captive, Vector3(13.5, 0.7, -8))
	await frames(3)
	m.grab(captive)
	await _walk_player_onto(sub)
	check(sub.is_typing(), "player starts typing at the subpoena station")
	check(sub.display_phrase() == "SUBPOENA", "full phrase shown without a firewall")
	_type(sub, "SUBPOENA")
	check(m.held_object == null and not captive.is_held, "subpoena makes the meathead drop its captive")
	check(m.subpoena_timer > 0.0, "meathead is being hauled")
	check(not sub.can_activate(), "subpoena goes on cooldown")
	# Human input must not break the haul.
	for i in 300:
		await physics_frame
		if m.subpoena_timer <= 0.0: break
	var flat := Vector3(m.global_position.x - stand.x, 0, m.global_position.z - stand.z)
	check(flat.length() < 2.0, "meathead ends up on the witness stand (%.1fm away)" % flat.length())
	check(m.stun_timer > 0.0, "meathead is stuck on the stand for a while")
	check(not m.start_charge(Vector3.FORWARD), "meathead can't act while on the stand")

func test_adagio_is_grab_and_charge_proof() -> void:
	var m := meat(); m.ai_enabled = false
	var tile: Vector3 = main.get_node("AdagioTile").global_position
	var e: Node3D = bots()[0]
	park_everyone_else([e])
	place(e, tile + Vector3(0, 0.7, 0)); place(m, tile + Vector3(0, 1, 2.5))
	await frames(3)
	check(e.anchored and e.speed_multiplier < 1.0, "adagio makes the egghead heavy and slow")
	check(not m.try_grab(), "anchored egghead can't be grabbed")
	place(m, tile + Vector3(0, 1, 6))
	await frames(2)
	m.start_charge(Vector3.FORWARD)
	for i in 90:
		await physics_frame
		if m.stun_timer > 0.0: break
	check(not e.is_cracked, "charge doesn't crack an anchored egghead")
	check(m.stun_timer > 0.0, "meathead bounces off and is dazed")
	place(e, Vector3(0, 0.7, 0))
	await frames(3)
	check(not e.anchored and e.speed_multiplier == 1.0, "leaving adagio restores the egghead")

func test_no_vowels_firewall() -> void:
	main.firewall = "NO_VOWELS"
	var forge: Node3D = main.get_node("Forge")
	park_everyone_else([main.player])
	place(get_nodes_in_group("block")[0], forge.global_position + Vector3(-1, 0.6, -1))
	await _walk_player_onto(forge, Vector3(2, 0.7, 2))
	check(forge.is_typing(), "forge typing starts")
	var shown: String = forge.display_phrase()
	check(not shown.contains("A") and not shown.contains("E") and not shown.contains("I") \
		and not shown.contains("O") and not shown.contains("U"), "vowels hidden: %s" % shown)
	check(shown.length() == forge.target_phrase.length(), "blanks keep the word's length")
	main._update_hud()
	check(main._hud_prompt.text.contains(shown), "HUD prompt shows the masked word")
	_type(forge, forge.target_phrase)
	check(main.score == 1, "typing the real word still works")
	check(TypingStation.hide_vowels("HABEAS CORPUS") == "H_B__S C_RP_S", "hide_vowels keeps consonants and spaces")

func test_title_screen_flow() -> void:
	# Rebuild the scene the way the real game starts: title first, paused.
	_teardown()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(2)
	check(main.title_screen != null and paused, "game opens paused on the title screen")
	check(not main.round_active, "round hasn't started yet")
	var t0: float = main.time_left
	await frames(10)
	check(main.time_left == t0, "clock doesn't run behind the title screen")
	var left := InputEventAction.new(); left.action = "meathead_move_right"; left.pressed = true
	main.title_screen._unhandled_input(left)
	check(main.title_screen.selected_firewall() == "NO_VOWELS", "meathead side can pick a firewall")
	var go := InputEventAction.new(); go.action = "ui_accept"; go.pressed = true
	main.title_screen._unhandled_input(go)
	await frames(3)
	check(main.round_active and not paused and main.firewall == "NO_VOWELS", "start begins the round with the firewall")
	check(main.title_screen == null, "title screen dismissed")
	check(main.meathead.ai_enabled, "pressing start doesn't steal the Meathead from the AI")
	main.end_round("MEATHEADS")
	check(main._end_box.visible and main._hud_keys.text.contains("rematch") and main._hud_keys.text.contains("title"), "end screen offers rematch and title")

func test_sounds_synthesized() -> void:
	var sfx := root.get_node("Sfx")
	for name in ["crack", "splat", "flop", "charge", "grab", "yeet", "grease", "key", "wrong",
			"lock", "habeas", "respawn", "free", "tick", "win", "lose",
			"scratch", "blast", "saw", "fuse", "press", "jam", "reject"]:
		var s: AudioStreamWAV = sfx.sounds.get(name)
		check(s != null and s.data.size() > 200, "sound '%s' synthesized" % name)
		if s:
			var peak := 0
			for i in range(0, s.data.size(), 2):
				peak = max(peak, absi(s.data.decode_s16(i)))
			check(peak > 3000 and peak <= 32767, "sound '%s' is audible and not clipped (peak %d)" % [name, peak])
		sfx.play(name) # Silent mode still validates the name (warns if unknown).

## Cosmetic effects must not draw from the global RNG: seeded matches (tests,
## soaks, the balance sim) would play out differently whenever an egg cracks.
## (Godot's CPUParticles3D does draw from it, which is why fx.gd avoids it.)
func test_effects_leave_gameplay_rng_alone() -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED # Bots and AI also roll dice.
	var holder := Node3D.new()
	root.add_child(holder)
	seed(4242)
	var expected := [randf(), randf(), randf()]
	seed(4242)
	Fx.crack_burst(holder, Vector3(0, 0.7, 0))
	Fx.shockwave(holder, Vector3.ZERO, 4.0, Color.RED)
	Fx.sparks(holder, Vector3.ZERO)
	Fx.notes(holder, Vector3.ZERO)
	Fx.pamphlet(holder, Vector3.ZERO, "FIAT")
	Fx.popup(holder, Vector3.ZERO, "CRACK!", Color.YELLOW)
	await frames(40)
	check([randf(), randf(), randf()] == expected, "effects don't consume the gameplay RNG")
	holder.queue_free()
	main.process_mode = Node.PROCESS_MODE_INHERIT
	await frames(1)

func test_screen_shake() -> void:
	var cam: Camera3D = main.get_node("Camera3D")
	var m := meat(); m.ai_enabled = false
	var e: Node3D = bots()[0]
	park_everyone_else([e])
	check(cam.trauma == 0.0, "no shake at rest")
	e.crack()
	check(cam.trauma > 0.3, "crack shakes the camera (trauma %.2f)" % cam.trauma)
	await frames(3)
	check(absf(cam.h_offset) + absf(cam.v_offset) > 0.0, "shake moves the view")
	await frames(90)
	check(cam.trauma == 0.0 and absf(cam.h_offset) < 0.001, "shake settles back to rest")
	place(m, Vector3(0, 1, 0))
	m.belly_flop()
	var flop_trauma: float = cam.trauma
	check(flop_trauma >= 0.5, "belly-flop shakes harder than a grab")
	cam.trauma = 0.0
	cam.shake_enabled = false
	e._respawn()
	e.crack()
	check(cam.trauma == 0.0, "shake can be turned off")

func test_ai_soak() -> void:
	# 40 simulated seconds of AI Meathead vs bot Eggheads: must not error, and stuff must happen.
	# Seeded so the outcome is reproducible: the AI is random enough that an unseeded
	# run occasionally sees no delivery in 40s, which would make CI flaky.
	_teardown()
	main = load("res://main.tscn").instantiate()
	main.show_title = false
	main.rng_seed = int(OS.get_environment("SOAK_SEED")) if OS.get_environment("SOAK_SEED") != "" else 1
	root.add_child(main)
	await frames(2)
	var start := {}
	for b in get_nodes_in_group("block"):
		start[b] = b.global_position
	var forge: Node3D = main.get_node("Forge")
	var max_in_forge := 0
	for i in 2400:
		await physics_frame
		if i % 30 == 0:
			max_in_forge = max(max_in_forge, forge.blocks_inside().size())
	var moved := 0
	for b in start:
		if b.global_position.distance_to(start[b]) > 3.0:
			moved += 1
	print("    soak: heat=%d, blocks moved=%d, max blocks in forge=%d" % [main.heat, moved, max_in_forge])
	check(main.heat > 0, "AI meathead causes chaos")
	check(moved >= 2, "bots push blocks around")
	check(max_in_forge >= 1, "bots deliver at least one block to the forge")

# --- Level select ------------------------------------------------------------

func test_level_select() -> void:
	_teardown()
	Training.mark_done() # A returning player: the title lands on the level, not Training.
	main = load("res://music.tscn").instantiate()
	main.switch_scenes = false
	root.add_child(main)
	await frames(2)
	var title = main.title_screen
	check(title != null and title.selected_level() == "music", "title highlights the level being shown")
	var down := InputEventAction.new(); down.action = "ui_down"; down.pressed = true
	title._unhandled_input(down)
	check(title.selected_level() == "foundry", "Down moves to the next level")
	title._unhandled_input(down)
	check(title.selected_level() == "press", "Down again reaches the advanced level")
	check(title._egg_col.get_child(1).text.contains("pamphlet"), "how-to-play follows the selected level")
	var right := InputEventAction.new(); right.action = "ui_right"; right.pressed = true
	title._unhandled_input(right)
	var switched := []
	main.level_switch_requested.connect(func(path): switched.append(path))
	var go := InputEventAction.new(); go.action = "ui_accept"; go.pressed = true
	title._unhandled_input(go)
	check(switched == ["res://press.tscn"], "starting another level asks for its scene (%s)" % [switched])
	check(Engine.get_meta(main.META_SKIP_TITLE, false) and Engine.get_meta(main.META_FIREWALL, "") == "NO_VOWELS",
		"the new level skips the title and keeps the firewall")
	Engine.set_meta(main.META_SKIP_TITLE, false)
	Engine.set_meta(main.META_FIREWALL, "NONE")
	# Picking the level you're on just starts it.
	var up := InputEventAction.new(); up.action = "ui_up"; up.pressed = true
	title._unhandled_input(up); title._unhandled_input(up)
	check(title.selected_level() == "music", "Up wraps back")
	title._unhandled_input(go)
	await frames(2)
	check(main.round_active and not paused, "starting the current level begins the round")
	_forget_training()

func test_glossary_covers_every_term() -> void:
	var terms: Array = []
	terms.append_array(main.get_node("Forge").words)
	await _fresh("res://music.tscn")
	terms.append_array(get_nodes_in_group("turntable")[0].words)
	await _fresh("res://press.tscn")
	terms.append_array(main.get_node("PressMachine").press_terms)
	terms.append_array(["HABEAS CORPUS", "SUBPOENA", "FORTISSIMO", "PIANO", "ALLEGRO", "ADAGIO", "KERNING", "LIGATURE"])
	for p in load("res://press_machine.gd").PAMPHLETS:
		terms.append(p.word)
	for t in terms:
		check(Levels.meaning(t) != "", "glossary explains %s" % t)
		check(Levels.say(t) != "", "glossary says how to pronounce %s" % t)
	for l in Levels.LIST:
		check(ResourceLoader.exists(l.scene), "level scene exists: %s" % l.scene)

# --- Riff-Raff Records ----------------------------------------------------------

func tables() -> Array: return get_nodes_in_group("turntable")

func test_music_setup() -> void:
	await _fresh("res://music.tscn")
	check(main.level_id == "music" and main.goal == 6, "music level configured")
	check(tables().size() == 3, "three turntables")
	check(get_nodes_in_group("block").is_empty(), "no foundry blocks in the music level")
	check(bots().size() == 9 and main.player != null, "player + 9 bots")
	check(main.get_node("Fortissimo").is_in_group("station"), "fortissimo speaker is a typing station")
	main._update_hud()
	check(main._hud_top.text.contains("RIFF-RAFF RECORDS") and main._hud_top.text.contains("Records: 0/6"), "HUD shows the level and goal")

func test_turntable_spins_and_plays() -> void:
	await _fresh("res://music.tscn")
	var m := meat(); m.ai_enabled = false; place(m, Vector3(0, 1, 17))
	var t: Node3D = tables()[0]
	park_everyone_else([main.player])
	place(main.player, t.global_position + Vector3(1.5, 0.7, 0))
	await frames(60)
	check(t.spin > 0.03 and t.spin < 0.08, "one egg spins the deck slowly (%.3f)" % t.spin)
	check(not t.is_typing(), "can't play a record until it's spun up")
	var helpers: Array = bots().slice(0, 3)
	for i in helpers.size():
		helpers[i].process_mode = Node.PROCESS_MODE_INHERIT # Disabled bodies leave the physics space.
		place(helpers[i], t.global_position + Vector3(-1.5, 0.7, i - 1.0))
		helpers[i].is_typing = true # Skips their movement: they just stand there.
	var before: float = t.spin
	await frames(60)
	check(t.spin - before > 0.15, "four eggs spin it faster (+%.2f)" % (t.spin - before))
	t.spin = 0.999
	for i in 30:
		await physics_frame
		if t.is_typing(): break
	check(t.is_typing() and main.player.is_typing, "full spin: the player starts typing")
	var word: String = t.target_phrase
	_type(t, word)
	check(main.score == 1 and t.spin == 0.0, "typing the term plays a record and resets the deck")
	check(main._hud_flash.text.contains(Levels.meaning(word)), "the Rosetta Stone flash explains %s" % word)

func test_dj_scratch_reverses_word() -> void:
	await _fresh("res://music.tscn")
	var m := meat(); m.ai_enabled = false
	var t: Node3D = tables()[1]
	park_everyone_else([main.player])
	t.spin = 1.0
	place(main.player, t.global_position + Vector3(2.2, 0.7, 0))
	await frames(5)
	check(t.is_typing(), "typing at a spun-up deck")
	var word: String = t.target_phrase
	check(t.display_phrase() == word, "word reads forwards before the DJ arrives")
	place(m, t.global_position + Vector3(-1.5, 1, 0))
	await frames(5)
	check(t.is_scratched(), "DJ on the deck scratches it")
	check(t.display_phrase() == t.reverse(word), "scratched: the word shows backwards (%s)" % t.display_phrase())
	main._update_hud()
	check(main._hud_prompt.text.contains(t.reverse(word)), "HUD prompt is backwards too")
	check(t.spin == 1.0, "a record being played isn't stopped by the scratch")
	_type(t, word)
	check(main.score == 1, "typing the real word still plays it")
	t.spin = 0.8
	place(main.player, Vector3(0, 0.7, 15))
	await frames(60)
	check(t.spin < 0.5, "scratching spins an idle deck down (%.2f)" % t.spin)
	place(m, Vector3(0, 1, -16))
	await frames(int(t.scratch_linger * 60) + 5)
	check(not t.is_scratched(), "the scratch wears off after the DJ leaves")

func test_fortissimo_blasts_dj() -> void:
	await _fresh("res://music.tscn")
	var m := meat(); m.ai_enabled = false
	var ff: Node3D = main.get_node("Fortissimo")
	var captive: Node3D = bots()[0]
	park_everyone_else([captive, main.player])
	place(m, ff.global_position + Vector3(6, 1, 0)); place(captive, ff.global_position + Vector3(7.5, 0.7, 0))
	await frames(3)
	m.grab(captive)
	await _walk_player_onto(ff)
	check(ff.is_typing(), "typing at the speaker")
	var before: Vector3 = m.global_position
	_type(ff, "FORTISSIMO")
	check(m.held_object == null and not captive.is_held, "blast makes the DJ drop its captive")
	check(m.stun_timer > 0.0, "DJ is stunned")
	await frames(20)
	check(m.global_position.distance_to(ff.global_position) > before.distance_to(ff.global_position), "DJ is blown away from the speaker")
	check(not ff.can_activate(), "speaker recharges")

func test_piano_hushes() -> void:
	await _fresh("res://music.tscn")
	var m := meat(); m.ai_enabled = false
	var tile: Vector3 = main.get_node("PianoTile").global_position
	var e: Node3D = bots()[0]
	park_everyone_else([e])
	for other in get_nodes_in_group("egghead"):
		if other != e:
			other.hushed = true # Parked eggs out of the AI's way, so only `e` is a candidate.
	place(e, tile + Vector3(0, 0.7, 0)); place(m, tile + Vector3(0, 1, 2.5))
	await frames(3)
	check(e.hushed and e.look.hush_amount() > 0.5, "piano hushes and fades the egg")
	check(not m.try_grab(), "hushed egg can't be grabbed")
	check(m._ai_pick_target(null) == null, "AI can't find a hushed egg")
	place(e, Vector3(-5, 0.7, 5))
	await frames(3)
	check(not e.hushed and m._ai_pick_target(null) == e, "leaving the tile makes it findable again")

func test_music_win() -> void:
	await _fresh("res://music.tscn")
	var t: Node3D = tables()[2]
	park_everyone_else([main.player])
	main.score = main.goal - 1
	t.spin = 1.0
	await _walk_player_onto(t)
	_type(t, t.target_phrase)
	check(not main.round_active and main.winner == "EGGHEADS", "eggheads win on the 6th record")
	check(main._hud_end.text.contains("Records played: 6/6"), "end screen uses the level's wording")

## The end screen lists each glossary term the player typed this round (once,
## in order) with its meaning; a round with none says how to learn one.
func test_words_learned_recap() -> void:
	await _fresh("res://music.tscn")
	var t: Node3D = tables()[2]
	park_everyone_else([main.player])
	meat().ai_enabled = false
	place(meat(), Vector3(15, 1, -15))
	t.spin = 1.0
	await _walk_player_onto(t)
	var first: String = t.target_phrase
	_type(t, first)
	check(main.learned == [first], "a typed term is remembered")
	main.learn(first)
	main.learn("NOT A GLOSSARY WORD")
	check(main.learned.size() == 1, "each term counts once, and non-terms are ignored")
	t.spin = 1.0
	for i in 30:
		await physics_frame
		if t.is_typing(): break
	var second: String = t.target_phrase
	check(t.is_typing() and second != first, "the turntable offers a new term")
	main.score = main.goal - 1
	_type(t, second)
	check(main.winner == "EGGHEADS", "the second record wins the round")
	check(main.learned == [first, second], "both terms are listed, in order")
	check(main._end_box.visible and main._recap_title.text.contains("LEARNED"), "end screen shows the words-learned card")
	var cells: Array = main._recap_grid.get_children()
	check(cells.size() == 6 and cells[0].text == first and cells[1].text == Levels.meaning(first) \
		and cells[3].text == second and cells[4].text == Levels.meaning(second), "each row is the term and its meaning")
	check(main._flash_timer <= 0.0, "the last point's card doesn't cover the end screen")
	main.start_round()
	check(main.learned.is_empty(), "a new round starts a new list")
	main.end_round("MEATHEADS")
	check(main._recap_title.text.begins_with("No words"), "a round with no words says so")

func test_music_soak() -> void:
	await _fresh("res://music.tscn", int(OS.get_environment("SOAK_SEED")) if OS.get_environment("SOAK_SEED") != "" else 1)
	var max_spin := 0.0
	var scratched := false
	for i in 2400:
		await physics_frame
		if i % 15 == 0:
			for t in tables():
				max_spin = max(max_spin, t.spin)
				scratched = scratched or t.is_scratched()
	print("    music soak: heat=%d, max spin=%.2f, scratched=%s" % [main.heat, max_spin, scratched])
	check(max_spin >= 1.0, "bots spin a turntable all the way up")
	check(scratched, "the DJ AI scratches a turntable")
	check(main.heat > 0, "the DJ AI causes chaos")

# --- The Steam-Powered Press ----------------------------------------------------

func press() -> Node: return main.get_node("PressMachine")
func type_blocks() -> Array: return get_nodes_in_group("type_block")
func block_for(letter: String) -> Node3D:
	for b in type_blocks():
		if b.letters == letter: return b
	return null

func test_press_setup() -> void:
	await _fresh("res://press.tscn")
	check(main.level_id == "press" and main.goal == 2, "press level configured")
	check(press().word() == "FIAT" and press().slots.size() == 4, "first pamphlet is FIAT")
	check(type_blocks().size() == 4, "one block per letter")
	check(block_for("T").needs_mortise() and block_for("F").is_ligature_half() and block_for("I").is_ligature_half(),
		"T needs kerning, F+I are ligature halves")
	check(not block_for("A").needs_mortise() and not block_for("A").is_ligature_half(), "A is a plain letter")
	check(block_for("T").next_station() == main.get_node("MortiseSaw"), "a kern block's next stop is the saw")
	check(block_for("F").next_station() == main.get_node("LigatureAnvil"), "a ligature half's next stop is the anvil")
	check(block_for("A").next_station() == press(), "a plain block goes straight to the chase")
	main._update_hud()
	check(main._hud_top.text.contains("PAMPHLET \"FIAT\""), "HUD shows the pamphlet")

func test_kern_block_needs_the_saw() -> void:
	await _fresh("res://press.tscn")
	var m := meat(); m.ai_enabled = false
	park_everyone_else([])
	var t := block_for("T")
	place(t, press().chase_area.global_position + Vector3(-0.5, 0, 0))
	await frames(3)
	check(not t.is_set and press().slots[3] == null, "unkerned T is rejected by the chase")
	check(main._hud_flash.text.contains("KERN"), "the rejection explains kerning")
	await frames(40)
	check(not press().chase_area.overlaps_body(t), "rejected block is shoved back out")
	place(t, main.get_node("MortiseSaw").global_position + Vector3(0, 0.7, 0))
	await frames(60)
	check(t.mortised and not t.needs_mortise(), "the saw notches it")
	check(main._hud_flash.text.contains(Levels.meaning("KERNING")), "and explains kerning")
	place(t, press().chase_area.global_position + Vector3(-0.5, 0, 0))
	await frames(3)
	check(t.is_set and press().slots[3] == t, "the kerned T sets in its slot")
	check(t.global_position.distance_to(press().slot_position(3)) < 0.01, "snapped into slot 4")

func test_ligature_needs_the_anvil() -> void:
	await _fresh("res://press.tscn")
	var m := meat(); m.ai_enabled = false
	park_everyone_else([main.player])
	var f := block_for("F"); var i := block_for("I")
	place(f, press().chase_area.global_position)
	await frames(3)
	check(not f.is_set and main._hud_flash.text.contains("FRAGILE"), "a lone F is too fragile for the chase")
	var anvil: Node3D = main.get_node("LigatureAnvil")
	place(f, anvil.global_position + Vector3(-1, 0.7, -1))
	await _walk_player_onto(anvil, Vector3(2, 0.7, 1))
	check(not anvil.is_typing(), "one half isn't enough")
	place(i, anvil.global_position + Vector3(-1, 0.7, 1))
	for n in 30:
		await physics_frame
		if anvil.is_typing(): break
	check(anvil.is_typing() and anvil.target_phrase == "LIGATURE", "both halves: type LIGATURE")
	_type(anvil, "LIGATURE")
	await frames(2)
	var fused := block_for("FI")
	check(fused != null and fused.is_fused and fused.indices == [0, 1], "F+I cast as one FI block")
	check(not is_instance_valid(f) and not is_instance_valid(i), "the halves are used up")
	check(fused.mass > 1.0, "the ligature is heavier")
	check(fused.next_station() == press(), "the ligature goes to the chase")
	place(fused, press().chase_area.global_position)
	await frames(3)
	check(fused.is_set and press().slots[0] == fused and press().slots[1] == fused, "FI fills two slots")

## Put every block of the current pamphlet into the chase, the honest way round.
func _fill_chase() -> void:
	var p := press()
	for b in type_blocks():
		if b.needs_mortise():
			b.mortise()
	var halves := type_blocks().filter(func(b): return b.is_ligature_half())
	if halves.size() == 2:
		p.fuse(halves[0], halves[1], Vector3(0, 0, 0))
		await frames(1)
	for b in type_blocks():
		if not b.is_set:
			place(b, p.chase_area.global_position)
			await frames(2)

func test_press_prints_pamphlet_and_wins() -> void:
	await _fresh("res://press.tscn")
	var m := meat(); m.ai_enabled = false
	park_everyone_else([main.player])
	var lever: Node3D = press().lever
	await _walk_player_onto(lever)
	check(not lever.is_typing(), "can't print with an empty chase")
	place(main.player, Vector3(0, 0.7, 15))
	await _fill_chase()
	check(press().is_full() and press().slot_text() == "F I A T", "chase full: F I A T")
	await _walk_player_onto(lever)
	check(lever.is_typing(), "full chase: the lever is live")
	var term: String = lever.target_phrase
	_type(lever, term)
	check(main.score == 1 and not press().is_full(), "printing scores and clears the chase")
	check(main._hud_flash.text.contains("FIAT") and main._hud_flash.text.contains(Levels.meaning(term)), "flash names the pamphlet and explains %s" % term)
	await frames(2)
	check(type_blocks().is_empty(), "printed type is removed")
	await frames(90)
	check(press().word() == "WAFT" and type_blocks().size() == 4, "the next pamphlet's type is cast")
	check(block_for("W").needs_mortise() and block_for("F").lig_id == "FT", "WAFT: kern the W, fuse F+T")
	place(main.player, Vector3(0, 0.7, 15))
	await _fill_chase()
	check(press().slot_text() == "W A F T", "chase full: W A F T")
	await _walk_player_onto(lever)
	_type(lever, lever.target_phrase)
	check(not main.round_active and main.winner == "EGGHEADS", "two pamphlets win the round")

func test_gearbox_jam_and_ink() -> void:
	await _fresh("res://press.tscn")
	var m := meat(); m.ai_enabled = false
	park_everyone_else([main.player])
	await _fill_chase()
	check(press().wants_meathead(), "a filling chase lures the Luddite")
	place(m, press().gearbox_area.global_position + Vector3(0, 0.2, 0))
	await frames(30)
	check(not press().is_jammed(), "a brush past the gearbox doesn't jam it")
	await frames(40)
	check(press().is_jammed(), "leaning on the gearbox jams the press")
	check(main.heat >= 2, "jamming earns heat")
	var ink := main.get_children().filter(func(n): return n.get("is_ink") == true)
	check(ink.size() == 1, "the jam sprays ink")
	await _walk_player_onto(press().lever)
	check(not press().lever.is_typing(), "a jammed press can't print")
	var e: Node3D = main.player
	place(e, ink[0].global_position + Vector3(0, 0.7, 0))
	await frames(3)
	check(e.inked, "ink slows the egghead")
	place(m, Vector3(0, 1, -16))
	place(e, Vector3(0, 0.7, 15))
	await frames(int(press().jam_time * 60) + 5)
	check(not press().is_jammed(), "the jam clears")
	place(m, press().gearbox_area.global_position + Vector3(0, 0.2, 0))
	await frames(80)
	check(not press().is_jammed(), "grace period: can't re-jam straight away")
	await _walk_player_onto(press().lever)
	check(press().lever.is_typing(), "unjammed press prints again")

func test_stray_type_returns_to_case() -> void:
	await _fresh("res://press.tscn")
	var m := meat(); m.ai_enabled = false; place(m, Vector3(0, 1, -16))
	park_everyone_else([])
	var a := block_for("A")
	a.stray_time = 1.0
	place(a, Vector3(-18.8, 0.7, 18.8)) # Wedged in the corner.
	await frames(30)
	check(a.global_position.x > -18.8 and a.global_position.z < 18.8, "the cambered edge eases type off the walls")
	place(a, Vector3(6, 0.7, 12)) # Abandoned in the open, nobody pushing it.
	await frames(70)
	var p := a.global_position
	check(p.x > -13.5 and p.x < -7.5 and p.z > -8.5 and p.z < -1.5, "stray type goes back to the type case (%s)" % p)

func test_press_soak() -> void:
	await _fresh("res://press.tscn", int(OS.get_environment("SOAK_SEED")) if OS.get_environment("SOAK_SEED") != "" else 1)
	var start := {}
	for b in type_blocks():
		start[b] = b.global_position
	var progressed := 0
	for i in 2400:
		await physics_frame
	var moved := 0
	for b in start:
		if not is_instance_valid(b):
			continue
		if b.global_position.distance_to(start[b]) > 3.0:
			moved += 1
		if b.is_set or b.mortised or b.next_station().holds_block(b):
			progressed += 1
	print("    press soak: heat=%d, blocks moved=%d, blocks at their next station=%d, chase=%s, jammed=%s" % [
		main.heat, moved, progressed, press().slot_text(), press().is_jammed()])
	check(moved >= 2, "bots push type around")
	check(progressed >= 1, "bots get at least one block to the saw / anvil / chase")
	check(main.heat > 0, "the Luddite AI causes chaos")

# --- Training (the guided first round) ---------------------------------------

func _forget_training() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Training.DONE_FILE))

## Wait up to `seconds` for cond() to hold; returns whether it did.
func until(cond: Callable, seconds: float) -> bool:
	for i in int(seconds * 60):
		if cond.call():
			return true
		await physics_frame
	return cond.call()

func test_training_walkthrough() -> void:
	_forget_training()
	await _fresh("res://music.tscn")
	main.start_training()
	await frames(2)
	var tr: Training = main.training
	check(tr != null and tr.step == Training.Step.WALK, "training starts at the WALK step")
	check(bots().all(func(e): return e.process_mode == Node.PROCESS_MODE_DISABLED), "classmates wait during training")
	await frames(60)
	check(main.time_left == main.round_time, "the clock is frozen during training")
	var p: Node3D = main.player
	place(p, tr.table.global_position + Vector3(0.6, 0.7, 0.3))
	check(await until(func(): return tr.step == Training.Step.TYPE, 1.0), "standing on the turntable -> TYPE step")
	check(await until(func(): return tr.table.is_typing(), 6.0), "the lesson's turntable spins up quickly")
	_type(tr.table, tr.table.target_phrase)
	check(main.score == 1, "typing the term plays a record")
	check(await until(func(): return tr.step == Training.Step.GRAB, 6.0), "after reading the card -> GRAB step")
	check(await until(func(): return p.is_held, 8.0), "the Meathead walks over and grabs the player")
	for i in p.struggle_presses_needed + 2:
		var ev := InputEventAction.new(); ev.action = "egghead_move_up"; ev.pressed = true
		p._unhandled_input(ev)
		await frames(2)
	check(await until(func(): return not p.is_held, 2.0), "mashing WASD wriggles free")
	check(await until(func(): return tr.step == Training.Step.CHARGE, 4.0), "escaping -> CHARGE step")
	check(await until(func(): return main.meathead.is_charging, 5.0), "the Meathead charges")
	check(await until(func(): return tr.step == Training.Step.READY, 8.0), "after the charge -> READY step")
	check(main.time_left == main.round_time, "still no clock during the lesson")
	var go := InputEventAction.new(); go.action = "ui_accept"; go.pressed = true
	tr._unhandled_input(go)
	await frames(3)
	check(main.training == null and main.round_active, "Enter starts the real round")
	check(main.score == 0 and main.meathead.ai_enabled and main.meathead.scripted_intent == null, "real round: score reset, AI on")
	check(bots().all(func(e): return e.process_mode == Node.PROCESS_MODE_INHERIT), "classmates join the real round")
	await frames(30)
	check(main.time_left < main.round_time, "the clock runs in the real round")
	check(Training.done_before(), "finishing training is remembered")
	_forget_training()

func test_title_offers_training() -> void:
	_forget_training()
	_teardown()
	main = load("res://music.tscn").instantiate()
	main.switch_scenes = false
	root.add_child(main)
	await frames(2)
	check(main.title_screen.selected_level() == "training", "a first visit lands on Training")
	var up := InputEventAction.new(); up.action = "ui_down"; up.pressed = true
	main.title_screen._unhandled_input(up)
	check(main.title_screen.selected_level() == "music", "Down from Training picks the first level")
	var back := InputEventAction.new(); back.action = "ui_up"; back.pressed = true
	main.title_screen._unhandled_input(back)
	var go := InputEventAction.new(); go.action = "ui_accept"; go.pressed = true
	main.title_screen._unhandled_input(go)
	await frames(3)
	check(main.training != null and main.round_active and not paused, "start on the Training row begins training")
	var skip := InputEventAction.new(); skip.action = "skip_training"; skip.pressed = true
	main.training._unhandled_input(skip)
	await frames(2)
	check(main.training == null and main.meathead.ai_enabled, "Tab skips to the real round")
	_teardown()
	main = load("res://music.tscn").instantiate()
	main.switch_scenes = false
	root.add_child(main)
	await frames(2)
	check(main.title_screen.selected_level() == "music", "once trained, the title lands on the level")
	_forget_training()
