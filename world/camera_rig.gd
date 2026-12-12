class_name CameraRig
extends Node3D
## Camera ortografica a tre quarti (35° di elevazione, 45° di azimut). Zoom graduale,
## trascinamento, Centra stanza e ricomposizione quando un pannello occupa parte dello schermo.

const ELEVATION := 35.0
const AZIMUTH := 45.0
const HOME := Vector3(0.0, 0.95, -0.1)
const ZOOM_MIN := 2.4
const ZOOM_MAX := 7.5
const ZOOM_HOME := 5.9
## Larghezza della stanza in unità mondo, vista dalla camera.
const ROOM_WIDTH := 6.15
const PAN_LIMIT := 2.6

## Inquadratura di partenza: cambia con la sede, vedi frame_site.
var home := HOME
var zoom_home := ZOOM_HOME
var room_width := ROOM_WIDTH
var pan_limit := PAN_LIMIT
var camera: Camera3D
var target := HOME
var zoom := ZOOM_HOME
## Pixel a destra occupati da un pannello (la vista si ricompone nello spazio rimasto).
var occluded_right := 0.0
var occluded_bottom := 0.0
var reduced_motion := false
var _cur_target := HOME
var _cur_zoom := ZOOM_HOME
var _cur_offset := Vector2.ZERO
var _cur_fit := 1.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom
	camera.near = 0.1
	camera.far = 80.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(camera)
	_apply()


func _dir() -> Vector3:
	var el := deg_to_rad(ELEVATION)
	var az := deg_to_rad(AZIMUTH)
	return Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))


func _px_to_world() -> float:
	var vh := float(get_viewport().get_visible_rect().size.y)
	return _cur_zoom * _cur_fit / maxf(vh, 1.0)


func _apply() -> void:
	var basis_cam := Basis.looking_at(-_dir(), Vector3.UP)
	var right := basis_cam.x
	var up := basis_cam.y
	var k := _px_to_world()
	var shift := right * (_cur_offset.x * k) - up * (_cur_offset.y * k)
	var focus := _cur_target + shift
	camera.global_transform = Transform3D(basis_cam, focus + _dir() * 30.0)
	camera.size = _cur_zoom * _cur_fit


## Con un foglio aperto la vista si allarga quanto basta perché la stanza resti intera.
func _fit() -> float:
	var vs := get_viewport().get_visible_rect().size
	var free_w := maxf(vs.x - occluded_right, 1.0)
	return maxf(1.0, room_width * vs.y / free_w / zoom_home)


func _process(delta: float) -> void:
	var desired_offset := Vector2(occluded_right * 0.5, occluded_bottom * 0.5)
	if reduced_motion:
		_cur_target = target
		_cur_zoom = zoom
		_cur_offset = desired_offset
		_cur_fit = _fit()
	else:
		var t := clampf(delta * 9.0, 0.0, 1.0)
		_cur_target = _cur_target.lerp(target, t)
		_cur_zoom = lerpf(_cur_zoom, zoom, t)
		_cur_offset = _cur_offset.lerp(desired_offset, t)
		_cur_fit = lerpf(_cur_fit, _fit(), t)
	_apply()


func zoom_by(factor: float) -> void:
	zoom = clampf(zoom * factor, ZOOM_MIN, ZOOM_MAX * zoom_home / ZOOM_HOME)


func pan_pixels(delta_px: Vector2) -> void:
	var basis_cam := Basis.looking_at(-_dir(), Vector3.UP)
	var k := _px_to_world()
	target += (-basis_cam.x * delta_px.x + basis_cam.y * delta_px.y) * k
	_clamp_target()


func _clamp_target() -> void:
	var flat := Vector2(target.x - home.x, target.z - home.z)
	if flat.length() > pan_limit:
		flat = flat.normalized() * pan_limit
	target = Vector3(home.x + flat.x, clampf(target.y, -0.5, 2.0), home.z + flat.y)


func center_room() -> void:
	target = home
	zoom = zoom_home


func focus_on(world_pos: Vector3) -> void:
	# Da lontano la stanza resta intera e l'inquadratura si sposta appena; da vicino centra l'oggetto.
	var at := Vector3(world_pos.x, clampf(world_pos.y, 0.2, 1.4), world_pos.z)
	target = home.lerp(at, clampf(inverse_lerp(zoom_home, zoom_home - 1.4, zoom), 0.0, 1.0))
	_clamp_target()


func zoom_is_far() -> bool:
	return _cur_zoom > 4.6


## Adatta inquadratura, zoom e limiti alla stanza mostrata.
func frame_site(at: Vector3, zoom_at: float, width: float, pan: float) -> void:
	home = at
	zoom_home = zoom_at
	room_width = width
	pan_limit = pan
	center_room()
	_cur_target = target
	_cur_zoom = zoom
