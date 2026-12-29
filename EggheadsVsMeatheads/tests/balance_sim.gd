extends SceneTree
## Balance check (run nightly by CI via ci/nightly.sh): AI Meathead + bots, with a "competent player"
## that teleports to whatever station is ready after a reaction delay and types
## at ~4 letters/second. Prints when each point is scored.
##   LEVEL=res://press.tscn SEED=3 godot --headless --fixed-fps 60 -s res://tests/balance_sim.gd

var main: Node

func _initialize() -> void:
	for a in [["Controls", "res://controls.gd"], ["Sfx", "res://sfx.gd"]]:
		var n: Node = load(a[1]).new()
		n.name = a[0]
		root.add_child(n)
		if a[0] == "Sfx":
			n.silent = true
	_run.call_deferred()

func _run() -> void:
	var level := OS.get_environment("LEVEL") if OS.get_environment("LEVEL") != "" else "res://music.tscn"
	main = load(level).instantiate()
	main.show_title = false
	main.rng_seed = int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 1
	root.add_child(main)
	var busy := 0.0
	var typing_at: Node = null
	var typed := 0
	var t := 0.0
	var last_score := 0
	var seen := {}
	while main.round_active and t < main.round_time + 5.0:
		await physics_frame
		t += 1.0 / 60.0
		if typing_at:
			busy -= 1.0 / 60.0
			if busy <= 0.0:
				if typing_at.is_typing() and typed < typing_at.target_phrase.length():
					typing_at.type_char(typing_at.target_phrase[typed])
					typed += 1
					busy = 0.25
				else:
					typing_at = null
			continue
		# Between typing jobs the player plays like a bot (pushes, dodges).
		main.player.is_player = OS.get_environment("IDLE_PLAYER") != ""
		if main.player.is_cracked or main.player.is_held or main.player.stun_timer > 0:
			continue
		for s in get_nodes_in_group("station"):
			if s.can_activate() and s.is_in_group("objective"): # Objective stations only.
				main.player.is_player = true
				main.player.global_position = s.trigger_area.global_position + Vector3(1.0, 0.7, 0.5)
				main.player.linear_velocity = Vector3.ZERO
				await physics_frame
				await physics_frame
				if s.is_typing():
					typing_at = s
					typed = 0
					busy = 3.0 # Walk over + read the word.
				break
		if int(t * 60) % 1200 == 0 and OS.get_environment("TRACE") != "":
			var st := []
			for b in get_nodes_in_group("type_block"):
				st.append("%s@(%.0f,%.0f)%s%s%s" % [b.letters, b.global_position.x, b.global_position.z, " set" if b.is_set else "", " KERN" if b.needs_mortise() else "", " half" if b.is_ligature_half() else ""])
			var m = main.meathead
			if OS.get_environment("BOTS") != "":
				for e in get_nodes_in_group("egghead"):
					print("      %s@(%.0f,%.0f,%.1f) tgt=%s cracked=%s stun=%.1f typing=%s held=%s" % [e.name, e.global_position.x, e.global_position.z, e.global_position.y,
						e._bot_target_block.letters if e._bot_target_block and is_instance_valid(e._bot_target_block) else "-", e.is_cracked, e.stun_timer, e.is_typing, e.is_held])
			print("  %5.0fs  %s  meat@(%.0f,%.0f) target=%s held=%s stun=%.1f lure=%s rest=%.1f player@(%.0f,%.0f)" % [t, ", ".join(st), m.global_position.x, m.global_position.z,
				m._ai_target.name if m._ai_target else "-", m.held_object.name if m.held_object else "-", m.stun_timer, m._ai_lure.name if m._ai_lure else "-", m._ai_rest,
				main.player.global_position.x, main.player.global_position.z])
		for b in get_nodes_in_group("type_block"):
			for ev in [["mortised", b.mortised], ["fused", b.is_fused], ["set", b.is_set]]:
				var k: String = b.letters + " " + ev[0] + str(b.get_instance_id())
				if ev[1] and not seen.has(k):
					seen[k] = true
					if OS.get_environment("EVENTS") != "":
						print("  %5.1fs  %s %s" % [t, b.letters, ev[0]])
		if main.score != last_score:
			last_score = main.score
			print("  %5.1fs  score %d/%d" % [t, main.score, main.goal])
	print("%s seed %s: winner=%s at %.0fs, score %d/%d, heat %d, clock %ds" % [level, main.rng_seed, main.winner, t, main.score, main.goal, main.heat, main.round_time])
	quit(0)
