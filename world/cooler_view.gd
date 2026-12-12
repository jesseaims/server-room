class_name CoolerView
extends HostView
## Ventola a piantana o climatizzatore a colonna, sempre accesi quando c'è corrente.

var kind := "fan"
var _rotor: Node3D
var _led: StandardMaterial3D
var _on := true
var _speed := 0.0


func height() -> float:
	return 0.92 if kind == "ac" else 0.78


func _ready() -> void:
	_led = Materials.led(Color(0.45, 0.85, 1.0))
	if kind == "ac":
		_build_ac()
	else:
		_build_fan()


func _build_ac() -> void:
	part(MeshFactory.rounded_box(Vector3(0.36, 0.86, 0.34), 0.03, 3), "window_frame", Vector3(0, 0.47, 0))
	part(MeshFactory.rounded_box(Vector3(0.36, 0.04, 0.34), 0.012, 2), "plastic_dark", Vector3(0, 0.03, 0))
	for i in 9:
		part(MeshFactory.rounded_box(Vector3(0.29, 0.008, 0.012), 0.003, 1), "ivory_dark", Vector3(0, 0.2 + i * 0.028, 0.168))
	part(MeshFactory.rounded_box(Vector3(0.29, 0.12, 0.012), 0.006, 2), "slot_dark", Vector3(0, 0.7, 0.166))
	for i in 4:
		part(MeshFactory.rounded_box(Vector3(0.27, 0.01, 0.02), 0.004, 1), "ivory", Vector3(0, 0.66 + i * 0.027, 0.17), null, Vector3(-28, 0, 0))
	part(MeshFactory.rounded_box(Vector3(0.1, 0.012, 0.006), 0.003, 1), _led, Vector3(0, 0.82, 0.17))
	floor_shadow(Vector2(0.52, 0.5))
	make_body(Vector3(0.4, 0.92, 0.38), Vector3(0, 0.46, 0))


func _build_fan() -> void:
	part(MeshFactory.bevel_cylinder(0.14, 0.025, 0.008, 32), "steel_dark", Vector3(0, 0.002, 0))
	part(MeshFactory.bevel_cylinder(0.013, 0.56, 0.003, 16), "steel", Vector3(0, 0.02, 0))
	part(MeshFactory.bevel_cylinder(0.045, 0.1, 0.015, 24), "plastic_dark", Vector3(0, 0.6, -0.05), null, Vector3(90, 0, 0))
	_rotor = Node3D.new()
	_rotor.position = Vector3(0, 0.6, 0.06)
	add_child(_rotor)
	for i in 4:
		var b := part(MeshFactory.fan_blade(0.03, 0.14, 0.003, 0.02), "ceramic_teal", Vector3.ZERO, _rotor)
		b.rotation.z = TAU * float(i) / 4.0
	for r: float in [0.05, 0.1, 0.16]:
		part(MeshFactory.torus(r, 0.003, 40, 6), "steel", Vector3(0, 0.6, 0.09), null, Vector3(90, 0, 0))
	for a: float in [0.0, 45.0, 90.0, 135.0]:
		part(MeshFactory.rounded_box(Vector3(0.32, 0.004, 0.004), 0.0015, 1), "steel", Vector3(0, 0.6, 0.09), null, Vector3(0, 0, a))
	part(MeshFactory.bevel_cylinder(0.008, 0.005, 0.002, 12), _led, Vector3(0, 0.3, 0.012), null, Vector3(90, 0, 0))
	floor_shadow(Vector2(0.36, 0.36))
	make_body(Vector3(0.34, 0.8, 0.3), Vector3(0, 0.4, 0))


func apply_state(is_on: bool, _cpu: float, _eco: bool) -> void:
	_on = is_on
	_led.emission_energy_multiplier = 2.0 if is_on else 0.0


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 14.0 if _on else 0.0, delta * 12.0)
	if _rotor != null:
		_rotor.rotation.z -= _speed * delta
