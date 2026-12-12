class_name MonitorScreen
extends Control
## Contenuto dello schermo del monitor (disegnato in un SubViewport).

var mode := "off"
var history: Array = []
var label := ""
var _boot_t := 0.0

const BOOT_LINES := [
	"SR-BIOS 1.04  memoria 8192 MB  OK",
	"Disco 100 GB ........ OK",
	"Rete 10 Mbps ........ collegata",
	"Avvio servizi .......",
	"Pronto. In attesa di un cliente.",
]


func _process(delta: float) -> void:
	if mode == "boot":
		_boot_t += delta
		queue_redraw()
	else:
		_boot_t = 0.0


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05))
	if mode == "off":
		return
	var mint := Color(0.38, 0.87, 0.75)
	var text_c := Color(0.85, 0.92, 0.98)
	if mode == "boot":
		var shown := int(_boot_t * 2.5)
		for i in mini(shown, BOOT_LINES.size()):
			draw_string(font, Vector2(14, 34 + i * 26), BOOT_LINES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, text_c)
		if int(_boot_t * 2.0) % 2 == 0:
			draw_rect(Rect2(14, 34 + mini(shown, BOOT_LINES.size()) * 26 - 12, 10, 14), mint)
		return
	# Grafico del carico
	draw_string(font, Vector2(14, 26), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, text_c)
	var r := Rect2(14, 40, size.x - 28, size.y - 60)
	draw_rect(r, Color(0.06, 0.09, 0.13))
	for i in 5:
		var y := r.position.y + r.size.y * float(i) / 4.0
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.15, 0.2, 0.27), 1.0)
	if history.size() >= 2:
		var pts := PackedVector2Array()
		var n := history.size()
		for i in n:
			var x := r.position.x + r.size.x * float(i) / float(maxi(n - 1, 1))
			var y := r.end.y - r.size.y * clampf(float(history[i]), 0.0, 1.0)
			pts.append(Vector2(x, y))
		var fill := pts.duplicate()
		fill.append(Vector2(r.end.x, r.end.y))
		fill.append(Vector2(r.position.x, r.end.y))
		draw_colored_polygon(fill, Color(mint, 0.18))
		draw_polyline(pts, mint, 3.0, true)
		var last := float(history[n - 1])
		draw_string(font, Vector2(r.end.x - 70, 26), "%d%%" % int(round(last * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, mint)
