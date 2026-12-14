extends TypingStation
## Riff-Raff Records turntable: the Egghead objective in the Music level.
## Eggheads standing on the deck spin it up (the more of them, the faster:
## "the Orchestra running on treadmill-like record players"). Once it is
## spinning at full speed the player can step on and type the music term to
## play a record into the Victory Jukebox.
##
## THE DJ (Meathead) standing on a deck SCRATCHES it: the record spins down,
## and for a few seconds whoever is typing there sees the word BACKWARDS.

@export var words: PackedStringArray = [
	"CRESCENDO", "STACCATO", "LEGATO", "TEMPO", "CODA",
	"RUBATO", "OCTAVE", "ARPEGGIO", "CADENZA", "SFORZANDO",
]
@export var spin_per_egg: float = 0.05 ## Spin gained per second per Egghead on the deck.
@export var max_counted: int = 4 ## More eggs than this don't help (it's crowded).
@export var spin_decay: float = 0.02 ## Lost per second while nobody is on it.
@export var scratch_drain: float = 0.35 ## Lost per second while the DJ scratches it.
@export var scratch_linger: float = 3.0 ## Seconds the word stays backwards after a scratch.

var spin: float = 0.0 ## 0..1; full = ready to play.
var scratch_timer: float = 0.0
var _last_word: String = ""
var _disc_angle: float = 0.0
var _was_scratched: bool = false

@onready var disc: Node3D = $Disc

func _ready() -> void:
	super._ready()
	add_to_group("turntable")
	add_to_group("objective")
	add_to_group("crowd_spot")
	add_to_group("meathead_lure")

func is_scratched() -> bool:
	return scratch_timer > 0.0

func _physics_process(delta: float) -> void:
	var eggs := 0
	var dj := false
	for b in trigger_area.get_overlapping_bodies():
		if b.has_method("is_egghead") and b.can_be_targeted():
			eggs += 1
		elif b.is_in_group("meathead"):
			dj = true

	if dj:
		scratch_timer = scratch_linger
		if not is_typing():
			spin = maxf(0.0, spin - scratch_drain * delta)
		if not _was_scratched:
			SoundFX.play_sfx("scratch", -2.0)
	else:
		scratch_timer = maxf(0.0, scratch_timer - delta)
		if eggs > 0:
			spin = minf(1.0, spin + spin_per_egg * mini(eggs, max_counted) * delta)
		elif spin < 1.0:
			spin = maxf(0.0, spin - spin_decay * delta)
	_was_scratched = dj

	# Spin the vinyl: backwards while it's being scratched.
	_disc_angle += delta * (-6.0 if dj else spin * 8.0)
	disc.rotation.y = _disc_angle

	super._physics_process(delta)
	if is_typing():
		_update_ui() # Scratching can flip the word mid-typing.

func can_activate() -> bool:
	var game = get_tree().get_first_node_in_group("game")
	if game and not game.round_active:
		return false
	return spin >= 1.0 or is_typing()

func choose_phrase() -> String:
	var w := _last_word
	while w == _last_word:
		w = words[randi() % words.size()]
	_last_word = w
	return w

func display_phrase() -> String:
	var shown := super.display_phrase()
	return reverse(shown) if is_scratched() else shown

static func reverse(s: String) -> String:
	var out := ""
	for i in range(s.length() - 1, -1, -1):
		out += s[i]
	return out

func idle_text() -> String:
	if is_scratched():
		return "TURNTABLE\nSCRATCHED! (%d%%)" % int(spin * 100)
	if spin >= 1.0:
		return "TURNTABLE\nSPUN UP! step on & type"
	return "TURNTABLE\nstand here to spin it up  %d%%" % int(spin * 100)

func _update_ui() -> void:
	ui_label.text = "%sTYPE: %s\n%s_" % ["SCRATCHED! (backwards)\n" if is_scratched() else "", display_phrase(), current_input]

func on_success() -> void:
	spin = 0.0
	var game = get_tree().get_first_node_in_group("game")
	if game:
		game.add_score(target_phrase, "%s! A record plays on the Jukebox" % target_phrase)
	for j in get_tree().get_nodes_in_group("jukebox"):
		j.pulse()

# --- Bot / AI interface ------------------------------------------------------

## How much this deck needs Eggheads on it (bots go where it's highest).
func crowd_need() -> float:
	return 0.0 if spin >= 1.0 else 1.0 - spin * 0.5

## The DJ AI comes to scratch decks that are nearly ready.
func wants_meathead() -> bool:
	return spin > 0.4 and not is_scratched()

func lure_position() -> Vector3:
	return global_position
