class_name LedgerRow
extends HBoxContainer
## Riga di registro: voce a sinistra, valore a destra, filo sottile sotto.

var line := UiTheme.RULE
var line_width := 1.0


func _draw() -> void:
	var y := size.y - line_width * 0.5
	draw_line(Vector2(0, y), Vector2(size.x, y), line, line_width)
