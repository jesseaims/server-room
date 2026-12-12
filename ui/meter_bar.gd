class_name MeterBar
extends Control
## Barra di misura con limite, valore reale e proiezione tratteggiata (es. 200/260 W -> 280/260 W).
## Il colore non è mai l'unica informazione: testo e tacca del limite accompagnano la barra.

var value := 0.0
var limit := 1.0
var projected := -1.0
var fill_color := UiTheme.INK
var over_color := UiTheme.FAULT
var track_color := Color("#DDE2F0")
var tick_color := UiTheme.INK
var ui_scale := 1.0


func setup(s: float, h: float = 8.0) -> MeterBar:
	ui_scale = s
	custom_minimum_size = Vector2(0, round(h * s))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func set_values(v: float, lim: float, proj: float = -1.0) -> void:
	value = v
	limit = maxf(lim, 0.0001)
	projected = proj
	queue_redraw()


func _draw() -> void:
	var s := ui_scale
	var r := Rect2(Vector2.ZERO, size)
	# La scala mostra almeno il limite; se la proiezione lo supera, la barra si estende.
	var full := maxf(limit, maxf(value, projected))
	var k := r.size.x / full
	var rad := minf(r.size.y * 0.5, 1.0 * s)
	_draw_round(Rect2(0, 0, limit * k, r.size.y), track_color, rad)
	var over := value > limit + 0.0001
	var fc := over_color if over else fill_color
	if value > 0.0:
		_draw_round(Rect2(0, 0, minf(value, full) * k, r.size.y), fc, rad)
	if projected >= 0.0 and absf(projected - value) > 0.0001:
		var x0 := minf(value, projected) * k
		var x1 := projected * k
		var pc := over_color if projected > limit + 0.0001 else fill_color
		if projected > value:
			_dashed_rect(Rect2(x0, 0, x1 - x0, r.size.y), pc)
		else:
			_dashed_rect(Rect2(x1, 0, value * k - x1, r.size.y), UiTheme.TEXT_2)
	# Tacca del limite
	var lx := limit * k
	draw_line(Vector2(lx, -3.0 * s), Vector2(lx, r.size.y + 3.0 * s), tick_color, maxf(1.0, 2.0 * s))


func _draw_round(rect: Rect2, c: Color, rad: float) -> void:
	if rect.size.x <= 0.0:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(minf(rad, rect.size.x * 0.5)))
	draw_style_box(sb, rect)


## Proiezione: riquadro con tratteggio diagonale, come su un modulo stampato.
func _dashed_rect(rect: Rect2, c: Color) -> void:
	var w := maxf(1.0, 1.5 * ui_scale)
	var step := 7.0 * ui_scale
	if rect.size.y < 6.0 * ui_scale:
		draw_rect(rect, Color(c, 0.4))
		return
	var h := rect.size.y
	var x := rect.position.x - h + step
	while x < rect.end.x:
		var a := Vector2(x, rect.end.y)
		var b := Vector2(x + h, rect.position.y)
		if a.x < rect.position.x:
			a = Vector2(rect.position.x, rect.end.y - (rect.position.x - x))
		if b.x > rect.end.x:
			b = Vector2(rect.end.x, rect.end.y - (rect.end.x - x))
		draw_line(a, b, c, w, true)
		x += step
	draw_rect(rect.grow(-w * 0.5), c, false, w)
