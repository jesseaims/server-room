class_name SiteShells
extends RefCounted
## Muri, pavimento, luci e arredi del garage e della sala server. Restituisce i punti luce.


static func build(v: RoomView3D, root: Node3D, site: String, tubes: StandardMaterial3D) -> Array:
	if site == "dc":
		_desk(v, Vector3(3.4,0,-3.04))
		_walls(v, 10, 7, 2.8, "wall_hall", 1.25)
		v._box(Vector3(10,0.02,7), 0.003, "tile", Vector3(0,-0.01,0))
		for z in [-3,-1,1,3]:
			v._box(Vector3(9.9,0.007,0.14),0.002,"steel_dark",Vector3(0,0,z))
			v._box(Vector3(9.9,0.008,0.03),0.002,"wall_band",Vector3(0,0,z))
		for x in [-3.6,-1.2,1.2,3.6]:
			_tube(v,Vector3(x,2.6,-3.4),2.1,false,tubes)
			for offset in [-0.08,0.0,0.08]:
				v._box(Vector3(0.035,2.3,0.035),0.003,"cable_blue",Vector3(x+offset,1.15,-3.43))
		for z in [-2,0,2]:
			_tube(v, Vector3(-4.9,2.6,z),1.6,true,tubes)
		return [Vector3(-2,2.4,-2),Vector3(2,2.4,-2),Vector3(-2,2.4,2),Vector3(2,2.4,2)]
	return _garage(v, tubes) if site == "garage" else _hall(v, root, tubes)


static func _walls(v: RoomView3D, w: float, d: float, h: float, wall: String, band: float) -> void:
	var t := 0.12
	v._box(Vector3(w + t + 0.08, 0.24, d + t + 0.08), 0.05, "slab", Vector3(-t * 0.5, -0.145, -t * 0.5))
	v._box(Vector3(w + t, h, t), 0.01, wall, Vector3(-t * 0.5, h * 0.5, -d * 0.5 - t * 0.5))
	v._box(Vector3(t, h, d), 0.01, wall, Vector3(-w * 0.5 - t * 0.5, h * 0.5, 0))
	# Fascia colorata e zoccolo in acciaio
	v._box(Vector3(w, 0.09, 0.01), 0.003, "wall_band", Vector3(0, band, -d * 0.5 + 0.004))
	v._box(Vector3(0.01, 0.09, d), 0.003, "wall_band", Vector3(-w * 0.5 + 0.004, band, 0))
	v._box(Vector3(w, 0.1, 0.016), 0.004, "steel_dark", Vector3(0, 0.05, -d * 0.5 + 0.008))
	v._box(Vector3(0.016, 0.1, d), 0.004, "steel_dark", Vector3(-w * 0.5 + 0.008, 0.05, 0))
	v._box(Vector3(w + t, 0.03, t + 0.02), 0.01, "wall_outer", Vector3(-t * 0.5, h + 0.015, -d * 0.5 - t * 0.5))
	v._box(Vector3(t + 0.02, 0.03, d + t), 0.01, "wall_outer", Vector3(-w * 0.5 - t * 0.5, h + 0.015, -t * 0.5))


## Plafoniera lineare fissata alla parete.
static func _tube(v: RoomView3D, at: Vector3, length: float, along_z: bool, mat: StandardMaterial3D) -> void:
	var yaw := Vector3(0, 90, 0) if along_z else Vector3.ZERO
	v._box(Vector3(length, 0.05, 0.1), 0.012, "steel", at, yaw)
	var tube := v._box(Vector3(length - 0.06, 0.03, 0.05), 0.014, mat, at + (Vector3(0.05, -0.012, 0) if along_z else Vector3(0, -0.012, 0.05)), yaw)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _desk(v: RoomView3D, at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	v._root.add_child(root)
	v._box(Vector3(1.15, 0.04, 0.6), 0.01, "wood", Vector3(0, 0.75, 0), Vector3.ZERO, root, 0.6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			v._box(Vector3(0.045, 0.73, 0.045), 0.008, "steel_dark", Vector3(sx * 0.53, 0.365, sz * 0.26), Vector3.ZERO, root)
	v._box(Vector3(1.06, 0.03, 0.5), 0.008, "steel_dark", Vector3(0, 0.22, 0), Vector3.ZERO, root)
	v.monitor = MonitorView.new()
	v.monitor.position = Vector3(-0.15, 0.77, -0.1)
	root.add_child(v.monitor)
	v._box(Vector3(0.42, 0.02, 0.14), 0.008, "ivory", Vector3(-0.15, 0.782, 0.18), Vector3(3, 0, 0), root)
	v._mi(MeshFactory.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.034, 0.0), Vector2(0.038, 0.006), Vector2(0.04, 0.09), Vector2(0.036, 0.095), Vector2(0.033, 0.02), Vector2(0, 0.018)]), 32), "ceramic_teal", Vector3(0.35, 0.77, 0.12), Vector3.ZERO, root)
	v._contact_shadow(at, Vector2(1.4, 0.9), 0.8)


static func _garage(v: RoomView3D, tubes: StandardMaterial3D) -> Array:
	var w := 5.2
	var d := 4.0
	var h := 2.4
	_walls(v, w, d, h, "wall_garage", 1.05)
	v._box(Vector3(w, 0.024, d), 0.004, "concrete", Vector3(0, -0.012, 0))
	# Giunti del getto di calcestruzzo
	for x: float in [-0.9, 0.9]:
		v._box(Vector3(0.012, 0.003, d - 0.04), 0.001, "tile_gap", Vector3(x, 0.0006, 0))
	v._box(Vector3(w - 0.04, 0.003, 0.012), 0.001, "tile_gap", Vector3(0, 0.0006, 0.3))
	# Serranda a doghe sulla parete sinistra, con guide e cassonetto
	var gx := -w * 0.5 + 0.03
	for i in 13:
		v._box(Vector3(0.05, 0.135, 1.9), 0.02, "shutter", Vector3(gx, 0.17 + i * 0.14, 0.55))
	for sz: float in [-0.44, 1.54]:
		v._box(Vector3(0.09, 2.0, 0.06), 0.01, "steel_dark", Vector3(gx + 0.01, 1.0, sz))
	v._box(Vector3(0.2, 0.22, 2.06), 0.04, "steel_dark", Vector3(gx + 0.06, 2.08, 0.55))
	# Mensola con scatole e barattoli sopra il banco
	v._box(Vector3(1.15, 0.03, 0.28), 0.006, "wood", Vector3(1.95, 1.72, -1.85), Vector3.ZERO, null, 0.6)
	for sx: float in [-0.45, 0.45]:
		v._box(Vector3(0.025, 0.2, 0.22), 0.004, "steel_dark", Vector3(1.95 + sx, 1.61, -1.88))
	v._box(Vector3(0.34, 0.24, 0.24), 0.008, "cardboard", Vector3(1.6, 1.855, -1.85), Vector3(0, 6, 0))
	v._box(Vector3(0.26, 0.17, 0.22), 0.008, "cardboard", Vector3(1.95, 1.82, -1.85), Vector3(0, -5, 0))
	var tins := ["ceramic_teal", "terracotta", "steel"]
	for i in 3:
		v._mi(MeshFactory.bevel_cylinder(0.045, 0.12, 0.006, 24), tins[i], Vector3(2.17 + i * 0.11, 1.735, -1.85))
	# Pannello degli attrezzi
	v._box(Vector3(0.95, 0.42, 0.02), 0.006, "wood_dark", Vector3(2.0, 1.36, -1.985), Vector3.ZERO, null, 0.6)
	for i in 4:
		v._box(Vector3(0.018, 0.2 + 0.03 * (i % 2), 0.02), 0.006, "steel", Vector3(1.67 + i * 0.12, 1.4, -1.965), Vector3(0, 0, 4 - i * 3))
		v._box(Vector3(0.03, 0.09, 0.028), 0.01, "book_red" if i % 2 else "hazard", Vector3(1.67 + i * 0.12, 1.29, -1.962))
	v._mi(MeshFactory.torus(0.07, 0.012, 32, 8), "cable_blue", Vector3(2.3, 1.4, -1.955), Vector3(90, 0, 0))
	_desk(v, Vector3(1.98, 0, -1.6))
	# Angolo da garage: scatoloni e gomme impilate
	v._box(Vector3(0.5, 0.36, 0.42), 0.01, "cardboard", Vector3(2.2, 0.18, 0.2), Vector3(0, 12, 0))
	v._box(Vector3(0.4, 0.28, 0.36), 0.01, "cardboard", Vector3(2.18, 0.5, 0.2), Vector3(0, -7, 0))
	v._contact_shadow(Vector3(2.2, 0, 0.2), Vector2(0.8, 0.75), 0.8)
	for i in 3:
		v._mi(MeshFactory.torus(0.2, 0.08, 40, 12), "rubber", Vector3(2.15 - i * 0.015, 0.08 + i * 0.15, 1.15 + i * 0.02))
	v._contact_shadow(Vector3(2.15, 0, 1.15), Vector2(0.8, 0.8), 0.8)
	# Macchia d'olio
	v._contact_shadow(Vector3(0.5, 0.001, 0.95), Vector2(0.7, 0.5), 0.35)
	# Canalina dei cavi lungo la parete
	v._box(Vector3(3.4, 0.05, 0.06), 0.01, "steel_dark", Vector3(-0.7, 0.14, -1.955))
	v._cable(PackedVector3Array([Vector3(1.2, 1.36, -1.95), Vector3(1.04, 1.0, -1.965), Vector3(1.0, 0.4, -1.965), Vector3(0.95, 0.16, -1.95)]), "cable_blue", 0.006)
	for x: float in [-1.45, -0.85, -0.25, 0.35]:
		v._cable(PackedVector3Array([Vector3(x + 0.05, 0.12, -1.94), Vector3(x + 0.05, 0.03, -1.9), Vector3(x + 0.02, 0.012, -1.8), Vector3(x, 0.05, -1.7)]), "cable", 0.006)
	_tube(v, Vector3(-0.6, 2.26, -1.9), 2.2, false, tubes)
	_tube(v, Vector3(1.75, 2.26, -1.9), 1.2, false, tubes)
	return [Vector3(-0.7, 2.0, -1.2), Vector3(1.6, 1.9, -1.1), Vector3(-1.6, 1.9, 0.7)]


static func _hall(v: RoomView3D, root: Node3D, tubes: StandardMaterial3D) -> Array:
	var w := 7.0
	var d := 5.2
	var h := 2.4
	_walls(v, w, d, h, "wall_hall", 1.2)
	# Pavimento flottante: piastrelle su un fondo scuro
	v._box(Vector3(w, 0.02, d), 0.004, "tile_gap", Vector3(0, -0.016, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MeshFactory.rounded_box(Vector3(0.488, 0.02, 0.508), 0.004, 1)
	mm.instance_count = 14 * 10
	for i in 14:
		for k in 10:
			mm.set_instance_transform(i * 10 + k, Transform3D(Basis(), Vector3(-3.25 + i * 0.5, -0.01, -2.34 + k * 0.52)))
	var floor_mi := MultiMeshInstance3D.new()
	floor_mi.multimesh = mm
	floor_mi.material_override = Materials.get_mat("tile")
	root.add_child(floor_mi)
	# Passerella portacavi a parete con i fasci
	v._box(Vector3(w - 0.3, 0.02, 0.26), 0.004, "steel", Vector3(0, 1.62, -2.46))
	for s: float in [-1.0, 1.0]:
		v._box(Vector3(w - 0.3, 0.05, 0.012), 0.003, "steel", Vector3(0, 1.64, -2.46 + s * 0.13))
	var bundle := ["cable_blue", "cable", "cable_white", "cable_blue"]
	for i in 4:
		v._cable(PackedVector3Array([Vector3(-3.2, 1.65, -2.53 + i * 0.045), Vector3(-1.0, 1.655, -2.52 + i * 0.045), Vector3(1.2, 1.65, -2.53 + i * 0.045), Vector3(3.2, 1.655, -2.52 + i * 0.045)]), bundle[i], 0.012)
	# Calate dalla passerella ai posti del fondo
	for x: float in [-2.4, -1.65, -0.9, -0.15, 1.9, 2.65]:
		v._cable(PackedVector3Array([Vector3(x + 0.2, 1.62, -2.4), Vector3(x + 0.22, 1.45, -2.45), Vector3(x + 0.2, 1.1, -2.47), Vector3(x + 0.2, 0.5, -2.47)]), "cable_blue", 0.007)
	# Fila centrale: canalina a pavimento
	v._box(Vector3(3.3, 0.03, 0.1), 0.008, "steel_dark", Vector3(-1.28, 0.015, -0.5))
	# Porta vetrata sulla parete sinistra
	var gx := -w * 0.5 + 0.02
	v._box(Vector3(0.05, 2.05, 1.0), 0.01, "steel_dark", Vector3(gx, 1.025, 1.75))
	v._box(Vector3(0.03, 1.85, 0.82), 0.006, "node_shell", Vector3(gx + 0.02, 0.98, 1.75))
	v._box(Vector3(0.012, 1.0, 0.5), 0.004, "screen_off", Vector3(gx + 0.038, 1.35, 1.75))
	v._box(Vector3(0.03, 0.2, 0.025), 0.008, "steel", Vector3(gx + 0.05, 0.95, 1.43))
	# Postazione di controllo, sedia ed estintore
	_desk(v, Vector3(2.35, 0, 0.55))
	v._chair_at = Vector3(2.25, 0, 1.3)
	v._build_chair()
	v._mi(MeshFactory.bevel_cylinder(0.065, 0.4, 0.03, 28), "book_red", Vector3(3.3, 0.02, -1.1))
	v._mi(MeshFactory.bevel_cylinder(0.025, 0.07, 0.008, 16), "plastic_black", Vector3(3.3, 0.42, -1.1))
	v._contact_shadow(Vector3(3.3, 0, -1.1), Vector2(0.3, 0.3), 0.8)
	_tube(v, Vector3(-2.15, 2.27, -2.5), 2.1, false, tubes)
	_tube(v, Vector3(1.95, 2.27, -2.5), 2.4, false, tubes)
	_tube(v, Vector3(-3.4, 2.27, -0.4), 2.6, true, tubes)
	return [Vector3(-1.5, 2.0, -1.6), Vector3(1.8, 2.0, -1.6), Vector3(-1.5, 2.0, 0.9), Vector3(2.0, 2.0, 1.0)]
