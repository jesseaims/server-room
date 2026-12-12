class_name VIcon
extends Control
## Icone vettoriali disegnate a tratto, coerenti tra loro (griglia 24×24).

var icon := "dot"
var color := Color.WHITE
var stroke := 2.0


static func make(name: String, c: Color, px: float) -> VIcon:
	var v := VIcon.new()
	v.icon = name
	v.color = c
	v.custom_minimum_size = Vector2(px, px)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.stroke = maxf(1.5, px / 11.0)
	return v


func set_icon(name: String, c: Color) -> void:
	if icon == name and color == c:
		return
	icon = name
	color = c
	queue_redraw()


func _p(x: float, y: float) -> Vector2:
	var k := minf(size.x, size.y) / 24.0
	var off := (size - Vector2(24, 24) * k) * 0.5
	return off + Vector2(x, y) * k


func _line(pts: Array) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(_p(p[0], p[1]))
	draw_polyline(arr, color, stroke, true)


func _circle(cx: float, cy: float, r: float, filled: bool = false) -> void:
	var k := minf(size.x, size.y) / 24.0
	if filled:
		draw_circle(_p(cx, cy), r * k, color)
	else:
		draw_arc(_p(cx, cy), r * k, 0, TAU, 32, color, stroke, true)


func _rect(x: float, y: float, w: float, h: float) -> void:
	_line([[x, y], [x + w, y], [x + w, y + h], [x, y + h], [x, y]])


func _draw() -> void:
	match icon:
		"coin":
			_circle(12, 12, 8.5)
			_line([[12, 7], [12, 17]])
			_line([[15, 9.5], [10.5, 9.5], [9.5, 11], [10.5, 12], [13.5, 12], [14.5, 13], [13.5, 14.5], [9, 14.5]])
		"trend":
			_line([[3, 17], [9, 11], [13, 14], [21, 6]])
			_line([[16, 6], [21, 6], [21, 11]])
		"bolt":
			_line([[13, 2.5], [5, 13.5], [11.5, 13.5], [10.5, 21.5], [19, 10], [12.5, 10], [13, 2.5]])
		"net":
			_circle(12, 18, 1.6, true)
			draw_arc(_p(12, 18), 6 * size.x / 24.0, -PI * 0.78, -PI * 0.22, 16, color, stroke, true)
			draw_arc(_p(12, 18), 11 * size.x / 24.0, -PI * 0.75, -PI * 0.25, 20, color, stroke, true)
		"clock":
			_circle(12, 12, 8.5)
			_line([[12, 7], [12, 12], [15.5, 14]])
		"pause":
			_line([[9, 6], [9, 18]])
			_line([[15, 6], [15, 18]])
		"play":
			_line([[8, 5.5], [18, 12], [8, 18.5], [8, 5.5]])
		"bell":
			_line([[6, 16], [6, 11], [8, 7], [12, 5.5], [16, 7], [18, 11], [18, 16], [19.5, 17.5], [4.5, 17.5], [6, 16]])
			_line([[10, 20], [14, 20]])
		"menu":
			_line([[5, 7], [19, 7]])
			_line([[5, 12], [19, 12]])
			_line([[5, 17], [19, 17]])
		"close":
			_line([[6, 6], [18, 18]])
			_line([[18, 6], [6, 18]])
		"room":
			_line([[3, 11], [12, 4], [21, 11]])
			_line([[5.5, 9.5], [5.5, 20], [18.5, 20], [18.5, 9.5]])
			_rect(10, 14, 4, 6)
		"clients":
			_circle(9, 8.5, 3.2)
			_line([[3.5, 19], [4.5, 15.5], [9, 13.5], [13.5, 15.5], [14.5, 19]])
			_circle(16.5, 9.5, 2.6)
			_line([[16, 13.5], [19, 14.5], [20.5, 18]])
		"cart":
			_line([[3, 5], [6, 5], [8, 15], [18, 15], [20, 8], [7, 8]])
			_circle(9, 19, 1.4, true)
			_circle(17, 19, 1.4, true)
		"chart":
			_line([[4, 4], [4, 20], [20, 20]])
			_line([[7, 15], [11, 10], [14, 13], [19, 7]])
		"tower":
			_rect(7, 3, 10, 18)
			_line([[9.5, 7], [14.5, 7]])
			_line([[9.5, 10], [14.5, 10]])
			_circle(12, 15.5, 2.5)
		"modem":
			_rect(4, 11, 16, 7)
			_line([[7, 11], [5.5, 4]])
			_line([[17, 11], [18.5, 4]])
			_circle(8, 14.5, 0.9, true)
			_circle(11, 14.5, 0.9, true)
		"plug":
			_line([[9, 3], [9, 8]])
			_line([[15, 3], [15, 8]])
			_line([[6, 8], [18, 8], [18, 12], [15, 16], [9, 16], [6, 12], [6, 8]])
			_line([[12, 16], [12, 21]])
		"warn":
			_line([[12, 3.5], [21.5, 20], [2.5, 20], [12, 3.5]])
			_line([[12, 9.5], [12, 14]])
			_circle(12, 17, 0.9, true)
		"fault":
			_circle(12, 12, 9)
			_line([[8.5, 8.5], [15.5, 15.5]])
			_line([[15.5, 8.5], [8.5, 15.5]])
		"ok":
			_circle(12, 12, 9)
			_line([[7.5, 12.5], [10.5, 15.5], [16.5, 9]])
		"info":
			_circle(12, 12, 9)
			_line([[12, 11], [12, 16.5]])
			_circle(12, 7.8, 0.9, true)
		"leaf":
			_line([[5, 19], [8, 11], [14, 6], [20, 4], [19, 11], [14, 16], [5, 19]])
			_line([[5, 19], [14, 10]])
		"target":
			_circle(12, 12, 8.5)
			_circle(12, 12, 4)
			_circle(12, 12, 1.2, true)
		"cpu":
			_rect(6, 6, 12, 12)
			_rect(9.5, 9.5, 5, 5)
			for x: float in [9.0, 12.0, 15.0]:
				_line([[x, 3], [x, 6]])
				_line([[x, 18], [x, 21]])
		"ram":
			_rect(3, 8, 18, 8)
			for x: float in [6.0, 10.0, 14.0, 18.0]:
				_line([[x, 16], [x, 19]])
		"disk":
			_rect(4, 6, 16, 12)
			_circle(16, 14.5, 1, true)
			_line([[7, 14.5], [12, 14.5]])
		"center":
			_line([[4, 9], [4, 4], [9, 4]])
			_line([[15, 4], [20, 4], [20, 9]])
			_line([[20, 15], [20, 20], [15, 20]])
			_line([[9, 20], [4, 20], [4, 15]])
			_circle(12, 12, 2.2, true)
		"tick_off":
			_rect(2, 2, 20, 20)
		"tick_on":
			_rect(2, 2, 20, 20)
			_line([[6.5, 12.5], [10.5, 16.5], [17.5, 7.5]])
		"sign":
			_rect(3, 7, 18, 10)
			_line([[7, 12], [17, 12]])
		_:
			_circle(12, 12, 3, true)
