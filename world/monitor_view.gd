class_name MonitorView
extends Node3D
## Monitor 4:3 con schermo reale (SubViewport): nero, avvio, poi grafico del carico.

var _viewport: SubViewport
var _screen_ctrl: MonitorScreen
var _screen_mat: StandardMaterial3D
var _light: OmniLight3D
var _on := false
var _brightness := 0.0


func _ready() -> void:
	_build()


func _mi(mesh: Mesh, mat_id: String, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Materials.get_mat(mat_id)
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	return mi


func _build() -> void:
	# Base e collo
	_mi(MeshFactory.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0.0), Vector2(0.105, 0.006), Vector2(0.095, 0.014), Vector2(0.03, 0.02), Vector2(0, 0.021)]), 40), "ivory", Vector3.ZERO)
	_mi(MeshFactory.rounded_box(Vector3(0.05, 0.12, 0.03), 0.01, 2), "ivory_dark", Vector3(0, 0.07, -0.01))
	# Scocca
	var sw := 0.40
	var sh := 0.32
	var cy := 0.12 + sh * 0.5
	_mi(MeshFactory.rounded_box(Vector3(sw, sh, 0.05), 0.018, 3), "ivory", Vector3(0, cy, 0))
	_mi(MeshFactory.rounded_box(Vector3(sw - 0.08, sh - 0.08, 0.1), 0.03, 3), "ivory_dark", Vector3(0, cy, -0.05))
	# Cornice interna scura
	_mi(MeshFactory.rounded_box(Vector3(sw - 0.04, sh - 0.05, 0.006), 0.006, 2), "plastic_dark", Vector3(0, cy + 0.008, 0.024))
	# Pulsante e LED
	var led := Materials.led(Color(0.4, 1.0, 0.6))
	var l := _mi(MeshFactory.bevel_cylinder(0.004, 0.004, 0.0015, 12), "ivory", Vector3(0.165, 0.135, 0.025), Vector3(90, 0, 0))
	l.material_override = led
	set_meta("led", led)
	# Schermo con contenuto reale
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(320, 240)
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.disable_3d = true
	add_child(_viewport)
	_screen_ctrl = MonitorScreen.new()
	_screen_ctrl.size = Vector2(320, 240)
	_viewport.add_child(_screen_ctrl)
	var quad := QuadMesh.new()
	quad.size = Vector2(sw - 0.06, (sw - 0.06) * 0.75)
	var screen := MeshInstance3D.new()
	screen.mesh = quad
	screen.position = Vector3(0, cy + 0.008, 0.028)
	_screen_mat = StandardMaterial3D.new()
	_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen_mat.albedo_texture = _viewport.get_texture()
	_screen_mat.albedo_color = Color(0.02, 0.025, 0.03)
	screen.material_override = _screen_mat
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	# Riempimento freddo del monitor (unica luce mobile del dispositivo)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.55, 0.75, 1.0)
	_light.omni_range = 1.6
	_light.light_energy = 0.0
	_light.position = Vector3(0, cy, 0.25)
	_light.shadow_enabled = false
	add_child(_light)


## mode: "off", "boot", "graph"
func apply_state(on: bool, mode: String, load_history: Array, label: String) -> void:
	_on = on
	_screen_ctrl.mode = mode if on else "off"
	_screen_ctrl.history = load_history
	_screen_ctrl.label = label
	_screen_ctrl.queue_redraw()


func _process(delta: float) -> void:
	_brightness = move_toward(_brightness, 1.0 if _on else 0.0, delta * (1.5 if _on else 6.0))
	var b := 0.03 + 0.97 * _brightness
	_screen_mat.albedo_color = Color(b, b, b)
	_light.light_energy = 0.9 * _brightness
	var led: StandardMaterial3D = get_meta("led")
	led.emission_energy_multiplier = 2.0 if _on else 0.0
