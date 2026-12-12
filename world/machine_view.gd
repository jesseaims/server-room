class_name MachineView
extends HostView
## Mini PC da appoggio e nodi da rack (2U, 3U, 4U). L'origine di un nodo è la base della sua prima unità.

const UNIT := 0.06
const NODE_W := 0.5
const NODE_D := 0.66

var model: String = "mini_pc"
var units := 0
var _led_on: StandardMaterial3D
var _led_busy: StandardMaterial3D
var _fans: Array[Node3D] = []
var _fine: Array[Node3D] = []
var _on := false
var _load := 0.0
var _speed := 0.0
var _want := 0.0
var _timer := 0.0


static func create(model_id: String, u: int) -> MachineView:
	var v := MachineView.new()
	v.model = model_id
	v.units = u
	return v


func height() -> float:
	return 0.27 if units == 0 else UNIT * units


func beacon_pos() -> Vector3:
	return Vector3(0, height() + 0.09, 0) if units == 0 else Vector3(NODE_W * 0.5 - 0.05, height() * 0.5, NODE_D * 0.5 + 0.05)


func _ready() -> void:
	_led_on = Materials.led(Color(0.35, 1.0, 0.55))
	_led_busy = Materials.led(Color(0.35, 0.75, 1.0))
	if units == 0:
		_build_mini()
	else:
		_build_node()


func _led(m: StandardMaterial3D, pos: Vector3, r: float = 0.006) -> void:
	part(MeshFactory.bevel_cylinder(r, 0.005, 0.002, 12), m, pos, null, Vector3(90, 0, 0))


func _build_mini() -> void:
	# Supporto in acciaio piegato e due moduli compatti sovrapposti.
	part(MeshFactory.rounded_box(Vector3(0.3, 0.012, 0.28), 0.005, 2), "steel_dark", Vector3(0, 0.012, 0))
	for sx: float in [-1.0, 1.0]:
		part(MeshFactory.rounded_box(Vector3(0.012, 0.24, 0.24), 0.004, 2), "steel_dark", Vector3(sx * 0.144, 0.13, 0))
	part(MeshFactory.rounded_box(Vector3(0.26, 0.085, 0.25), 0.02, 3), "plastic_dark", Vector3(0, 0.072, 0))
	part(MeshFactory.rounded_box(Vector3(0.26, 0.085, 0.25), 0.02, 3), "node_shell", Vector3(0, 0.18, 0))
	for i in 9:
		_fine.append(part(MeshFactory.rounded_box(Vector3(0.012, 0.004, 0.15), 0.0018, 1), "slot_dark", Vector3(-0.08 + i * 0.02, 0.2225, 0)))
	for y: float in [0.072, 0.18]:
		part(MeshFactory.rounded_box(Vector3(0.05, 0.012, 0.006), 0.002, 1), "slot_dark", Vector3(-0.07, y, 0.125))
		_led(_led_on, Vector3(0.085, y, 0.126))
		_led(_led_busy, Vector3(0.062, y, 0.126))
	floor_shadow(Vector2(0.46, 0.44))
	make_body(Vector3(0.36, 0.32, 0.34), Vector3(0, 0.15, 0))


func _build_node() -> void:
	var h := height() - 0.006
	var cy := height() * 0.5
	var fz := NODE_D * 0.5
	part(MeshFactory.rounded_box(Vector3(NODE_W - 0.02, h, NODE_D), 0.005, 2), "steel_dark", Vector3(0, cy, -0.01))
	part(MeshFactory.rounded_box(Vector3(NODE_W, h, 0.018), 0.005, 2), "node_shell", Vector3(0, cy, fz))
	for sx: float in [-1.0, 1.0]:
		part(MeshFactory.rounded_box(Vector3(0.012, h * 0.6, 0.022), 0.005, 2), "steel", Vector3(sx * (NODE_W * 0.5 - 0.014), cy, fz + 0.016))
	var z := fz + 0.01
	match model:
		"node_archive":
			# Dodici cassetti per i dischi: il nodo archivio si riconosce dalla griglia.
			for row in 3:
				for col in 4:
					part(MeshFactory.rounded_box(Vector3(0.088, 0.044, 0.008), 0.004, 2), "plastic_dark", Vector3(-0.165 + col * 0.094, 0.034 + row * 0.055, z))
					part(MeshFactory.rounded_box(Vector3(0.02, 0.028, 0.006), 0.003, 1), "steel", Vector3(-0.192 + col * 0.094, 0.034 + row * 0.055, z + 0.005))
		"node_compute":
			# Tre ventole frontali e un filo di rame: il nodo calcolo scalda e si vede.
			for i in 3:
				_fan(Vector3(-0.15 + i * 0.125, cy, z), 0.05)
			part(MeshFactory.rounded_box(Vector3(0.40, 0.012, 0.006), 0.003, 1), "accent_copper", Vector3(-0.025, h - 0.014, z))
		_:
			for row in 2:
				for col in 12:
					part(MeshFactory.rounded_box(Vector3(0.022, 0.028, 0.005), 0.002, 1), "slot_dark", Vector3(-0.2 + col * 0.029, 0.036 + row * 0.046, z - 0.001))
	for i in 2:
		_led(_led_on if i == 0 else _led_busy, Vector3(0.195, cy + 0.014 - i * 0.028, z + 0.001))
	make_body(Vector3(NODE_W, height(), NODE_D + 0.08), Vector3(0, cy, 0.04))


func _fan(pos: Vector3, r: float) -> void:
	part(MeshFactory.bevel_cylinder(r, 0.006, 0.002, 28), "slot_dark", pos + Vector3(0, 0, -0.005), null, Vector3(90, 0, 0))
	var rotor := Node3D.new()
	rotor.position = pos + Vector3(0, 0, 0.005)
	add_child(rotor)
	for i in 5:
		var b := part(MeshFactory.fan_blade(0.012, r - 0.006, 0.002, 0.004), "plastic_dark", Vector3.ZERO, rotor)
		b.rotation.z = TAU * float(i) / 5.0
	part(MeshFactory.torus(r, 0.003, 32, 6), "steel", pos + Vector3(0, 0, 0.01), null, Vector3(90, 0, 0))
	_fans.append(rotor)


func apply_state(is_on: bool, cpu: float, eco: bool) -> void:
	_on = is_on
	_load = cpu
	_want = (10.0 + 36.0 * cpu) * (0.5 if eco else 1.0) if is_on else 0.0
	_led_on.emission_energy_multiplier = 2.2 if is_on else 0.0


func set_detail(high: bool) -> void:
	for n in _fine:
		n.visible = high


func _process(delta: float) -> void:
	_speed = move_toward(_speed, _want, delta * 18.0)
	for f in _fans:
		f.rotation.z -= _speed * delta
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(0.06, 0.24)
		_led_busy.emission_energy_multiplier = 2.4 if _on and randf() < 0.12 + _load * 0.75 else 0.0
