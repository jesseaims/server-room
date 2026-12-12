class_name HostView
extends Node3D
## Base visiva di una macchina: identità, area cliccabile e spia di servizio. Lo stato viene solo dallo snapshot.

const PICK_LAYER := 2
const OK := 0
const WORKING := 1
const FAULT := 2

var host_id: String = ""
var _body: StaticBody3D
var _beacon: MeshInstance3D
var _beacon_mat: StandardMaterial3D
var _alarm := OK


## Altezza utile per etichette e selezione.
func height() -> float:
	return 0.4


func apply_state(_is_on: bool, _cpu: float, _eco: bool) -> void:
	pass


func set_detail(_high: bool) -> void:
	pass


func set_host(id: String) -> void:
	host_id = id
	if _body != null:
		_body.set_meta("pick_id", id)


func part(mesh: Mesh, mat: Variant, pos: Vector3, parent: Node3D = null, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Materials.get_mat(mat) if typeof(mat) == TYPE_STRING else mat
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent != null else self).add_child(mi)
	return mi


func make_body(size: Vector3, pos: Vector3) -> void:
	_body = StaticBody3D.new()
	_body.collision_layer = PICK_LAYER
	_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	_body.add_child(cs)
	_body.set_meta("pick_id", host_id)
	add_child(_body)


func floor_shadow(size: Vector2) -> void:
	var q := QuadMesh.new()
	q.size = size
	var mi := part(q, "contact_shadow", Vector3(0, 0.002, 0), null, Vector3(-90, 0, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Rombo sopra la macchina: ambra durante un lavoro, rosso se è guasta o fermata dal calore.
func set_alarm(kind: int) -> void:
	if kind == _alarm:
		return
	_alarm = kind
	if _beacon == null:
		_beacon_mat = Materials.led(Color(1, 1, 1))
		_beacon = part(MeshFactory.rounded_box(Vector3(0.055, 0.055, 0.055), 0.008, 2), _beacon_mat, beacon_pos(), null, Vector3(45, 0, 35))
		_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon.visible = kind != OK
	var col := Color(1.0, 0.68, 0.2) if kind == WORKING else Color(1.0, 0.25, 0.22)
	_beacon_mat.albedo_color = col.darkened(0.4)
	_beacon_mat.emission = col
	_beacon_mat.emission_energy_multiplier = 1.6


func beacon_pos() -> Vector3:
	return Vector3(0, height() + 0.09, 0)
