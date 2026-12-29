class_name ControlOverlay
## The Blueprint's "Control Overlay": for the first few seconds of a match,
## big keycaps show each side exactly which inputs to use. No reading needed:
## the Egghead card is ivory and gold, the Meathead card red and loud, and the
## Meathead's "clumsy" delay is spelled out so it reads as a design choice.

const EGG_KEYS := [
	["W A S D", "waddle"],
	["TYPE", "stand on a station, type the word"],
	["ESC", "step off a station"],
	["MASH WASD", "wriggle free when grabbed"],
]
const MEAT_KEYS := [
	["ARROWS", "lumber about (inputs lag: you're clumsy)"],
	["ENTER", "charge"],
	["R-SHIFT", "grab, press again to YEET"],
	["R-CTRL", "spill grease"],
	["/", "belly-flop (red ring = reach)"],
]

static func build() -> Control:
	var root := HBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 40)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_card("EGGHEADS  (you)", EGG_KEYS, Look.PARCHMENT, Look.EGG_GOLD, Look.INK, Look.serif_bold(), Look.serif_bold()))
	root.add_child(_card("MEATHEAD  (AI - F2 to play)", MEAT_KEYS, Color(0.32, 0.05, 0.06, 0.95), Color(1, 0.75, 0.2), Color(1, 0.92, 0.8), Look.punch(), Look.punch()))
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.offset_top -= 24
	root.offset_bottom -= 24
	return root

static func _card(title: String, keys: Array, bg: Color, accent: Color, ink: Color, title_font: Font, key_font: Font) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", title_font)
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", accent.darkened(0.35) if bg.v > 0.6 else accent)
	v.add_child(t)
	for k in keys:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var cap := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.97, 0.96, 0.92) if bg.v > 0.6 else Color(0.12, 0.1, 0.12)
		csb.border_color = Color(0.3, 0.25, 0.2) if bg.v > 0.6 else accent
		csb.set_border_width_all(2)
		csb.border_width_bottom = 5 # A keycap, seen slightly from the front.
		csb.set_corner_radius_all(6)
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 2
		csb.content_margin_bottom = 2
		cap.add_theme_stylebox_override("panel", csb)
		cap.custom_minimum_size = Vector2(120, 0)
		var kl := Label.new()
		kl.text = k[0]
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kl.add_theme_font_override("font", key_font)
		kl.add_theme_font_size_override("font_size", 18 if key_font == Look.serif_bold() else 22)
		kl.add_theme_color_override("font_color", Look.INK if bg.v > 0.6 else Color(1, 0.92, 0.8))
		cap.add_child(kl)
		row.add_child(cap)
		var d := Label.new()
		d.text = k[1]
		d.add_theme_font_size_override("font_size", 17)
		d.add_theme_color_override("font_color", ink)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(d)
		v.add_child(row)
	return panel
