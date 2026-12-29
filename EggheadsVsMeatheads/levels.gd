class_name Levels
## Level registry for the title-screen menu, plus the "Rosetta Stone" glossary:
## every term the game asks you to type has a one-line meaning that is flashed
## when you use it, so the word and what it does stick together.

const LIST := [
	{
		"id": "music",
		"scene": "res://music.tscn",
		"name": "Riff-Raff Records",
		"tier": "BASIC",
		"subject": "Music",
		"egghead": [
			"Play 6 records on the Victory Jukebox before 2:30.",
			"Stand on a TURNTABLE to spin it up (more eggs = faster).",
			"When it's spinning, type the music term to play a record.",
			"WASD move  ·  type at stations  ·  Esc step away",
			"Charges CRACK you. Grabbed? Mash WASD to wriggle free.",
		],
		"meathead": [
			"THE DJ: stop the music until time runs out.",
			"Stand on a turntable to SCRATCH it: it spins down, and",
			"the word plays BACKWARDS for whoever is typing there.",
			"Arrows move  ·  Enter charge  ·  R-Shift grab / yeet",
			"R-Ctrl grease  ·  /  belly-flop  ·  or use a gamepad",
		],
		"knowledge": [
			"FORTISSIMO (speaker, type it): sound blast stuns the DJ",
			"PIANO (pale tile): hushed - the Meathead can't find you",
			"ALLEGRO (green tile): run faster",
			"ADAGIO (brown tile): slow, but grab- and charge-proof",
		],
	},
	{
		"id": "foundry",
		"scene": "res://main.tscn",
		"name": "The Foundry of Force",
		"tier": "STANDARD",
		"subject": "Engineering & Law",
		"egghead": [
			"Temper 5 iron blocks before the 3:00 clock runs out.",
			"Shove grey blocks onto the orange FORGE (bots help).",
			"Stand on the Forge and type the word to temper one.",
			"WASD move  ·  type at stations  ·  Esc step away",
			"Charges CRACK you. Grabbed? Mash WASD to wriggle free.",
		],
		"meathead": [
			"Stop them until time runs out. Chaos earns HEAT.",
			"Arrows move  ·  Enter charge  ·  R-Shift grab / yeet",
			"R-Ctrl grease  ·  /  belly-flop  ·  or use a gamepad",
			"Clumsy on purpose: laggy controls, winded after flops.",
			"The AI plays until you touch the controls (F2: AI).",
		],
		"knowledge": [
			"HABEAS CORPUS (blue, type it): free a grabbed Egghead",
			"SUBPOENA (purple, type it): haul Meathead to the stand",
			"ALLEGRO (green tile): run faster",
			"ADAGIO (brown tile): slow, but grab- and charge-proof",
			"OBSIDIAN (black tile): immune to belly-flops",
		],
	},
	{
		"id": "press",
		"scene": "res://press.tscn",
		"name": "The Steam-Powered Press",
		"tier": "ADVANCED",
		"subject": "Printing & History",
		"egghead": [
			"Print 2 pamphlets before 5:00. Each word is letter blocks.",
			"Push the blocks into the CHASE (the press bed).",
			"KERN blocks bang into their neighbour: SAW them first.",
			"LIGATURE halves snap alone: shove both onto the ANVIL,",
			"type LIGATURE to fuse them. Full chase? Type at the PRESS.",
		],
		"meathead": [
			"THE LUDDITE: wreck the machine until time runs out.",
			"Lean on the GEARBOX to jam the press: it sprays ink",
			"(slows Eggheads) and can't print for a while.",
			"Arrows move  ·  Enter charge  ·  R-Shift grab / yeet",
			"R-Ctrl grease  ·  /  belly-flop  ·  or use a gamepad",
		],
		"knowledge": [
			"KERNING: notch a block so two letters can sit closer",
			"LIGATURE: two letters cast as one strong block",
			"HABEAS CORPUS (blue, type it): free a grabbed Egghead",
			"OBSIDIAN (black tile): immune to belly-flops",
		],
	},
]

const GLOSSARY := {
	# Music
	"CRESCENDO": "gradually getting louder",
	"STACCATO": "short, detached notes",
	"LEGATO": "smooth, connected notes",
	"TEMPO": "the speed of the music",
	"CODA": "the closing section of a piece",
	"RUBATO": "stretching the tempo for expression",
	"OCTAVE": "the same note at double the pitch",
	"ARPEGGIO": "a chord played one note at a time",
	"CADENZA": "a showy solo passage",
	"SFORZANDO": "a sudden, strong accent",
	"FORTISSIMO": "very loud",
	"PIANO": "soft, quiet",
	"ALLEGRO": "fast and lively",
	"ADAGIO": "slow and stately",
	# Geology
	"OBSIDIAN": "glassy black rock made when lava cools fast",
	# Engineering
	"TENSILE": "about stretching force: how hard you can pull before it breaks",
	"TRUSS": "a frame of triangles that spreads a load",
	"CANTILEVER": "a beam held up at one end only",
	"KEYSTONE": "the top stone that locks an arch",
	"GIRDER": "a big main support beam",
	"RIVET": "a metal pin that fastens plates for good",
	"ALLOY": "a metal mixed from two or more elements",
	"ARCH": "a curve that turns weight into sideways push",
	"FULCRUM": "the pivot point of a lever",
	"TORQUE": "turning force",
	# Law
	"HABEAS CORPUS": "'you have the body': a writ to free someone held unlawfully",
	"SUBPOENA": "'under penalty': a writ ordering someone to appear",
	# Printing
	"KERNING": "cutting type so two letters sit closer together",
	"LIGATURE": "two or more letters cast as a single piece of type",
	"PLATEN": "the flat plate that presses the paper onto the type",
	"TYMPAN": "the padded frame that holds the paper",
	"FRISKET": "the mask that keeps the margins clean",
	"QUOIN": "a wedge that locks the type tight in the chase",
	"CHASE": "the iron frame that holds the set type",
	"COMPOSITOR": "the person who sets the type",
	"MATRIX": "the mould a piece of type is cast from",
	"GUTENBERG": "Mainz goldsmith whose press (c. 1440) started the printing revolution",
	"FIAT": "'let it be done': an official order",
	"WAFT": "to drift gently through the air",
	"FLAW": "a weakness or fault",
}

## How to say each term (the Blueprint's "FORTE | Loud - For-tay" format).
## Stressed syllable in capitals.
const SAY := {
	"CRESCENDO": "kreh-SHEN-doh", "STACCATO": "stuh-KAH-toh", "LEGATO": "leh-GAH-toh",
	"TEMPO": "TEM-poh", "CODA": "KOH-duh", "RUBATO": "roo-BAH-toh", "OCTAVE": "OCK-tiv",
	"ARPEGGIO": "ar-PEH-jee-oh", "CADENZA": "kuh-DEN-zuh", "SFORZANDO": "sfort-SAHN-doh",
	"FORTISSIMO": "for-TISS-ee-moh", "PIANO": "pee-AH-noh", "ALLEGRO": "uh-LEG-roh",
	"ADAGIO": "uh-DAH-jee-oh",
	"TENSILE": "TEN-sile", "TRUSS": "TRUSS", "CANTILEVER": "KAN-tih-lee-ver",
	"KEYSTONE": "KEE-stone", "GIRDER": "GUR-der", "RIVET": "RIV-it", "ALLOY": "AL-oy",
	"ARCH": "ARCH", "FULCRUM": "FULL-krum", "TORQUE": "TORK",
	"HABEAS CORPUS": "HAY-bee-us KOR-pus", "SUBPOENA": "suh-PEE-nuh",
	"KERNING": "KUR-ning", "LIGATURE": "LIG-uh-cher", "PLATEN": "PLAT-en",
	"TYMPAN": "TIM-pan", "FRISKET": "FRISK-it", "QUOIN": "KOYN", "CHASE": "CHAYSS",
	"COMPOSITOR": "kum-POZ-ih-ter", "MATRIX": "MAY-triks", "GUTENBERG": "GOO-ten-burg",
	"FIAT": "FEE-at", "WAFT": "WAHFT", "FLAW": "FLAW", "OBSIDIAN": "ob-SID-ee-un",
}

static func index_of(id: String) -> int:
	for i in LIST.size():
		if LIST[i].id == id:
			return i
	return 0

static func meaning(term: String) -> String:
	return GLOSSARY.get(term, "")

static func say(term: String) -> String:
	return SAY.get(term, "")

## "CRESCENDO  |  gradually getting louder  -  kreh-SHEN-doh" (or just the term if unknown).
static func rosetta(term: String) -> String:
	var m := meaning(term)
	if m == "":
		return term
	var text := "%s  |  %s" % [term, m]
	if say(term) != "" and say(term).to_upper() != term: # "TRUSS - TRUSS" adds nothing.
		text += "  -  " + say(term)
	return text
