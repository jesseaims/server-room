class_name LineChart
extends Control
## Grafico dell'ultimo minuto con campioni reali. Il periodo senza dati resta vuoto.

var samples: Array = []
var capacity := 60
var ui_scale := 1.0
var color := UiTheme.ACTIVE


func _draw() -> void:
	var s := ui_scale
	var r := Rect2(Vector2.ZERO, size)
	var pad := 2.0 * s
	var inner := r.grow(-pad)
	for i in 4:
		var y := inner.position.y + inner.size.y * float(i) / 3.0
		draw_line(Vector2(inner.position.x, y), Vector2(inner.end.x, y), UiTheme.RULE, maxf(1.0, s))
	var font := UiTheme.font(400, true)
	var fs := int(14 * s)
	if samples.size() < 2:
		draw_string(font, inner.position + Vector2(0, inner.size.y * 0.5), Loc.t("chart.no_data"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT_2)
		return
	var lo := INF
	var hi := -INF
	for v in samples:
		lo = minf(lo, float(v))
		hi = maxf(hi, float(v))
	if hi - lo < 1.0:
		hi = lo + 1.0
	var pts := PackedVector2Array()
	var n := samples.size()
	# I campioni occupano solo la parte destra: lo spazio a sinistra è il periodo senza dati.
	for i in n:
		var slot := capacity - n + i
		var x := inner.position.x + inner.size.x * float(slot) / float(capacity - 1)
		var y := inner.end.y - inner.size.y * (float(samples[i]) - lo) / (hi - lo)
		pts.append(Vector2(x, y))
	var poly := pts.duplicate()
	poly.append(Vector2(pts[pts.size() - 1].x, inner.end.y))
	poly.append(Vector2(pts[0].x, inner.end.y))
	draw_colored_polygon(poly, Color(color, 0.1))
	draw_polyline(pts, color, maxf(1.5, 2.0 * s), true)
	draw_string(font, inner.position + Vector2(0, fs), Loc.cr(hi, 0), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT_2)
	draw_string(font, Vector2(inner.position.x, inner.end.y - 2.0 * s), Loc.cr(lo, 0), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT_2)
