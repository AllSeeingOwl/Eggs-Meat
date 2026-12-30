extends SceneTree
## Renders the README screenshots (and the CI screenshot artifact): the title
## screen, each level mid-round, and a character close-up. Needs a real
## renderer, so run it under a display (xvfb on Linux), not --headless:
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##     --resolution 1280x720 --fixed-fps 60 -s res://tests/screenshots.gd
##
## OUT=<dir> sets where the PNGs go (default: user://screenshots).
## SHOTS=title,music limits the run to some of them.

const SHOTS := [
	# [name, scene, seconds to play first, setup function or "", show title]
	["title-screen", "res://music.tscn", 1.0, "", true],
	["music", "res://music.tscn", 20.0, "music_typing", false],
	["screenshot", "res://main.tscn", 6.0, "foundry_typing", false],
	["press", "res://press.tscn", 20.0, "press_typing", false],
	["characters", "res://main.tscn", 1.0, "closeup", false],
	["end-screen", "res://music.tscn", 4.0, "music_end", false],
]

var main: Node

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out := OS.get_environment("OUT")
	if out == "":
		out = ProjectSettings.globalize_path("user://screenshots")
	DirAccess.make_dir_recursive_absolute(out)
	var only := OS.get_environment("SHOTS").split(",", false)
	for shot in SHOTS:
		if not only.is_empty() and not only.has(shot[0]):
			continue
		Engine.set_meta(&"evm_skip_title_once", false)
		Engine.set_meta(&"evm_last_firewall", "NONE")
		paused = false
		main = load(shot[1]).instantiate()
		main.show_title = shot[4]
		main.switch_scenes = false
		main.rng_seed = 1
		root.add_child(main)
		for i in int(shot[2] * 60):
			await process_frame
		if shot[3] != "":
			await call(shot[3])
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = out.path_join(shot[0] + ".png")
		root.get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
		main.queue_free()
		await process_frame
		await process_frame
	print("All screenshots saved.")
	quit(0)

func music_typing() -> void:
	var t = get_nodes_in_group("turntable")[2]
	t.spin = 1.0
	main.player.global_position = t.global_position + Vector3(1.6, 0.7, 0.8)
	for i in 10: await process_frame
	if t.is_typing():
		var w: String = t.target_phrase
		for c in w.substr(0, 3): t.type_char(c)
	main.meathead.ai_enabled = false
	main.meathead.global_position = t.global_position + Vector3(-1.6, 1, -1.0)
	for i in 6: await process_frame
	main.meathead.ai_enabled = true

func foundry_typing() -> void:
	main.start_round("NO_VOWELS")
	main._overlay_timer = 0.0 # Show the arena, not the control overlay.
	var forge = main.get_node("Forge")
	var blocks = get_nodes_in_group("block")
	blocks[0].lock_in()
	blocks[1].lock_in()
	blocks[0].global_position = forge.global_position + Vector3(-1.8, 0.6, -1.6)
	blocks[1].global_position = forge.global_position + Vector3(1.9, 0.6, 1.7)
	blocks[2].global_position = forge.global_position + Vector3(-1.5, 0.6, 1.4)
	main.score = 1
	main.player.global_position = forge.global_position + Vector3(0.8, 0.7, 0.2)
	main.meathead.ai_enabled = false
	main.meathead.global_position = forge.global_position + Vector3(-11.0, 1, -9.0)
	main.meathead.facing = Vector3(1, 0, 0.6).normalized()
	main.meathead.spill_grease()
	main.meathead.global_position = forge.global_position + Vector3(-9.0, 1, -7.4)
	main.meathead.freeze = true # Pose it for the shot.
	for i in 20: await process_frame
	if forge.is_typing():
		var w: String = forge.target_phrase
		for c in w.substr(0, 3): forge.type_char(c)
	main.on_block_locked(blocks[1], "TRUSS") # Real scoring path: 2/5 and the Rosetta card.
	for i in 6: await process_frame

func press_typing() -> void:
	var anvil = main.get_node("LigatureAnvil")
	var halves = get_nodes_in_group("type_block").filter(func(b): return b.is_ligature_half())
	if halves.size() == 2:
		halves[0].global_position = anvil.global_position + Vector3(-1.2, 0.7, -0.6)
		halves[1].global_position = anvil.global_position + Vector3(0.4, 0.7, -0.9)
	main.player.global_position = anvil.global_position + Vector3(1.8, 0.7, 1.2)
	for i in 20: await process_frame
	if anvil.is_typing():
		for c in "LIGA": anvil.type_char(c)
	for i in 4: await process_frame

## The end of a won round: the result and the words-learned card.
func music_end() -> void:
	for term in ["TEMPO", "CRESCENDO", "STACCATO", "ARPEGGIO"]:
		main.learn(term)
	main.score = main.goal - 1
	main.learn("CODA")
	main.add_score("CODA", "CODA! A record plays on the Jukebox") # Real path: the 6th record wins.
	for i in 30: await process_frame

func closeup() -> void:
	main._overlay_timer = 0.0
	main.meathead.ai_enabled = false
	main.meathead.global_position = Vector3(-9.5, 1, 7.5)
	main.meathead.facing = Vector3(-1, 0, 0.6).normalized()
	var eggs = get_nodes_in_group("egghead")
	for i in eggs.size():
		eggs[i].is_typing = true # Hold still.
		eggs[i].linear_velocity = Vector3.ZERO
		eggs[i].global_position = Vector3(-15.5 + (i % 4) * 1.3, 0.7, 10.5 - (i / 4) * 1.4)
	eggs[1].apply_stun(30.0, Vector3.ZERO)
	main.camera.global_position = Vector3(-11.5, 5.0, 17.5)
	main.camera.look_at(Vector3(-12.5, 0.8, 9.5))
	for i in 5: await process_frame
	main.meathead.grab(eggs[5])
	eggs[6].crack()
	main._flash_timer = 0.0 # Hide the intro card.
	for i in 12: await process_frame
