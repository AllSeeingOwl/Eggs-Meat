extends CanvasLayer
## Title / level-select / how-to-play screen shown before the first round. The
## game is paused behind it. Up/Down picks the level (the how-to-play text
## follows it), the Meathead side picks its pre-match "Firewall" (Left/Right),
## then anyone starts with Enter, Space or gamepad A.

signal start_requested(level_id: String, firewall: String)

const FIREWALLS := [
	{"id": "NONE", "name": "OPEN BOOK", "desc": "No sabotage: Eggheads see every word in full."},
	{"id": "NO_VOWELS", "name": "NO VOWELS", "desc": "Eggheads see words with the vowels blanked out:  C_NT_L_V_R"},
]

const EGG_COLOR := Color(1.0, 0.82, 0.3)
const MEAT_COLOR := Color(1.0, 0.5, 0.5)
const DIM := Color(0.8, 0.82, 0.88)

var firewall_index: int = 0
var level_index: int = 0 ## Set by the game before _ready to highlight the current level. -1 = Training.
var _level_rows: Array = [] ## Per level: [marker, tier, name, subject] labels.
var _training_row: Array = [] ## The same, for the Training row above the levels.
var _egg_col: VBoxContainer
var _meat_col: VBoxContainer
var _knowledge: GridContainer
var _firewall_label: Label
var _firewall_desc: Label
var _start_label: Label
var _blink: float = 0.0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	# A first-time visitor lands on the Training row (the game boots into its level).
	if Levels.LIST[maxi(level_index, 0)].id == "music" and not Training.done_before():
		level_index = -1
	_build()
	_refresh()

func selected_firewall() -> String:
	return FIREWALLS[firewall_index].id

func selected_level() -> String:
	return "training" if level_index < 0 else Levels.LIST[level_index].id

func _unhandled_input(event: InputEvent) -> void:
	var action := Callable()
	if event.is_action_pressed("meathead_move_left") or event.is_action_pressed("ui_left"):
		action = cycle.bind(-1)
	elif event.is_action_pressed("meathead_move_right") or event.is_action_pressed("ui_right"):
		action = cycle.bind(1)
	elif event.is_action_pressed("meathead_move_up") or event.is_action_pressed("ui_up") \
			or event.is_action_pressed("egghead_move_up"):
		action = cycle_level.bind(-1)
	elif event.is_action_pressed("meathead_move_down") or event.is_action_pressed("ui_down") \
			or event.is_action_pressed("egghead_move_down"):
		action = cycle_level.bind(1)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("meathead_charge"):
		action = func(): start_requested.emit(selected_level(), selected_firewall())
	else:
		return
	# Mark it handled first: starting another level frees this screen.
	get_viewport().set_input_as_handled()
	action.call()

func cycle(step: int) -> void:
	firewall_index = posmod(firewall_index + step, FIREWALLS.size())
	SoundFX.play_sfx("key", -4.0, 0.0)
	_refresh()

func cycle_level(step: int) -> void:
	level_index = posmod(level_index + 1 + step, Levels.LIST.size() + 1) - 1 # -1 = Training.
	SoundFX.play_sfx("key", -4.0, 0.0)
	_refresh()

func _process(delta: float) -> void:
	_blink += delta
	_start_label.modulate.a = 0.55 + 0.45 * absf(sin(_blink * 2.5))

func _refresh() -> void:
	var f: Dictionary = FIREWALLS[firewall_index]
	_firewall_label.text = "<   %s   >" % f.name
	_firewall_desc.text = f.desc
	var training := level_index < 0
	var lvl: Dictionary = Levels.LIST[maxi(level_index, 0)] # Training happens in the first level.
	var trow := ["> " if training else "", "NEW?", "Training", "A guided 1-minute round"]
	for j in _training_row.size():
		_training_row[j].text = trow[j]
		_training_row[j].add_theme_color_override("font_color", Color(0.55, 1.0, 0.6) if training else Color(0.55, 0.57, 0.62))
	_start_label.text = "Press ENTER or SPACE to start training" if training else "Press ENTER or SPACE to start"
	for i in _level_rows.size():
		var l: Dictionary = Levels.LIST[i]
		var on := i == level_index
		var row: Array = _level_rows[i]
		row[0].text = ">" if on else ""
		row[1].text = l.tier
		row[2].text = l.name
		row[3].text = l.subject
		for lab in row:
			lab.add_theme_color_override("font_color", Color(1, 0.6, 0.25) if on else Color(0.55, 0.57, 0.62))
	_fill(_egg_col, "EGGHEADS  (you: the gold egg)", EGG_COLOR, lvl.egghead, Look.serif_bold(), 22)
	_fill(_meat_col, "MEATHEAD  (2nd player, or the AI)", MEAT_COLOR, lvl.meathead, Look.punch(), 28)
	for c in _knowledge.get_children():
		_knowledge.remove_child(c)
		c.queue_free()
	for t in lvl.knowledge + ["F2 Meathead AI  ·  F3 screen shake  ·  F4 mute"]:
		var l := _label(t, 16, DIM)
		l.custom_minimum_size = Vector2(540, 0)
		_knowledge.add_child(l)

# --- Layout ------------------------------------------------------------------

func _label(text: String, size: int, color: Color = Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

func _column() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(540, 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	return col

func _fill(col: VBoxContainer, title: String, color: Color, lines: Array, font: Font = null, size := 24) -> void:
	for c in col.get_children():
		col.remove_child(c)
		c.queue_free()
	var head := _label(title, size, color)
	if font:
		head.add_theme_font_override("font", font)
	col.add_child(head)
	for line in lines:
		col.add_child(_label(line, 16, DIM))

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.06, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.1, 0.94)
	style.border_color = Color(Look.EGG_GOLD, 0.6)
	style.set_border_width_all(2)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 16
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	# The two sides' type faces, side by side: classical serif vs wrestling poster.
	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation", 18)
	var egg := _label("EGGHEADS", 50, Look.EGG_GOLD)
	egg.add_theme_font_override("font", Look.serif_bold())
	var vs := _label("vs", 46, Color(0.9, 0.88, 0.85))
	vs.add_theme_font_override("font", Look.hand())
	var meat := _label("MEATHEADS", 62, Color(1, 0.32, 0.25))
	meat.add_theme_font_override("font", Look.punch())
	for l in [egg, vs, meat]:
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 10)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.add_child(l)
	v.add_child(title)
	v.add_child(_label("CHOOSE A LEVEL  (Up / Down)", 18, Color(0.6, 0.85, 1.0), HORIZONTAL_ALIGNMENT_CENTER))
	var levels_box := GridContainer.new()
	levels_box.columns = 4
	levels_box.add_theme_constant_override("h_separation", 22)
	levels_box.add_theme_constant_override("v_separation", 0)
	for i in Levels.LIST.size() + 1:
		var row := [_label("", 22, DIM), _label("", 18, DIM), _label("", 22, DIM), _label("", 18, DIM)]
		row[2].add_theme_font_override("font", Look.serif_bold())
		if i == 0:
			_training_row = row
		else:
			_level_rows.append(row)
		for lab in row:
			lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			levels_box.add_child(lab)
	var levels_center := CenterContainer.new()
	levels_center.add_child(levels_box)
	v.add_child(levels_center)
	v.add_child(HSeparator.new())

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	_egg_col = _column()
	_meat_col = _column()
	cols.add_child(_egg_col)
	cols.add_child(_meat_col)
	v.add_child(cols)

	var kip := _label("KNOWLEDGE IS POWER", 20, Color(0.6, 0.85, 1.0))
	kip.add_theme_font_override("font", Look.serif_bold())
	v.add_child(kip)
	_knowledge = GridContainer.new()
	_knowledge.columns = 2
	_knowledge.add_theme_constant_override("h_separation", 36)
	_knowledge.add_theme_constant_override("v_separation", 2)
	v.add_child(_knowledge)

	var sep := HSeparator.new()
	v.add_child(sep)
	var fw_row := HBoxContainer.new()
	fw_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fw_row.add_theme_constant_override("separation", 18)
	var fw := _label("MEATHEAD'S FIREWALL (Left / Right):", 28, MEAT_COLOR)
	fw.add_theme_font_override("font", Look.punch())
	fw_row.add_child(fw)
	_firewall_label = _label("", 30, Color.WHITE)
	_firewall_label.add_theme_font_override("font", Look.punch())
	fw_row.add_child(_firewall_label)
	v.add_child(fw_row)
	_firewall_desc = _label("", 18, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_firewall_desc)

	_start_label = _label("Press ENTER or SPACE to start", 26, Color(0.6, 1.0, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	_start_label.add_theme_font_override("font", Look.serif_bold())
	v.add_child(_start_label)

