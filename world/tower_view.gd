class_name TowerView
extends HostView
## Vecchio tower color avorio, modulare. Lo stato visivo segue solo lo snapshot della simulazione.

const W := 0.19
const H := 0.43
const D := 0.44
const FOOT := 0.012

var _rotor: Node3D
var _led_power: StandardMaterial3D
var _led_hdd: StandardMaterial3D
var _fine_detail: Array[Node3D] = []
var _rotor_speed := 0.0
var _rotor_target := 0.0
var _on := false
var _load := 0.0
var _hdd_timer := 0.0
var _pulse := 0.0


func height() -> float:
	return H


func _ready() -> void:
	_build()


func _mi(mesh: Mesh, mat_id: String, pos: Vector3, parent: Node3D = null, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Materials.get_mat(mat_id)
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent != null else self).add_child(mi)
	return mi


func _build() -> void:
	var front := D * 0.5
	# Piedini in gomma
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_mi(MeshFactory.bevel_cylinder(0.014, FOOT + 0.002, 0.004, 20), "rubber", Vector3(sx * (W * 0.5 - 0.025), 0.0, sz * (D * 0.5 - 0.035)))
	# Telaio in lamiera verniciata, spigoli smussati
	var chassis_mat := "ivory"
	_mi(MeshFactory.rounded_box(Vector3(W, H - 0.01, D - 0.02), 0.012, 3), chassis_mat, Vector3(0, FOOT + (H - 0.01) * 0.5, -0.01))
	# Pannello frontale superiore (plastica)
	var top_h := 0.215
	var bezel_y0 := H - top_h
	_mi(MeshFactory.rounded_box(Vector3(W + 0.006, top_h, 0.04), 0.012, 3), "ivory", Vector3(0, FOOT + bezel_y0 + top_h * 0.5 - 0.002, front - 0.02))
	# Telaio della griglia inferiore
	var open_w := 0.15
	var low_h := bezel_y0
	var side_w := (W + 0.006 - open_w) * 0.5
	for sx: float in [-1.0, 1.0]:
		_mi(MeshFactory.rounded_box(Vector3(side_w, low_h, 0.04), 0.008, 2), "ivory", Vector3(sx * (open_w + side_w) * 0.5, FOOT + low_h * 0.5, front - 0.02))
	_mi(MeshFactory.rounded_box(Vector3(open_w + 0.01, 0.03, 0.04), 0.008, 2), "ivory", Vector3(0, FOOT + 0.015, front - 0.02))
	_mi(MeshFactory.rounded_box(Vector3(open_w + 0.01, 0.02, 0.04), 0.006, 2), "ivory", Vector3(0, FOOT + low_h - 0.008, front - 0.02))
	# Piastra scura dietro la griglia
	_mi(MeshFactory.rounded_box(Vector3(open_w + 0.004, low_h - 0.04, 0.01), 0.003, 1), "slot_dark", Vector3(0, FOOT + 0.03 + (low_h - 0.05) * 0.5, front - 0.035))
	# Rotore
	var fan_c := Vector3(0, FOOT + 0.03 + (low_h - 0.05) * 0.5, front - 0.026)
	_rotor = Node3D.new()
	_rotor.position = fan_c
	add_child(_rotor)
	_mi(MeshFactory.bevel_cylinder(0.019, 0.012, 0.004, 24), "plastic_dark", Vector3(0, 0, -0.004), _rotor, Vector3(90, 0, 0))
	for i in 7:
		var b := _mi(MeshFactory.fan_blade(0.017, 0.062, 0.002, 0.004), "plastic_black", Vector3.ZERO, _rotor)
		b.rotation.z = TAU * float(i) / 7.0
	# Griglia: anelli concentrici e razze
	var grille := Node3D.new()
	grille.position = fan_c + Vector3(0, 0, 0.014)
	add_child(grille)
	for r: float in [0.022, 0.038, 0.054, 0.068]:
		var ring := _mi(MeshFactory.torus(r, 0.0022, 48, 6), "ivory_dark", Vector3.ZERO, grille, Vector3(90, 0, 0))
		if r < 0.03 or r > 0.06:
			_fine_detail.append(ring)
	for a: float in [0.0, 90.0]:
		var spoke := _mi(MeshFactory.rounded_box(Vector3(0.14, 0.004, 0.004), 0.0018, 2), "ivory_dark", Vector3.ZERO, grille)
		spoke.rotation_degrees.z = a
	# Alloggiamenti unità (5,25") con tasto di espulsione
	var fz := front + 0.001
	for i in 2:
		var y := FOOT + H - 0.045 - float(i) * 0.05
		_mi(MeshFactory.rounded_box(Vector3(0.158, 0.04, 0.008), 0.004, 2), "ivory_dark", Vector3(0, y, fz))
		_mi(MeshFactory.rounded_box(Vector3(0.12, 0.004, 0.004), 0.0015, 1), "slot_dark", Vector3(-0.012, y + 0.004, fz + 0.004))
		_mi(MeshFactory.rounded_box(Vector3(0.018, 0.007, 0.006), 0.002, 1), "ivory", Vector3(0.058, y - 0.01, fz + 0.004))
	# Unità floppy 3,5"
	var fy := FOOT + H - 0.15
	_mi(MeshFactory.rounded_box(Vector3(0.1, 0.026, 0.008), 0.004, 2), "ivory_dark", Vector3(-0.02, fy, fz))
	_mi(MeshFactory.rounded_box(Vector3(0.07, 0.003, 0.004), 0.0012, 1), "slot_dark", Vector3(-0.026, fy + 0.003, fz + 0.004))
	_mi(MeshFactory.rounded_box(Vector3(0.012, 0.006, 0.005), 0.002, 1), "ivory", Vector3(0.018, fy - 0.006, fz + 0.004))
	# Pulsante incassato e LED
	var py := FOOT + H - 0.19
	_mi(MeshFactory.torus(0.0135, 0.0025, 32, 6), "slot_dark", Vector3(-0.035, py, fz), null, Vector3(90, 0, 0))
	_mi(MeshFactory.bevel_cylinder(0.011, 0.008, 0.003, 24), "ivory_dark", Vector3(-0.035, py, fz - 0.004), null, Vector3(90, 0, 0))
	_led_power = Materials.led(Color(0.35, 1.0, 0.55))
	_led_hdd = Materials.led(Color(1.0, 0.68, 0.2))
	var lp := _mi(MeshFactory.bevel_cylinder(0.0045, 0.005, 0.002, 16), "ivory", Vector3(0.02, py + 0.006, fz - 0.001), null, Vector3(90, 0, 0))
	lp.material_override = _led_power
	var lh := _mi(MeshFactory.bevel_cylinder(0.0045, 0.005, 0.002, 16), "ivory", Vector3(0.04, py + 0.006, fz - 0.001), null, Vector3(90, 0, 0))
	lh.material_override = _led_hdd
	# Targhetta metallica senza marchio
	_mi(MeshFactory.rounded_box(Vector3(0.036, 0.01, 0.003), 0.002, 1), "steel", Vector3(0.045, py - 0.012, fz + 0.001))
	# Feritoie sul fianco visibile (+X)
	for row in 7:
		for col in 2:
			var slot := _mi(MeshFactory.rounded_box(Vector3(0.004, 0.009, 0.085), 0.0035, 2), "slot_dark",
				Vector3(W * 0.5 + 0.0002, FOOT + H - 0.07 - row * 0.02, -0.06 + col * 0.11))
			if row % 2 == 1:
				_fine_detail.append(slot)
	# Bordo del pannello laterale
	_mi(MeshFactory.rounded_box(Vector3(0.003, H - 0.05, 0.004), 0.0015, 1), "ivory_dark", Vector3(W * 0.5 + 0.0005, FOOT + H * 0.5, front - 0.045))
	# Ombra di contatto
	var shadow := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(W + 0.16, D + 0.16)
	shadow.mesh = q
	shadow.material_override = Materials.get_mat("contact_shadow")
	shadow.rotation_degrees.x = -90
	shadow.position.y = 0.002
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	make_body(Vector3(W + 0.06, H + 0.06, D + 0.06), Vector3(0, H * 0.5, 0))


## Applica lo stato simulato: acceso, carico 0..1, profilo Eco.
func apply_state(on: bool, load: float, eco: bool) -> void:
	if on and not _on:
		_pulse = 1.0
	_on = on
	_load = load
	if not on:
		_rotor_target = 0.0
	else:
		_rotor_target = (16.0 + 46.0 * load) * (0.5 if eco else 1.0)


func set_detail(high: bool) -> void:
	for n in _fine_detail:
		n.visible = high


func _process(delta: float) -> void:
	_rotor_speed = lerpf(_rotor_speed, _rotor_target, clampf(delta * (0.8 if _rotor_target > _rotor_speed else 0.5), 0.0, 1.0))
	if _rotor_speed < 0.05 and _rotor_target == 0.0:
		_rotor_speed = 0.0
	_rotor.rotation.z -= _rotor_speed * delta
	if _on:
		_pulse = maxf(0.0, _pulse - delta * 1.6)
		_led_power.emission_energy_multiplier = 2.2 + _pulse * 7.0
		_hdd_timer -= delta
		if _hdd_timer <= 0.0:
			var busy := randf() < 0.25 + _load * 0.6
			_led_hdd.emission_energy_multiplier = 2.5 if busy else 0.0
			_hdd_timer = randf_range(0.05, 0.25)
	else:
		_led_power.emission_energy_multiplier = 0.0
		_led_hdd.emission_energy_multiplier = 0.0
