class_name SignLine
extends Button
## Riga della firma. "ink" (0-1) scopre la firma a mano da sinistra a destra.

var ink := 0.0:
	set(v):
		ink = v
		_place()
var _clip: Control
var _hand: Label
var _s := 1.0


func setup(s: float, label: String, signature: String, signed: bool) -> SignLine:
	_s = s
	theme_type_variation = "SignButton"
	text = label
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_size_override("font_size", int(roundf(17.0 * s)))
	custom_minimum_size.y = roundf(68.0 * s)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_hand = Label.new()
	_hand.text = signature
	_hand.add_theme_font_override("font", UiTheme.HAND)
	_hand.add_theme_font_size_override("font_size", int(roundf(30.0 * s)))
	_hand.add_theme_color_override("font_color", UiTheme.INK)
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_hand)
	if not signed:
		_hand.add_theme_color_override("font_color", UiTheme.PAPER)
		_clip.position.x = 0
	if signed:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
	resized.connect(_place)
	ink = 1.0 if signed else 0.0
	return self


func _place() -> void:
	if _clip == null:
		return
	var left := roundf(82.0 * _s)
	if theme_type_variation == "PrimaryButton":
		left = maxf(0, (size.x - _hand.get_minimum_size().x) / 2)
		add_theme_color_override("font_color", Color(UiTheme.PAPER, 0 if ink > 0 else 1))
		for key in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
			add_theme_color_override(key, Color(UiTheme.PAPER, 0 if ink > 0 else 1))
	var full := maxf(0.0, size.x - left)
	# Con il testo grande la firma si rimpicciolisce invece di essere tagliata.
	var fit := minf(1.0, full / maxf(_hand.get_minimum_size().x + 8.0 * _s, 1.0))
	_hand.scale = Vector2(fit, fit)
	_clip.position = Vector2(left, roundf(6.0 * _s))
	_clip.size = Vector2(minf(full, _hand.get_minimum_size().x + 8.0 * _s) * ink, size.y - roundf(8.0 * _s))
	_hand.position = Vector2(roundf(2.0 * _s), maxf(0.0, (_clip.size.y - _hand.get_minimum_size().y * fit) * 0.5))
