class_name ContractTimeline
extends Control
## Scadenze su una riga del tempo: da adesso a destra, con controlli giornalieri e picchi.

## Ogni riga: {name, note, end, checks: Array, peaks: Array di {start, duration}, renew, warn}; tempi in secondi da adesso.
var rows: Array = []
var horizon := 1200.0
## Inizi di giorno visibili: [{at, label}].
var days: Array = []
var ui_scale := 1.0

const HEAD := 28.0
const ROW := 72.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func set_data(new_rows: Array, new_days: Array, span: float) -> void:
	rows = new_rows
	days = new_days
	horizon = maxf(span, 1.0)
	custom_minimum_size.y = roundf((HEAD + ROW * float(rows.size())) * ui_scale)
	queue_redraw()


func _x(t: float) -> float:
	return clampf(t / horizon, 0.0, 1.0) * size.x


func _draw() -> void:
	var s := ui_scale
	var font := UiTheme.font(400, true)
	var bold := UiTheme.font(700, true)
	var fs := int(roundf(15.0 * s))
	var thin := maxf(1.0, roundf(s))
	draw_string(font, Vector2(0, 15.0 * s), Loc.t("time.now"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT_2)
	var free_x := font.get_string_size(Loc.t("time.now"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0 * s
	for d: Dictionary in days:
		var x := _x(float(d["at"]))
		var w := font.get_string_size(str(d["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := minf(x, size.x - w)
		if at >= free_x:
			draw_string(font, Vector2(at, 15.0 * s), str(d["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT_2)
			free_x = at + w + 12.0 * s
	for i in rows.size():
		var r: Dictionary = rows[i]
		var top := (HEAD + ROW * float(i)) * s
		var note := str(r["note"])
		var nw := bold.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(bold, Vector2(0, top + 24.0 * s), str(r["name"]), HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, size.x - nw - 12.0 * s), int(roundf(16.0 * s)), UiTheme.TEXT)
		draw_string(bold, Vector2(size.x - nw, top + 24.0 * s), note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.WARN if bool(r["warn"]) else UiTheme.TEXT)
		var bar := Rect2(0, top + 36.0 * s, size.x, 16.0 * s)
		draw_rect(bar, Color("#EEF1F9"))
		var end := _x(float(r["end"]))
		draw_rect(Rect2(0, bar.position.y, end, bar.size.y), UiTheme.TAB)
		if bool(r["renew"]) and end < size.x:
			_hatch(Rect2(end, bar.position.y, size.x - end, bar.size.y), UiTheme.TAB, 9.0 * s)
		for d: Dictionary in days:
			var dx := _x(float(d["at"]))
			draw_line(Vector2(dx, bar.position.y - 4.0 * s), Vector2(dx, bar.end.y + 4.0 * s), UiTheme.RULE, thin)
		for p: Dictionary in r["peaks"]:
			var x0 := _x(float(p["start"]))
			var x1 := _x(float(p["start"]) + float(p["duration"]))
			if x1 > x0:
				draw_rect(Rect2(x0, bar.position.y, x1 - x0, bar.size.y), UiTheme.PINK)
				_hatch(Rect2(x0, bar.position.y, x1 - x0, bar.size.y), UiTheme.WINE, 6.0 * s)
		for c: float in r["checks"]:
			if c <= horizon:
				var cx := minf(_x(c), size.x - thin)
				draw_line(Vector2(cx, bar.position.y - 4.0 * s), Vector2(cx, bar.end.y + 4.0 * s), UiTheme.INK, 2.0 * thin)


func _hatch(rect: Rect2, color: Color, step: float) -> void:
	var h := rect.size.y
	var x := rect.position.x - h
	while x < rect.end.x:
		var a := Vector2(x, rect.end.y)
		var b := Vector2(x + h, rect.position.y)
		if a.x < rect.position.x:
			a = Vector2(rect.position.x, rect.end.y - (rect.position.x - x))
		if b.x > rect.end.x:
			b = Vector2(rect.end.x, rect.end.y - (rect.end.x - x))
		if b.x > a.x:
			draw_line(a, b, color, maxf(1.0, 1.5 * ui_scale), true)
		x += step
