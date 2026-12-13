class_name UiTheme
extends RefCounted
## Tema "Piccolo ISP": crema, lilla, avvisi rosa. Spaziature multiple di 4.
## Tutti i testi hanno almeno 4,5:1 di contrasto sul foglio su cui compaiono.

const PAPER := Color("#FFFCF6")
const INK := Color("#322255")
const TEXT := INK
const TEXT_2 := Color("#67577D")
const ACCENT := Color("#633DC1")
const ACTIVE := ACCENT
const DISPLAY := preload("res://ui/fonts/NationalPark-Bold.ttf")
const WARN := Color("#8A4B00")
const FAULT := Color("#A3123A")
const MUTED := Color("#67577D")
const RULE := Color(0.11, 0.169, 0.431, 0.2)
const TAB := Color("#DDD1F5")
const WASH := Color("#F0EAFA")
const PINK := Color("#F9D5DC")
const WINE := Color("#641225")
const WINE_2 := Color("#7D3043")

const REGULAR := preload("res://ui/fonts/Outfit-Regular.ttf")
const BOLD := preload("res://ui/fonts/Outfit-Bold.ttf")
const HAND := preload("res://ui/fonts/NothingYouCouldDo-Regular.ttf")

static var _fonts: Dictionary = {}


static func font(weight: int = 400, tabular: bool = false) -> Font:
	var key := "%s_%s" % [weight >= 600, tabular]
	if _fonts.has(key):
		return _fonts[key]
	var fv := FontVariation.new()
	fv.base_font = BOLD if weight >= 600 else REGULAR
	if tabular:
		var ts := TextServerManager.get_primary_interface()
		fv.opentype_features = {ts.name_to_tag("tnum"): 1, ts.name_to_tag("lnum"): 1}
	_fonts[key] = fv
	return fv


## Foglio di carta: angoli arrotondati e ombra morbida.
static func paper(s: float, color: Color = PAPER, margin: float = 24.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(round(19.0 * s)))
	sb.border_color = INK
	sb.set_border_width_all(maxi(1, int(round(2 * s))))
	sb.set_content_margin_all(round(margin * s))
	sb.shadow_color = Color(0.0, 0.01, 0.05, 0.34)
	sb.shadow_size = int(round(16.0 * s))
	sb.shadow_offset = Vector2(0, round(8.0 * s))
	return sb


static func button_box(s: float, bg: Color, border: Color = Color.TRANSPARENT, width: float = 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(int(round(width * s)) if width > 0.0 else 0)
	sb.set_corner_radius_all(int(round(15.0 * s)))
	sb.content_margin_left = round(16.0 * s)
	sb.content_margin_right = round(16.0 * s)
	sb.content_margin_top = round(8.0 * s)
	sb.content_margin_bottom = round(8.0 * s)
	return sb


static func tab_box(s: float, bg: Color) -> StyleBoxFlat:
	var sb := button_box(s, bg)
	sb.set_corner_radius_all(int(round(24 * s)))
	return sb


static func _underline(s: float, bg: Color, line: Color, width: float) -> StyleBoxFlat:
	var sb := button_box(s, bg)
	sb.set_corner_radius_all(0)
	sb.border_color = line
	sb.border_width_bottom = int(maxf(1.0, round(width * s)))
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	return sb


static func _svg(s: float, body: String, dim: int = 24) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>%s</svg>" % [dim, dim, body], s)
	return ImageTexture.create_from_image(img)


static func _button(t: Theme, name: String, boxes: Array, colors: Array, weight: int = 400) -> void:
	var states := ["normal", "hover", "pressed", "disabled"]
	for i in 4:
		t.set_stylebox(states[i], name, boxes[i])
	t.set_stylebox("hover_pressed", name, boxes[2])
	t.set_color("font_color", name, colors[0])
	t.set_color("font_focus_color", name, colors[0])
	t.set_color("font_hover_color", name, colors[1])
	t.set_color("font_pressed_color", name, colors[2])
	t.set_color("font_hover_pressed_color", name, colors[2])
	t.set_color("font_disabled_color", name, colors[3])
	t.set_font("font", name, font(weight))


static func build(s: float) -> Theme:
	var t := Theme.new()
	var none := Color.TRANSPARENT
	t.default_font = font(400)
	t.default_font_size = int(round(16.0 * s))
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", paper(s))
	t.set_stylebox("panel", "Panel", paper(s))
	var focus := button_box(s, none, Color("#8650E5"), 3.0)
	focus.set_expand_margin_all(round(2.0 * s))
	focus.draw_center = false
	t.set_stylebox("focus", "Button", focus)
	var off := Color("#67577D")
	_button(t, "Button", [
		button_box(s, none, INK, 1.5), button_box(s, WASH, INK, 1.5),
		button_box(s, TAB, INK, 1.5), button_box(s, none, RULE, 1.5)], [INK, INK, INK, off])
	t.set_constant("h_separation", "Button", int(round(8 * s)))
	for v: String in ["PrimaryButton", "DangerButton", "FlatButton", "SegmentButton", "WineButton", "TabButton", "SignButton", "TickButton"]:
		t.set_type_variation(v, "Button")
	_button(t, "PrimaryButton", [button_box(s, ACCENT), button_box(s, Color("#502DA5")), button_box(s, Color("#402481")), button_box(s, Color("#E2E5EF"))],
		[PAPER, PAPER, PAPER, off], 700)
	_button(t, "DangerButton", [button_box(s, none, FAULT, 1.5), button_box(s, Color(FAULT, 0.08), FAULT, 1.5), button_box(s, Color(FAULT, 0.16), FAULT, 1.5), button_box(s, none, RULE, 1.5)],
		[FAULT, FAULT, FAULT, off])
	_button(t, "FlatButton", [button_box(s, none), button_box(s, WASH), button_box(s, TAB), button_box(s, none)], [INK, INK, INK, off])
	_button(t, "SegmentButton", [button_box(s, WASH), button_box(s, TAB), button_box(s, ACCENT), button_box(s, Color("#F1F3F9"))], [INK, INK, PAPER, off], 700)
	# Avvisi rosa
	_button(t, "WineButton", [button_box(s, WINE), button_box(s, Color("#832038")), button_box(s, Color("#480A18")), button_box(s, WINE_2)], [PAPER, PAPER, PAPER, PAPER], 700)
	t.set_type_variation("WineOutline", "Button")
	_button(t, "WineOutline", [button_box(s, none, WINE, 1.5), button_box(s, Color(WINE, 0.08), WINE, 1.5), button_box(s, Color(WINE, 0.16), WINE, 1.5), button_box(s, none, Color(WINE, 0.3), 1.5)], [WINE, WINE, WINE, WINE_2])
	_button(t, "TickButton", [_underline(s, none, Color(WINE, 0.25), 1.0), _underline(s, Color(1, 1, 1, 0.35), Color(WINE, 0.25), 1.0), _underline(s, Color(1, 1, 1, 0.6), WINE, 1.0), _underline(s, none, Color(WINE, 0.25), 1.0)], [WINE, WINE, WINE, WINE_2])
	# Linguette e riga della firma
	_button(t, "TabButton", [tab_box(s, TAB), tab_box(s, Color("#ECE7FB")), tab_box(s, ACCENT), tab_box(s, TAB)], [INK, INK, PAPER, INK], 700)
	var sign_boxes := []
	for c: Color in [none, WASH, TAB, none]:
		var sb := _underline(s, c, INK, 2.0)
		sb.content_margin_top = round(34.0 * s)
		sign_boxes.append(sb)
	_button(t, "SignButton", sign_boxes, [INK, INK, INK, INK], 700)
	# Campo di testo: una riga da compilare
	t.set_stylebox("normal", "LineEdit", _underline(s, none, TEXT_2, 1.0))
	t.set_stylebox("focus", "LineEdit", _underline(s, WASH, INK, 2.0))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("selection_color", "LineEdit", TAB)
	t.set_color("font_selected_color", "LineEdit", INK)
	t.set_font("font", "LineEdit", font(700))
	t.set_font_size("font_size", "LineEdit", int(round(26.0 * s)))
	# Caselle da spuntare
	var box := "<rect x='2' y='2' width='20' height='20' fill='%s' stroke='#322255' stroke-width='2'/>"
	var tick := "<path d='M6.5 12.5l4 4 7-9' fill='none' stroke='#FFFCF6' stroke-width='2.5'/>"
	t.set_icon("unchecked", "CheckButton", _svg(s, box % "none"))
	t.set_icon("checked", "CheckButton", _svg(s, (box % "#322255") + tick))
	t.set_stylebox("focus", "CheckButton", focus)
	for st: String in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		var cb := button_box(s, WASH if st.begins_with("hover") else none)
		cb.content_margin_left = 0
		cb.content_margin_right = 0
		t.set_stylebox(st, "CheckButton", cb)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "CheckButton", TEXT)
	# Cursore
	var track := StyleBoxFlat.new()
	track.bg_color = RULE
	track.content_margin_top = round(2 * s)
	track.content_margin_bottom = round(2 * s)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = INK
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_stylebox("focus", "HSlider", focus)
	var knob := _svg(s, "<circle cx='10' cy='10' r='9' fill='#322255'/>", 20)
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob)
	t.set_icon("grabber_disabled", "HSlider", knob)
	# Scorrimento
	var sb_empty := StyleBoxFlat.new()
	sb_empty.bg_color = Color("#ECE7FB")
	sb_empty.set_corner_radius_all(int(round(3 * s)))
	sb_empty.content_margin_left = round(3 * s)
	sb_empty.content_margin_right = round(3 * s)
	t.set_stylebox("scroll", "VScrollBar", sb_empty)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("#907BB8")
	grab.set_corner_radius_all(int(round(3 * s)))
	grab.content_margin_left = round(3 * s)
	grab.content_margin_right = round(3 * s)
	for st: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(st, "VScrollBar", grab)
	# Separatori
	var sep := StyleBoxLine.new()
	sep.color = RULE
	sep.thickness = maxi(1, int(round(s)))
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", int(round(12 * s)))
	t.set_constant("separation", "VBoxContainer", int(round(8 * s)))
	t.set_constant("separation", "HBoxContainer", int(round(8 * s)))
	# Suggerimenti al passaggio (mai unica fonte di informazioni essenziali)
	t.set_stylebox("panel", "TooltipPanel", paper(s, PAPER, 10.0))
	t.set_color("font_color", "TooltipLabel", TEXT)
	return t
