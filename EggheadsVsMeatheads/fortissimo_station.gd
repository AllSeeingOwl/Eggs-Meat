extends TypingStation
## FORTISSIMO speaker (Music module). Type it and the speaker lets out a huge
## blast: a Meathead within range drops whatever it holds, is blown back and
## stunned. Long-ish cooldown.

@export var phrase: String = "FORTISSIMO"
@export var cooldown: float = 15.0
@export var blast_radius: float = 11.0
@export var stun_time: float = 2.5

var cooldown_timer: float = 0.0

func _ready() -> void:
	super._ready()
	target_phrase = phrase

func can_activate() -> bool:
	var game = get_tree().get_first_node_in_group("game")
	if game and not game.round_active:
		return false
	return cooldown_timer <= 0.0

func choose_phrase() -> String:
	return phrase

func idle_text() -> String:
	if cooldown_timer > 0.0:
		return "FORTISSIMO\nrecharging %ds" % ceili(cooldown_timer)
	return "FORTISSIMO\n(sound blast: stuns the DJ)"

func _physics_process(delta: float) -> void:
	cooldown_timer = max(0.0, cooldown_timer - delta)
	super._physics_process(delta)

func on_success() -> void:
	cooldown_timer = cooldown
	var hit := 0
	for m in get_tree().get_nodes_in_group("meathead"):
		var away: Vector3 = m.global_position - global_position
		away.y = 0
		if away.length() > blast_radius:
			continue
		hit += 1
		if m.held_object != null:
			m.release(Vector3(0, 4, 0))
		var dir := away.normalized() if away.length() > 0.1 else Vector3.FORWARD
		m.apply_stun(stun_time, dir * 8.0)
	var game = get_tree().get_first_node_in_group("game")
	if game:
		game.juice("blast", 0.45)
		game.flash(("FORTISSIMO! The DJ is blown off its feet." if hit > 0 else "FORTISSIMO! ...but the DJ was out of range.") \
			+ "\n" + Levels.rosetta("FORTISSIMO"))
