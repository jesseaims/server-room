class_name RoomView3D
extends Node3D
## Diorama della sede attuale (camera, garage, sala server). Riceve snapshot e mostra lo stato; non modifica mai la simulazione.

const PICK_LAYER := 2
const SLOT_LAYER := 4
const ROOM_X := Vector2(-2.2, 2.2)
const ROOM_Z := Vector2(-1.8, 1.8)
const WALL_H := 2.5
const WALL_T := 0.12
const MODEM_POS := Vector3(1.12, 1.30, -1.78)
const OUTLET_POS := Vector3(1.12, 0.28, -1.795)
const STRIP_POS := Vector3(0.80, 0.0, -1.72)
## Disposizione per sede: caselle [posizione, rotazione], punti di raffreddamento per zona, inquadratura.
const LAYOUT := {
	"camera": {
		"cells": [[Vector3(-0.15, 0.0, -1.30), 0.0], [Vector3(0.48, 0.004, -1.30), 0.0]],
		"cool": [], "areas": [], "modem": MODEM_POS, "panel": Vector3(0.96, 0.0, -1.6), "sign": Vector3(1.72, 1.78, -1.78),
		"home": Vector3(0.0, 0.95, -0.1), "zoom": 5.9, "width": 6.15, "pan": 2.6,
	},
	"garage": {
		"cells": [
			[Vector3(-1.45, 0.0, -1.5), 0.0], [Vector3(-0.85, 0.0, -1.5), 0.0], [Vector3(-0.25, 0.0, -1.5), 0.0], [Vector3(0.35, 0.0, -1.5), 0.0],
			[Vector3(-2.2, 0.0, 0.1), 90.0], [Vector3(-2.2, 0.0, 0.7), 90.0],
		],
		"cool": [[[Vector3(-2.05, 0.0, -1.5), 25.0], [Vector3(0.92, 0.0, -1.5), -25.0]], [[Vector3(-2.2, 0.0, -0.5), 65.0], [Vector3(-2.2, 0.0, 1.3), 115.0]]],
		"areas": [[Vector3(-0.56, 0.0, -1.45), Vector2(3.5, 0.95)], [Vector3(-2.1, 0.0, 0.4), Vector2(0.85, 2.4)]],
		"modem": Vector3(1.22, 1.45, -1.98), "panel": Vector3(1.22, 0.0, -1.75), "sign": Vector3(-0.55, 1.85, -1.97),
		"home": Vector3(0.0, 0.8, -0.1), "zoom": 6.6, "width": 7.1, "pan": 3.0,
	},
	"dc": {
		"cells": [
			[Vector3(-3.525,0,-2),0.0],
			[Vector3(-2.775,0,-2),0.0],
			[Vector3(-2.025,0,-2),0.0],
			[Vector3(-1.275,0,-2),0.0],
			[Vector3(1.275,0,-2),0.0],
			[Vector3(2.025,0,-2),0.0],
			[Vector3(2.775,0,-2),0.0],
			[Vector3(3.525,0,-2),0.0],
			[Vector3(-3.525,0,0),0.0],
			[Vector3(-2.775,0,0),0.0],
			[Vector3(-2.025,0,0),0.0],
			[Vector3(-1.275,0,0),0.0],
			[Vector3(1.275,0,0),0.0],
			[Vector3(2.025,0,0),0.0],
			[Vector3(2.775,0,0),0.0],
			[Vector3(3.525,0,0),0.0],
			[Vector3(-3.525,0,2),0.0],
			[Vector3(-2.775,0,2),0.0],
			[Vector3(-2.025,0,2),0.0],
			[Vector3(-1.275,0,2),0.0],
			[Vector3(1.275,0,2),0.0],
			[Vector3(2.025,0,2),0.0],
			[Vector3(2.775,0,2),0.0],
			[Vector3(3.525,0,2),0.0]],
		"cool": [[[Vector3(-4.180,0,-2),0.0],[Vector3(-0.620,0,-2),0.0]], [[Vector3(0.620,0,-2),0.0],[Vector3(4.180,0,-2),0.0]], [[Vector3(-4.180,0,0),0.0],[Vector3(-0.620,0,0),0.0]], [[Vector3(0.620,0,0),0.0],[Vector3(4.180,0,0),0.0]], [[Vector3(-4.180,0,2),0.0],[Vector3(-0.620,0,2),0.0]], [[Vector3(0.620,0,2),0.0],[Vector3(4.180,0,2),0.0]]],
		"areas": [[Vector3(-2.4,0,-2),Vector2(4.2,1.25)], [Vector3(2.4,0,-2),Vector2(4.2,1.25)], [Vector3(-2.4,0,0),Vector2(4.2,1.25)], [Vector3(2.4,0,0),Vector2(4.2,1.25)], [Vector3(-2.4,0,2),Vector2(4.2,1.25)], [Vector3(2.4,0,2),Vector2(4.2,1.25)]],
		"modem": Vector3(0,1.2,-3.47), "panel": Vector3(0,0,-3.25), "sign": Vector3(-1,2,-3.47),
		"home": Vector3(0,0.6,0), "zoom": 11.6, "width": 13.1, "pan": 5.2,
	},
	"hall": {
		"cells": [
			[Vector3(-2.4, 0.0, -2.0), 0.0], [Vector3(-1.65, 0.0, -2.0), 0.0], [Vector3(-0.9, 0.0, -2.0), 0.0], [Vector3(-0.15, 0.0, -2.0), 0.0],
			[Vector3(-2.4, 0.0, 0.1), 0.0], [Vector3(-1.65, 0.0, 0.1), 0.0], [Vector3(-0.9, 0.0, 0.1), 0.0], [Vector3(-0.15, 0.0, 0.1), 0.0],
			[Vector3(1.9, 0.0, -2.0), 0.0], [Vector3(2.65, 0.0, -2.0), 0.0],
		],
		"cool": [
			[[Vector3(-3.0, 0.0, -2.0), 0.0], [Vector3(0.45, 0.0, -2.0), 0.0]],
			[[Vector3(-3.0, 0.0, 0.1), 0.0], [Vector3(0.45, 0.0, 0.1), 0.0]],
			[[Vector3(1.36, 0.0, -1.75), 0.0], [Vector3(3.2, 0.0, -2.0), 0.0]],
		],
		"areas": [[Vector3(-1.28, 0.0, -1.95), Vector2(3.95, 1.15)], [Vector3(-1.28, 0.0, 0.15), Vector2(3.95, 1.15)], [Vector3(2.28, 0.0, -1.95), Vector2(2.3, 1.15)]],
		"modem": Vector3(0.9, 1.2, -2.58), "panel": Vector3(0.9, 0.0, -2.35), "sign": Vector3(-0.2, 2.05, -2.57),
		"home": Vector3(0.0, 0.7, -0.2), "zoom": 7.9, "width": 9.0, "pan": 3.6,
	},
}

var rig: CameraRig
var lighting: LightingController
## Viste delle macchine per id (tower, mini PC e nodi).
var towers: Dictionary = {}
var racks: Dictionary = {}
var coolers: Dictionary = {}
var monitor: MonitorView
var reduced_motion := false

var _ring: MeshInstance3D
var _ring_t := 0.0
var _selected := ""
var _root: Node3D
var _site := ""
var _chair_at := Vector3.ZERO
var _ghosts: Node3D
var _spots: Array = []
var _annex := false
var _zone_mats: Array[StandardMaterial3D] = []
var _places: Dictionary = {}
var _build_mode := false
var _modem_leds: Array[StandardMaterial3D] = []
var _strip_led: StandardMaterial3D
var _outlet_marker: MeshInstance3D
var _sign_label: Label3D
var _sign_rim: StandardMaterial3D
var _sign_on := false
var _tripped := false
var _h2_cables: Node3D
var _net_activity := 0.0
var _led_timer := 0.0
var _far := false


func _ready() -> void:
	lighting = LightingController.new()
	add_child(lighting)
	rig = CameraRig.new()
	add_child(rig)
	_ring = MeshInstance3D.new()
	_ring.mesh = MeshFactory.torus(0.3, 0.008, 64, 6)
	_ring.material_override = Materials.get_mat("ring")
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	_ghosts = Node3D.new()
	add_child(_ghosts)
	_build_site("camera")


func _layout() -> Dictionary:
	return LAYOUT[_site]


## Torna a una stanza vuota: la prossima istantanea la ripopola senza animazioni.
func reset() -> void:
	for d: Dictionary in [towers, racks, coolers]:
		for id in d:
			(d[id] as Node3D).queue_free()
		d.clear()
	_places.clear()
	set_build_mode("", [])


func _build_site(site: String) -> void:
	reset()
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root)
	_site = site
	_modem_leds.clear()
	_zone_mats.clear()
	_h2_cables = null
	_sign_on = false
	var lamps: Array = []
	var tubes: StandardMaterial3D = null
	if site == "camera":
		_chair_at = Vector3(-1.05, 0, -0.72)
		_build_shell()
		_build_window()
		_build_desk()
		_build_chair()
		_build_bed()
		_build_shelf()
		_build_decor()
		_build_modem()
		_build_power()
		_build_cables()
		_build_mat()
	else:
		tubes = Materials.led(Color(0.86, 0.95, 1.0))
		lamps = SiteShells.build(self, _root, site, tubes)
		_build_modem()
		_build_panel()
		_build_zones()
	_build_sign()
	lighting.set_site(site, lamps, tubes)
	var l := _layout()
	rig.frame_site(l["home"], l["zoom"], l["width"], l["pan"])


# ------------------------------------------------------------ helper

func _mi(mesh: Mesh, mat: Variant, pos: Vector3, rot: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Materials.get_mat(mat) if typeof(mat) == TYPE_STRING else mat
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent != null else _root).add_child(mi)
	return mi


func _box(size: Vector3, radius: float, mat: Variant, pos: Vector3, rot: Vector3 = Vector3.ZERO, parent: Node3D = null, uv: float = 1.0) -> MeshInstance3D:
	return _mi(MeshFactory.rounded_box(size, radius, 3, uv), mat, pos, rot, parent)


func _contact_shadow(pos: Vector3, size: Vector2, alpha: float = 1.0) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := _mi(q, "contact_shadow", pos + Vector3(0, 0.003, 0), Vector3(-90, 0, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transparency = 1.0 - alpha


func _cable(points: PackedVector3Array, mat: String, radius: float = 0.0065, parent: Node3D = null) -> MeshInstance3D:
	var path := MeshFactory.smooth_path(points, 10)
	var mi := _mi(MeshFactory.tube(path, radius, 8), mat, Vector3.ZERO, Vector3.ZERO, parent)
	return mi


func _pick_body(id: String, size: Vector3, pos: Vector3, layer: int = PICK_LAYER) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.position = pos
	body.set_meta("pick_id", id)
	_root.add_child(body)
	return body


# ------------------------------------------------------------ costruzione

func _build_shell() -> void:
	var x0 := ROOM_X.x
	var x1 := ROOM_X.y
	var z0 := ROOM_Z.x
	var z1 := ROOM_Z.y
	var w := x1 - x0
	var d := z1 - z0
	# Basamento con bordo smussato e pavimento in parquet
	_box(Vector3(w + WALL_T + 0.08, 0.22, d + WALL_T + 0.08), 0.05, "slab", Vector3((x0 + x1) * 0.5 - WALL_T * 0.5, -0.11 - 0.012, (z0 + z1) * 0.5 - WALL_T * 0.5))
	_box(Vector3(w, 0.024, d), 0.006, "floor", Vector3((x0 + x1) * 0.5, -0.012, (z0 + z1) * 0.5))
	# Parete sinistra
	_box(Vector3(WALL_T, WALL_H, d + WALL_T), 0.012, "wall", Vector3(x0 - WALL_T * 0.5, WALL_H * 0.5, (z0 + z1) * 0.5 - WALL_T * 0.5), Vector3.ZERO, null, 1.0)
	# Parete di fondo con apertura per la finestra
	var wx0 := -1.75
	var wx1 := -0.65
	var wy0 := 1.05
	var wy1 := 2.05
	var bz := z0 - WALL_T * 0.5
	_box(Vector3(wx0 - x0, WALL_H, WALL_T), 0.006, "wall", Vector3((x0 + wx0) * 0.5, WALL_H * 0.5, bz))
	_box(Vector3(x1 - wx1, WALL_H, WALL_T), 0.006, "wall", Vector3((wx1 + x1) * 0.5, WALL_H * 0.5, bz))
	_box(Vector3(wx1 - wx0, wy0, WALL_T), 0.006, "wall", Vector3((wx0 + wx1) * 0.5, wy0 * 0.5, bz))
	_box(Vector3(wx1 - wx0, WALL_H - wy1, WALL_T), 0.006, "wall", Vector3((wx0 + wx1) * 0.5, (wy1 + WALL_H) * 0.5, bz))
	# Battiscopa
	_box(Vector3(w, 0.08, 0.016), 0.005, "baseboard", Vector3((x0 + x1) * 0.5, 0.04, z0 + 0.008))
	_box(Vector3(0.016, 0.08, d), 0.005, "baseboard", Vector3(x0 + 0.008, 0.04, (z0 + z1) * 0.5))
	# Cimasa sui bordi superiori delle pareti
	_box(Vector3(w + WALL_T, 0.03, WALL_T + 0.02), 0.01, "wall_outer", Vector3((x0 + x1) * 0.5 - WALL_T * 0.5, WALL_H + 0.015, bz))
	_box(Vector3(WALL_T + 0.02, 0.03, d + WALL_T), 0.01, "wall_outer", Vector3(x0 - WALL_T * 0.5, WALL_H + 0.015, (z0 + z1) * 0.5 - WALL_T * 0.5))
	# Tappeto
	_box(Vector3(1.6, 0.012, 1.15), 0.006, "fabric_rug", Vector3(0.05, 0.006, 0.45))
	_box(Vector3(1.45, 0.013, 0.05), 0.004, "fabric_white", Vector3(0.05, 0.007, 0.0))
	_box(Vector3(1.45, 0.013, 0.05), 0.004, "fabric_white", Vector3(0.05, 0.007, 0.9))


func _build_window() -> void:
	var cx := -1.2
	var z := ROOM_Z.x - WALL_T * 0.5
	var w := 1.1
	var y0 := 1.05
	var y1 := 2.05
	var fw := 0.05
	_box(Vector3(w, fw, WALL_T + 0.02), 0.01, "window_frame", Vector3(cx, y1 - fw * 0.5, z))
	_box(Vector3(w, fw, WALL_T + 0.02), 0.01, "window_frame", Vector3(cx, y0 + fw * 0.5, z))
	_box(Vector3(fw, y1 - y0, WALL_T + 0.02), 0.01, "window_frame", Vector3(cx - w * 0.5 + fw * 0.5, (y0 + y1) * 0.5, z))
	_box(Vector3(fw, y1 - y0, WALL_T + 0.02), 0.01, "window_frame", Vector3(cx + w * 0.5 - fw * 0.5, (y0 + y1) * 0.5, z))
	_box(Vector3(0.035, y1 - y0, 0.05), 0.008, "window_frame", Vector3(cx, (y0 + y1) * 0.5, z))
	_box(Vector3(w - 0.1, 0.03, 0.05), 0.008, "window_frame", Vector3(cx, y0 + 0.62, z))
	# Davanzale interno
	_box(Vector3(w + 0.12, 0.035, 0.16), 0.01, "window_frame", Vector3(cx, y0 - 0.0175, ROOM_Z.x + 0.05))
	var glass := _box(Vector3(w - 0.08, y1 - y0 - 0.08, 0.006), 0.002, "glass", Vector3(cx, (y0 + y1) * 0.5, z - 0.01))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cielo al tramonto oltre la finestra (non proietta ombre)
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.5)
	var sky := _mi(q, "sky", Vector3(cx, 1.5, z - 0.3))
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tenda raccolta a lato
	_box(Vector3(0.14, 1.35, 0.06), 0.03, "fabric_duvet", Vector3(cx - w * 0.5 - 0.1, 1.42, ROOM_Z.x + 0.06))
	_box(Vector3(1.6, 0.025, 0.025), 0.012, "steel_dark", Vector3(cx - 0.1, 2.16, ROOM_Z.x + 0.07))


func _build_desk() -> void:
	var cx := -1.2
	var cz := -1.45
	var top_y := 0.75
	_box(Vector3(1.5, 0.036, 0.68), 0.012, "wood", Vector3(cx, top_y - 0.018, cz), Vector3.ZERO, null, 0.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.045, top_y - 0.036, 0.045), 0.01, "wood_dark", Vector3(cx + sx * 0.69, (top_y - 0.036) * 0.5, cz + sz * 0.29))
	# Pannello posteriore e cassettiera sospesa
	_box(Vector3(1.36, 0.3, 0.018), 0.006, "wood_dark", Vector3(cx, top_y - 0.2, cz - 0.3))
	_box(Vector3(0.42, 0.12, 0.6), 0.01, "wood", Vector3(cx - 0.48, top_y - 0.096, cz + 0.01), Vector3.ZERO, null, 0.6)
	_box(Vector3(0.12, 0.016, 0.02), 0.007, "steel", Vector3(cx - 0.48, top_y - 0.096, cz + 0.32))
	_contact_shadow(Vector3(cx, 0, cz), Vector2(1.8, 0.95), 0.8)


func _build_chair() -> void:
	var root := Node3D.new()
	root.position = _chair_at
	root.rotation_degrees.y = 32.0
	_root.add_child(root)
	# Base a cinque razze con rotelle
	for i in 5:
		var a := TAU * float(i) / 5.0
		var arm := _box(Vector3(0.3, 0.03, 0.05), 0.014, "plastic_dark", Vector3(cos(a) * 0.14, 0.07, sin(a) * 0.14), Vector3(0, -rad_to_deg(a), 0), root)
		arm.rotation.y = -a
		_mi(MeshFactory.bevel_cylinder(0.025, 0.04, 0.012, 16), "plastic_black", Vector3(cos(a) * 0.28, 0.0, sin(a) * 0.28), Vector3.ZERO, root)
	_mi(MeshFactory.bevel_cylinder(0.04, 0.06, 0.01, 20), "plastic_dark", Vector3(0, 0.05, 0), Vector3.ZERO, root)
	_mi(MeshFactory.bevel_cylinder(0.022, 0.32, 0.006, 20), "steel", Vector3(0, 0.08, 0), Vector3.ZERO, root)
	# Seduta e schienale imbottiti
	_box(Vector3(0.48, 0.08, 0.46), 0.035, "fabric_teal", Vector3(0, 0.46, 0), Vector3.ZERO, root)
	_box(Vector3(0.42, 0.03, 0.4), 0.01, "plastic_dark", Vector3(0, 0.41, 0), Vector3.ZERO, root)
	_box(Vector3(0.05, 0.36, 0.03), 0.012, "plastic_dark", Vector3(0, 0.6, 0.24), Vector3(-8, 0, 0), root)
	_box(Vector3(0.44, 0.5, 0.07), 0.04, "fabric_teal", Vector3(0, 0.84, 0.27), Vector3(-10, 0, 0), root)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.04, 0.025, 0.26), 0.012, "plastic_dark", Vector3(sx * 0.26, 0.62, 0.02), Vector3.ZERO, root)
		_box(Vector3(0.03, 0.17, 0.03), 0.01, "plastic_dark", Vector3(sx * 0.26, 0.53, 0.08), Vector3.ZERO, root)
	_contact_shadow(_chair_at, Vector2(0.75, 0.75), 0.7)


func _build_bed() -> void:
	var cx := 1.72
	var cz := -0.75
	_box(Vector3(0.95, 0.24, 2.05), 0.03, "wood", Vector3(cx, 0.15, cz), Vector3.ZERO, null, 0.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(0.06, 0.05, 0.06), 0.012, "wood_dark", Vector3(cx + sx * 0.42, 0.025, cz + sz * 0.95))
	_box(Vector3(0.95, 0.62, 0.06), 0.025, "wood", Vector3(cx, 0.41, ROOM_Z.x + 0.04), Vector3.ZERO, null, 0.6)
	_box(Vector3(0.88, 0.16, 1.95), 0.06, "fabric_white", Vector3(cx, 0.34, cz + 0.02))
	_box(Vector3(0.92, 0.09, 1.35), 0.045, "fabric_duvet", Vector3(cx, 0.43, cz + 0.32))
	_box(Vector3(0.92, 0.1, 0.22), 0.045, "fabric_white", Vector3(cx, 0.44, cz - 0.42), Vector3(4, 0, 0))
	_box(Vector3(0.6, 0.12, 0.32), 0.06, "fabric_white", Vector3(cx, 0.47, ROOM_Z.x + 0.28), Vector3(-12, 0, 0))
	_contact_shadow(Vector3(cx, 0, cz), Vector2(1.25, 2.3), 0.8)


func _build_shelf() -> void:
	var x := ROOM_X.x + 0.16
	var cz := 0.85
	var root := Node3D.new()
	root.position = Vector3(x, 0, cz)
	_root.add_child(root)
	var h := 1.05
	var w := 0.8
	for sz: float in [-1.0, 1.0]:
		_box(Vector3(0.3, h, 0.025), 0.006, "wood", Vector3(0, h * 0.5, sz * w * 0.5), Vector3.ZERO, root, 0.6)
	for i in 4:
		_box(Vector3(0.3, 0.022, w), 0.006, "wood", Vector3(0, 0.03 + float(i) * 0.33, 0), Vector3.ZERO, root, 0.6)
	var mats := ["book_red", "book_blue", "book_yellow", "book_green", "book_blue", "paper"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for row in 3:
		var zz := -w * 0.5 + 0.04
		while zz < w * 0.5 - 0.08:
			var bw := rng.randf_range(0.025, 0.05)
			var bh := rng.randf_range(0.18, 0.27)
			var tilt := 0.0 if rng.randf() > 0.15 else 8.0
			_box(Vector3(0.2, bh, bw), 0.004, mats[rng.randi() % mats.size()], Vector3(0.0, 0.041 + float(row) * 0.33 + bh * 0.5, zz + bw * 0.5), Vector3(tilt, 0, 0), root)
			zz += bw + 0.004
			if rng.randf() < 0.08:
				zz += 0.08
	_contact_shadow(Vector3(x, 0, cz), Vector2(0.5, 1.0), 0.7)


func _build_decor() -> void:
	var top := 0.75
	monitor = MonitorView.new()
	monitor.position = Vector3(-1.25, top, -1.6)
	_root.add_child(monitor)
	# Tastiera con tasti
	var kb := Node3D.new()
	kb.position = Vector3(-1.25, top, -1.27)
	_root.add_child(kb)
	_box(Vector3(0.44, 0.022, 0.15), 0.008, "ivory", Vector3(0, 0.011, 0), Vector3(3, 0, 0), kb)
	var key_mesh := MeshFactory.rounded_box(Vector3(0.022, 0.012, 0.022), 0.004, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = key_mesh
	mm.instance_count = 15 * 5
	var k := 0
	for row in 5:
		for col in 15:
			var t := Transform3D(Basis(), Vector3(-0.19 + col * 0.026 + (0.01 if row % 2 == 1 else 0.0), 0.026 + row * 0.0015, 0.05 - row * 0.025))
			mm.set_instance_transform(k, t)
			k += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Materials.get_mat("ivory_dark")
	kb.add_child(mmi)
	# Tappetino e mouse
	_box(Vector3(0.24, 0.004, 0.2), 0.003, "plastic_dark", Vector3(-0.88, top + 0.002, -1.27))
	_mi(MeshFactory.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.028, 0.0), Vector2(0.032, 0.012), Vector2(0.026, 0.026), Vector2(0.012, 0.034), Vector2(0, 0.035)]), 24), "ivory", Vector3(-0.87, top + 0.004, -1.26), Vector3.ZERO)
	_cable(PackedVector3Array([Vector3(-0.87, top + 0.012, -1.29), Vector3(-0.9, top + 0.006, -1.42), Vector3(-1.02, top + 0.006, -1.62), Vector3(-1.1, top + 0.01, -1.74)]), "cable_white", 0.003)
	# Tazza con manico
	var mug := Node3D.new()
	mug.position = Vector3(-0.66, top, -1.52)
	_root.add_child(mug)
	_mi(MeshFactory.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.034, 0.0), Vector2(0.038, 0.006), Vector2(0.04, 0.09), Vector2(0.036, 0.095), Vector2(0.033, 0.02), Vector2(0, 0.018)]), 32), "ceramic_teal", Vector3.ZERO, Vector3.ZERO, mug)
	var handle := _mi(MeshFactory.torus(0.024, 0.006, 24, 8), "ceramic_teal", Vector3(0.042, 0.05, 0), Vector3(90, 0, 0), mug)
	handle.scale = Vector3(1, 1, 1.15)
	_mi(MeshFactory.bevel_cylinder(0.032, 0.004, 0.001, 24), "soil", Vector3(0, 0.07, 0), Vector3.ZERO, mug)
	# Pianta in vaso
	var plant := Node3D.new()
	plant.position = Vector3(-1.82, top, -1.62)
	_root.add_child(plant)
	_mi(MeshFactory.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0.0), Vector2(0.075, 0.13), Vector2(0.082, 0.14), Vector2(0.078, 0.15), Vector2(0.07, 0.145), Vector2(0, 0.14)]), 32), "terracotta", Vector3.ZERO, Vector3.ZERO, plant)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 11:
		var lf := _mi(MeshFactory.leaf(rng.randf_range(0.16, 0.26), rng.randf_range(0.06, 0.09), rng.randf_range(0.05, 0.12)), "leaf" if i % 3 else "leaf_light", Vector3(0, 0.13, 0), Vector3.ZERO, plant)
		lf.rotation = Vector3(rng.randf_range(-0.25, 0.1), TAU * float(i) / 11.0 + rng.randf_range(-0.2, 0.2), 0)
	# Cuffie appoggiate
	var hp := Node3D.new()
	hp.position = Vector3(-1.62, top + 0.02, -1.33)
	hp.rotation_degrees = Vector3(0, 25, 0)
	_root.add_child(hp)
	var arc := PackedVector3Array()
	for i in 13:
		var a := PI * float(i) / 12.0
		arc.append(Vector3(cos(a) * 0.085, 0.004, -sin(a) * 0.085 + 0.02))
	_mi(MeshFactory.tube(arc, 0.008, 8), "plastic_dark", Vector3.ZERO, Vector3.ZERO, hp)
	for sx: float in [-1.0, 1.0]:
		_mi(MeshFactory.bevel_cylinder(0.035, 0.03, 0.012, 24), "plastic_dark", Vector3(sx * 0.085, -0.02, 0.02), Vector3.ZERO, hp)
		_mi(MeshFactory.bevel_cylinder(0.03, 0.01, 0.005, 24), "fabric_teal", Vector3(sx * 0.085, 0.008, 0.02), Vector3.ZERO, hp)
	# Quaderno
	_box(Vector3(0.17, 0.012, 0.23), 0.003, "book_red", Vector3(-1.62, top + 0.006, -1.58), Vector3(0, -12, 0))
	_box(Vector3(0.16, 0.004, 0.22), 0.002, "paper", Vector3(-1.62, top + 0.014, -1.58), Vector3(0, -12, 0))
	# Quadro astratto sulla parete sinistra
	var px := ROOM_X.x + 0.012
	_box(Vector3(0.025, 0.62, 0.48), 0.006, "wood_dark", Vector3(px, 1.62, -0.35))
	_box(Vector3(0.008, 0.54, 0.4), 0.002, "paper", Vector3(px + 0.012, 1.62, -0.35))
	_mi(MeshFactory.bevel_cylinder(0.11, 0.004, 0.001, 32), "book_yellow", Vector3(px + 0.018, 1.7, -0.3), Vector3(0, 0, -90))
	_box(Vector3(0.004, 0.2, 0.28), 0.001, "book_blue", Vector3(px + 0.018, 1.48, -0.38))
	_box(Vector3(0.004, 0.06, 0.32), 0.001, "book_red", Vector3(px + 0.02, 1.36, -0.35))


func _build_modem() -> void:
	var root := Node3D.new()
	var at: Vector3 = _layout()["modem"]
	root.position = at
	_root.add_child(root)
	_box(Vector3(0.08, 0.04, 0.03), 0.008, "plastic_dark", Vector3(0, -0.05, 0.0), Vector3.ZERO, root)
	_box(Vector3(0.2, 0.14, 0.045), 0.014, "plastic_black", Vector3(0, 0, 0.035), Vector3.ZERO, root)
	_box(Vector3(0.17, 0.02, 0.004), 0.003, "plastic_dark", Vector3(0, -0.035, 0.058), Vector3.ZERO, root)
	for i in 5:
		var m := Materials.led(Color(0.38, 0.87, 0.75) if i > 0 else Color(0.4, 1.0, 0.55))
		_modem_leds.append(m)
		var l := _mi(MeshFactory.bevel_cylinder(0.0045, 0.004, 0.0015, 12), m, Vector3(-0.06 + i * 0.03, -0.035, 0.058), Vector3(90, 0, 0), root)
		l.material_override = m
	for sx: float in [-1.0, 1.0]:
		var ant := _mi(MeshFactory.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0.0), Vector2(0.008, 0.02), Vector2(0.006, 0.16), Vector2(0.004, 0.17), Vector2(0, 0.172)]), 16), "plastic_black", Vector3(sx * 0.08, 0.065, 0.03), Vector3(0, 0, -sx * 12.0), root)
		ant.rotation_degrees.x = -6.0
	_pick_body("modem", Vector3(0.42, 0.5, 0.4), at + Vector3(0, 0.05, 0.12))


func _build_power() -> void:
	# Presa a muro
	var o := Node3D.new()
	o.position = OUTLET_POS
	_root.add_child(o)
	_box(Vector3(0.12, 0.08, 0.012), 0.008, "baseboard", Vector3(0, 0, 0.006), Vector3.ZERO, o)
	for sx: float in [-1.0, 1.0]:
		_mi(MeshFactory.bevel_cylinder(0.018, 0.004, 0.002, 24), "ivory_dark", Vector3(sx * 0.03, 0, 0.012), Vector3(90, 0, 0), o)
		for hx: float in [-1.0, 1.0]:
			_mi(MeshFactory.bevel_cylinder(0.003, 0.004, 0.001, 8), "slot_dark", Vector3(sx * 0.03 + hx * 0.008, 0, 0.014), Vector3(90, 0, 0), o)
	# Multipresa a pavimento con interruttore luminoso
	var s := Node3D.new()
	s.position = STRIP_POS
	_root.add_child(s)
	_box(Vector3(0.38, 0.045, 0.07), 0.016, "cable_white", Vector3(0, 0.0225, 0), Vector3.ZERO, s)
	for i in 4:
		_mi(MeshFactory.bevel_cylinder(0.019, 0.004, 0.002, 20), "ivory_dark", Vector3(-0.12 + i * 0.07, 0.045, 0), Vector3.ZERO, s)
		for hx: float in [-1.0, 1.0]:
			_mi(MeshFactory.bevel_cylinder(0.003, 0.003, 0.001, 8), "slot_dark", Vector3(-0.12 + i * 0.07 + hx * 0.008, 0.048, 0), Vector3.ZERO, s)
	_strip_led = Materials.led(Color(1.0, 0.35, 0.3))
	var sw := _box(Vector3(0.03, 0.012, 0.035), 0.005, _strip_led, Vector3(0.165, 0.048, 0), Vector3.ZERO, s)
	sw.material_override = _strip_led
	_contact_shadow(STRIP_POS, Vector2(0.5, 0.18), 0.6)
	# Indicatore del punto di interesse (visibile solo durante il blackout)
	_outlet_marker = _mi(MeshFactory.torus(0.24, 0.01, 48, 6), "ring", Vector3(0.96, 0.01, -1.62))
	_outlet_marker.material_override = Materials.led(Color(1.0, 0.75, 0.42))
	(_outlet_marker.material_override as StandardMaterial3D).emission_energy_multiplier = 2.5
	_outlet_marker.visible = false
	_outlet_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pick_body("outlet", Vector3(0.75, 0.55, 0.45), Vector3(0.95, 0.22, -1.6))


func _build_cables() -> void:
	var y := 0.007
	# Tower 1 -> multipresa
	_cable(PackedVector3Array([Vector3(-0.10, 0.1, -1.52), Vector3(-0.10, 0.02, -1.62), Vector3(-0.02, y, -1.745), Vector3(0.35, y, -1.755), Vector3(0.58, y, -1.745), Vector3(0.66, 0.035, -1.72)]), "cable")
	# Monitor -> dietro la scrivania -> multipresa
	_cable(PackedVector3Array([Vector3(-1.25, 0.95, -1.66), Vector3(-1.2, 0.78, -1.74), Vector3(-1.1, 0.4, -1.77), Vector3(-1.0, y, -1.77), Vector3(-0.4, y, -1.768), Vector3(0.5, y, -1.765), Vector3(0.70, 0.035, -1.73)]), "cable")
	# Multipresa -> presa a muro
	_cable(PackedVector3Array([Vector3(0.99, 0.022, -1.72), Vector3(1.07, 0.012, -1.755), Vector3(1.12, 0.12, -1.776), Vector3(1.12, 0.25, -1.778)]), "cable_white", 0.0075)
	# Alimentazione del modem lungo la parete
	_cable(PackedVector3Array([Vector3(1.09, 1.22, -1.765), Vector3(1.06, 0.9, -1.778), Vector3(1.04, 0.3, -1.778), Vector3(1.0, 0.04, -1.77), Vector3(0.92, 0.04, -1.725)]), "cable", 0.005)
	# Ethernet blu dal modem al tower 1 lungo il battiscopa
	_cable(PackedVector3Array([Vector3(1.15, 1.22, -1.765), Vector3(1.16, 0.6, -1.782), Vector3(1.17, 0.1, -1.785), Vector3(1.1, y, -1.785), Vector3(0.3, y, -1.785), Vector3(-0.1, y, -1.78), Vector3(-0.2, 0.03, -1.6), Vector3(-0.2, 0.12, -1.52)]), "cable_blue", 0.005)
	# Cavi del secondo tower (compaiono con l'acquisto)
	_h2_cables = Node3D.new()
	_h2_cables.visible = false
	_root.add_child(_h2_cables)
	_cable(PackedVector3Array([Vector3(0.53, 0.1, -1.52), Vector3(0.54, 0.02, -1.62), Vector3(0.62, y, -1.69), Vector3(0.74, 0.035, -1.72)]), "cable", 0.0065, _h2_cables)
	_cable(PackedVector3Array([Vector3(0.43, 0.12, -1.52), Vector3(0.43, 0.02, -1.62), Vector3(0.5, y, -1.74), Vector3(0.62, y, -1.785), Vector3(0.9, y, -1.786)]), "cable_blue", 0.005, _h2_cables)


func _build_mat() -> void:
	var p: Vector3 = LAYOUT["camera"]["cells"][1][0]
	_box(Vector3(0.5, 0.006, 0.6), 0.003, "mat_antistatic", Vector3(p.x, 0.003, p.z))
	_box(Vector3(0.5, 0.0065, 0.012), 0.002, "steel_dark", Vector3(p.x, 0.0035, p.z + 0.26))


## Quadro elettrico a parete, al posto della multipresa.
func _build_panel() -> void:
	var p: Vector3 = _layout()["panel"]
	var wall: float = (_layout()["modem"] as Vector3).z
	_box(Vector3(0.42, 0.56, 0.1), 0.012, "steel_dark", Vector3(p.x, 0.75, wall + 0.05))
	_box(Vector3(0.38, 0.52, 0.02), 0.008, "node_shell", Vector3(p.x, 0.75, wall + 0.105))
	for i in 6:
		_box(Vector3(0.034, 0.07, 0.02), 0.004, "plastic_black", Vector3(p.x - 0.125 + i * 0.05, 0.86, wall + 0.118))
	_strip_led = Materials.led(Color(0.4, 1.0, 0.55))
	_box(Vector3(0.06, 0.03, 0.012), 0.005, _strip_led, Vector3(p.x, 0.62, wall + 0.12))
	_box(Vector3(0.05, 0.48, 0.04), 0.01, "steel", Vector3(p.x, 0.24, wall + 0.03))
	_outlet_marker = _mi(MeshFactory.torus(0.24, 0.01, 48, 6), Materials.led(Color(1.0, 0.75, 0.42)), Vector3(p.x, 0.01, p.z + 0.1))
	_outlet_marker.visible = false
	_outlet_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pick_body("outlet", Vector3(0.5, 1.0, 0.35), Vector3(p.x, 0.55, wall + 0.17))


## Perimetro luminoso di ogni zona termica: verde-acqua, ambra sopra l'avviso, rosso oltre il limite.
func _build_zones() -> void:
	var areas: Array = _layout()["areas"]
	for i in areas.size():
		var c: Vector3 = areas[i][0]
		var sz: Vector2 = areas[i][1]
		var mat := Materials.led(Color(0.38, 0.87, 0.75))
		_zone_mats.append(mat)
		for s: float in [-1.0, 1.0]:
			_box(Vector3(sz.x, 0.006, 0.022), 0.002, mat, c + Vector3(0, 0.004, s * sz.y * 0.5))
			_box(Vector3(0.022, 0.006, sz.y), 0.002, mat, c + Vector3(s * sz.x * 0.5, 0.004, 0))
		var label := Label3D.new()
		label.text = String.chr(65 + i)
		label.font_size = 78
		label.pixel_size = 0.005
		label.modulate = Color(0.95,0.98,1.0)
		label.rotation.x = -PI / 2
		label.position = c + Vector3(0, 0.025, sz.y * 0.42)
		_root.add_child(label)
		_pick_body("zone%d" % i, Vector3(sz.x, 0.02, sz.y), c)


func _build_sign() -> void:
	var p: Vector3 = _layout()["sign"]
	_box(Vector3(0.92, 0.26, 0.035), 0.02, "sign_board", p)
	_sign_rim = Materials.led(Color(0.38, 0.87, 0.75))
	var rim := _box(Vector3(0.95, 0.29, 0.02), 0.025, _sign_rim, p + Vector3(0, 0, -0.008))
	rim.material_override = _sign_rim
	_sign_label = Label3D.new()
	_sign_label.text = Loc.t("sign.text")
	_sign_label.font_size = 64
	_sign_label.pixel_size = 0.0018
	_sign_label.position = p + Vector3(0, 0, 0.02)
	_sign_label.modulate = Color(0.35, 0.38, 0.42)
	_sign_label.outline_size = 0
	_sign_label.shaded = false
	_sign_label.double_sided = false
	_root.add_child(_sign_label)


# ------------------------------------------------------------ stato

## Aggiorna la scena dallo stato simulato e dalle metriche derivate.
func apply_snapshot(s: GameState, m: Dictionary, load_history: Array) -> void:
	if s.site != _site or _annex != bool(s.ops.regional):
		_annex = s.ops.regional
		_build_site(s.site)
		if _annex:
			_box(Vector3(4,0.24,7),0.05,"slab",Vector3(7.1,-0.13,0))
			_box(Vector3(4,0.02,7),0.004,"tile",Vector3(7.1,-0.01,0))
			for i in 12:
				var p := _cell_transform(i+24).origin
				_box(Vector3(0.82,0.68,0.85),0.02,"steel_dark",p-Vector3(0,0.34,0))
				_box(Vector3(0.65,0.08,0.02),0.004,"wall_band",p+Vector3(0,-0.15,0.43))
			rig.frame_site(Vector3(2,0.6,0),15,17,7)
	_tripped = s.tripped
	var hosts_m: Dictionary = m["hosts"]
	var animate := not towers.is_empty()
	_sync_racks(s, animate)
	var seen := {}
	var any_on := false
	var busy := 0.0
	for h in s.hosts:
		var hid: String = str(h["id"])
		seen[hid] = true
		_sync_host(s, h, animate)
		var tv: HostView = towers[hid]
		var hm: Dictionary = hosts_m[hid]
		any_on = any_on or bool(hm["on"])
		busy += float(hm["cpu_req"])
		tv.apply_state(bool(hm["on"]), float(hm["load"]), str(h["profile"]) == "eco")
		var fault := bool(h["broken"]) or bool(h["halt"])
		tv.set_alarm(HostView.WORKING if not (h["work"] as Dictionary).is_empty() else (HostView.FAULT if fault else HostView.OK))
	_drop_missing(towers, seen)
	_sync_coolers(s, animate)
	if _h2_cables != null:
		_h2_cables.visible = s.hosts.size() >= 2
	if _site == "camera":
		any_on = bool(hosts_m["h1"]["on"])
		busy = float(hosts_m["h1"]["cpu_req"])
	monitor.apply_state(any_on, ("graph" if busy > 0.0 else "boot") if any_on else "off", load_history, Loc.t("monitor.load"))
	for i in _zone_mats.size():
		var zt := float(m["zones"][i]["t"])
		var col := Color(0.38, 0.87, 0.75)
		if zt >= 38.0 or bool(m["zones"][i]["hot"]):
			col = Color(1.0, 0.28, 0.22)
		elif zt >= 34.0:
			col = Color(1.0, 0.68, 0.2)
		_zone_mats[i].emission = col
		_zone_mats[i].albedo_color = col.darkened(0.5)
		_zone_mats[i].emission_energy_multiplier = 0.0 if s.tripped else 0.9
	_net_activity = 0.0 if s.tripped else clampf(float(m["net_used"]) / maxf(1.0, float(m["net_cap"])), 0.0, 1.0)
	_strip_led.emission_energy_multiplier = 0.0 if s.tripped else 2.2
	_outlet_marker.visible = s.tripped
	lighting.set_blackout(s.tripped)
	var lit := s.victory
	if lit != _sign_on:
		_sign_on = lit
		_sign_label.modulate = Color(0.55, 1.0, 0.88) if lit else Color(0.35, 0.38, 0.42)
		_sign_rim.emission_energy_multiplier = 2.6 if lit else 0.0


func _drop_missing(d: Dictionary, seen: Dictionary) -> void:
	for id in d.keys():
		if not seen.has(id):
			(d[id] as Node3D).queue_free()
			d.erase(id)
			_places.erase(id)


func _cell_transform(cell: int) -> Transform3D:
	if cell >= 24:
		return Transform3D(Basis(), Vector3(6.1+(cell-24)%3,0.68,-2.4+floorf(float(cell-24)/3)*1.5))
	var cells: Array = _layout()["cells"]
	var c: Array = cells[clampi(cell, 0, cells.size() - 1)]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(c[1]))), c[0])


func _sync_racks(s: GameState, animate: bool) -> void:
	var seen := {}
	for r in s.racks:
		var id := str(r["id"])
		seen[id] = true
		if not racks.has(id):
			var v := RackView.new()
			v.host_id = id
			v.transform = _cell_transform(int(r["cell"]))
			_root.add_child(v)
			racks[id] = v
			_pop(v, animate)
	_drop_missing(racks, seen)


func _sync_host(s: GameState, h: Dictionary, animate: bool) -> void:
	var hid := str(h["id"])
	var rid := str(h["rack"])
	var place := "%s|%s|%d|%d" % [h["model"], rid, int(h["unit"]), int(h["slot"])]
	if towers.has(hid) and str(_places[hid]) == place:
		return
	var at := _cell_transform(int(h["slot"]) if rid.is_empty() else int(s.rack(rid)["cell"]))
	if not rid.is_empty():
		at.origin += Vector3(0, RackView.BASE + float(h["unit"]) * MachineView.UNIT, 0)
	var relic := bool(h["starter"]) and _site != "camera"
	if relic:
		at.origin.y += 0.028
	if towers.has(hid) and str(_places[hid]).get_slice("|", 0) != str(h["model"]):
		(towers[hid] as Node3D).queue_free()
		towers.erase(hid)
	if not towers.has(hid):
		var v: HostView = TowerView.new() if str(h["model"]) == "tower_used" else MachineView.create(str(h["model"]), _units(str(h["model"])))
		v.host_id = hid
		_root.add_child(v)
		v.set_detail(not _far)
		if relic:
			# Il primo tower resta in mostra su una pedana di legno.
			v.part(MeshFactory.rounded_box(Vector3(0.36, 0.03, 0.58), 0.008, 2, 0.6), "wood", Vector3(0, -0.013, 0))
		towers[hid] = v
		_pop(v, animate)
	(towers[hid] as Node3D).position = at.origin
	(towers[hid] as Node3D).rotation = at.basis.get_euler()
	_places[hid] = place


func _units(model: String) -> int:
	return {"node_standard": 2, "node_archive": 3, "node_compute": 4}.get(model, 0)


## Primo punto libero (0 o 1) per un'unità di raffreddamento nella zona.
func _cool_spot(zone: int) -> int:
	for id in coolers:
		if (coolers[id] as CoolerView).host_id == "zone%d" % zone and int(_places[id]) == 0:
			return 1
	return 0


func _sync_coolers(s: GameState, animate: bool) -> void:
	var seen := {}
	for u in s.cooling:
		seen[str(u["id"])] = "%s%d" % [u["kind"], int(u["zone"])]
	for id in coolers.keys():
		var old: CoolerView = coolers[id]
		if not seen.has(id) or str(seen[id]) != old.kind + old.host_id.trim_prefix("zone"):
			old.queue_free()
			coolers.erase(id)
			_places.erase(id)
	for u in s.cooling:
		var id := str(u["id"])
		if not coolers.has(id):
			var zone := int(u["zone"])
			var n := _cool_spot(zone)
			var c: Array = _layout()["cool"][zone][n]
			var v := CoolerView.new()
			v.kind = str(u["kind"])
			v.host_id = "zone%d" % zone
			v.position = c[0]
			v.rotation_degrees.y = float(c[1])
			_root.add_child(v)
			coolers[id] = v
			_places[id] = n
			_pop(v, animate)
		(coolers[id] as CoolerView).apply_state(not s.tripped, 0.0, false)


func _pop(v: Node3D, animate: bool) -> void:
	if not animate or reduced_motion:
		return
	v.scale = Vector3(1, 0.01, 1)
	v.create_tween().tween_property(v, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Mostra i posti liberi per un articolo. Il primo è quello consigliato ("slot"), gli altri "slot1", "slot2"…
func set_build_mode(item: String, spots: Array) -> void:
	_build_mode = not spots.is_empty()
	for n in _ghosts.get_children():
		_ghosts.remove_child(n)
		n.queue_free()
	_spots = []
	for i in spots.size():
		var spot: Dictionary = spots[i]
		var at := Transform3D.IDENTITY
		var size := Vector3(TowerView.W, TowerView.H, TowerView.D)
		if spot.has("zone"):
			var zone := int(spot["zone"])
			var c: Array = _layout()["cool"][zone][_cool_spot(zone)]
			at = Transform3D(Basis(Vector3.UP, deg_to_rad(float(c[1]))), c[0])
			size = Vector3(0.36, 0.9, 0.34) if item == "ac" else Vector3(0.32, 0.76, 0.2)
		elif spot.has("rack"):
			at = (racks[str(spot["rack"])] as Node3D).transform
			at.origin.y += RackView.BASE + float(spot.get("unit", 0)) * MachineView.UNIT
			size = Vector3(MachineView.NODE_W + 0.03, _units(item) * MachineView.UNIT, MachineView.NODE_D + 0.2)
		else:
			at = _cell_transform(int(spot["cell"]))
			if item == "rack":
				size = Vector3(RackView.W, 0.84, RackView.D)
			elif item == "mini_pc":
				size = Vector3(0.3, 0.26, 0.28)
		var center := at.origin + Vector3(0, size.y * 0.5 + 0.012, 0)
		var g := _mi(MeshFactory.rounded_box(size, 0.012), "ghost" if i == 0 else "ghost_dim", center, Vector3.ZERO, _ghosts)
		g.basis = at.basis.orthonormalized()
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var body := _pick_body("slot" if i == 0 else "slot%d" % i, size + Vector3(0.12, 0.1, 0.2), center, SLOT_LAYER)
		body.basis = g.basis
		body.reparent(_ghosts)
		_spots.append([at.origin, size.y])


func _spot_of(id: String) -> Array:
	var i := id.trim_prefix("slot").to_int()
	return _spots[i] if i < _spots.size() else [Vector3.ZERO, 0.4]


func set_selected(id: String) -> void:
	_selected = id
	_ring.visible = not id.is_empty() and not id.begins_with("zone")
	if not _ring.visible:
		return
	var p := world_pos_of(id)
	var r := 0.3
	if id == "modem":
		p.z += 0.3
		r = 0.22
	elif id == "outlet":
		r = 0.32
	elif id.begins_with("slot"):
		r = 0.38
	elif racks.has(id) or (towers.has(id) and towers[id] is MachineView and (towers[id] as MachineView).units > 0):
		r = 0.56
	_ring.position = Vector3(p.x, 0.012, p.z)
	_ring.scale = Vector3(r / 0.3, 1.0, r / 0.3)


## Posizione mondo di un elemento selezionabile (per inquadratura ed etichette).
func world_pos_of(id: String) -> Vector3:
	for d: Dictionary in [towers, racks]:
		if d.has(id):
			return (d[id] as Node3D).position
	if id.begins_with("slot"):
		return _spot_of(id)[0]
	if id.begins_with("zone"):
		return (_layout()["areas"] as Array)[id.trim_prefix("zone").to_int()][0]
	match id:
		"modem":
			return _layout()["modem"]
		"outlet":
			return (_layout()["panel"] as Vector3) + Vector3(0, 0.1, 0)
		"sign":
			return _layout()["sign"]
	return Vector3.ZERO


func label_anchor(id: String) -> Vector3:
	for d: Dictionary in [towers, racks]:
		if d.has(id):
			return (d[id] as Node3D).position + Vector3(0, (d[id] as HostView).height() + 0.08, 0)
	if id.begins_with("slot"):
		return (_spot_of(id)[0] as Vector3) + Vector3(0, float(_spot_of(id)[1]) + 0.1, 0)
	match id:
		"outlet":
			return (_layout()["panel"] as Vector3) + Vector3(0, 0.4 if _site == "camera" else 1.15, 0)
		"modem":
			return (_layout()["modem"] as Vector3) + Vector3(0, 0.22, 0)
	return world_pos_of(id)


## Raycast sui livelli dedicati: restituisce l'id selezionabile o "".
func pick(screen_pos: Vector2) -> String:
	var cam := rig.camera
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 100.0)
	q.collision_mask = PICK_LAYER | (SLOT_LAYER if _build_mode else 0)
	q.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return ""
	var col: Object = hit["collider"]
	if col != null and col.has_meta("pick_id"):
		return str(col.get_meta("pick_id"))
	return ""


func _process(delta: float) -> void:
	_ring_t += delta
	if _ring.visible and not reduced_motion:
		var s := 0.85 + sin(_ring_t * 3.0) * 0.15
		_ring.material_override.set("albedo_color", Color(0.38 * s, 0.87 * s, 0.75 * s, 1.0))
	if _build_mode:
		var a := 0.22 + (0.0 if reduced_motion else sin(_ring_t * 4.0) * 0.08)
		(Materials.get_mat("ghost") as StandardMaterial3D).albedo_color = Color(0.20, 0.95, 0.72, a + 0.18)
	if _outlet_marker.visible:
		var e := 2.5 + (0.0 if reduced_motion else sin(_ring_t * 5.0) * 1.5)
		(_outlet_marker.material_override as StandardMaterial3D).emission_energy_multiplier = e
	# LED del modem: alimentazione, linea e attività proporzionale alla rete usata
	_led_timer -= delta
	if _led_timer <= 0.0:
		_led_timer = 0.12
		for i in _modem_leds.size():
			var e := 0.0
			if i == 0:
				e = 2.0
			elif i == 1 or i == 2:
				e = 1.8
			elif not _tripped:
				e = 2.2 if randf() < 0.15 + _net_activity * 0.75 else 0.2
			_modem_leds[i].emission_energy_multiplier = e
	var far := rig.zoom_is_far()
	if far != _far:
		_far = far
		for id in towers:
			(towers[id] as HostView).set_detail(not far)
