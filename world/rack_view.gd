class_name RackView
extends HostView
## Rack aperto da 12U: montanti, fianchi e base. I nodi ci si appoggiano con le loro unità.

const W := 0.6
const D := 0.78
const BASE := 0.07


func height() -> float:
	return BASE + 12.0 * MachineView.UNIT + 0.05


func _ready() -> void:
	var h := height()
	part(MeshFactory.rounded_box(Vector3(W, 0.05, D), 0.008, 2), "rack_steel", Vector3(0, 0.04, 0))
	part(MeshFactory.rounded_box(Vector3(W, 0.03, D), 0.008, 2), "rack_steel", Vector3(0, h - 0.015, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			part(MeshFactory.rounded_box(Vector3(0.036, h - 0.03, 0.036), 0.006, 2), "rack_steel", Vector3(sx * (W * 0.5 - 0.018), h * 0.5, sz * (D * 0.5 - 0.018)))
		part(MeshFactory.rounded_box(Vector3(0.006, h - 0.1, D - 0.08), 0.002, 1), "rack_side", Vector3(sx * (W * 0.5 - 0.02), h * 0.5, 0))
	part(MeshFactory.rounded_box(Vector3(W - 0.06, h - 0.1, 0.006), 0.002, 1), "slot_dark", Vector3(0, h * 0.5, -D * 0.5 + 0.03))
	for i in 13:
		part(MeshFactory.rounded_box(Vector3(0.022, 0.003, 0.004), 0.001, 1), "steel", Vector3(-W * 0.5 + 0.018, BASE + i * MachineView.UNIT, D * 0.5))
	floor_shadow(Vector2(W + 0.2, D + 0.2))
	make_body(Vector3(W, h, D - 0.06), Vector3(0, h * 0.5, -0.03))
