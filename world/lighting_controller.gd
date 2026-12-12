class_name LightingController
extends Node3D
## Luce del tramonto, riempimenti, ambiente e profili Qualità/Efficienza.

var sun: DirectionalLight3D
var bounce: OmniLight3D
var env: Environment
var world_env: WorldEnvironment
var _blackout := false
var _fill: DirectionalLight3D
var _site := "camera"
var _tubes: Array[OmniLight3D] = []
var _tube_mat: StandardMaterial3D


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://world/shaders/backdrop_sky.gdshader")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.54, 0.66)
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.04
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	# Sole basso e caldo che entra dalla finestra sulla parete di fondo
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.63, 0.38)
	sun.light_energy = 3.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.light_angular_distance = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	var dir := Vector3(0.42, -0.62, 1.0).normalized()
	sun.look_at_from_position(Vector3(0, 3, -3), Vector3(0, 3, -3) + dir, Vector3.UP)
	# Riempimento caldo di rimbalzo vicino alla finestra
	bounce = OmniLight3D.new()
	bounce.light_color = Color(1.0, 0.72, 0.52)
	bounce.light_energy = 0.7
	bounce.omni_range = 3.6
	bounce.omni_attenuation = 1.4
	bounce.position = Vector3(-1.0, 1.4, -0.9)
	add_child(bounce)
	# Luce fredda di cielo dal lato aperto della stanza
	_fill = DirectionalLight3D.new()
	_fill.light_color = Color(0.55, 0.65, 1.0)
	_fill.light_energy = 0.28
	_fill.shadow_enabled = false
	add_child(_fill)
	_fill.look_at_from_position(Vector3(3, 4, 4), Vector3.ZERO, Vector3.UP)
	apply_quality(str(Settings.get_value("quality")))


func apply_quality(profile: String) -> void:
	var vp := get_viewport()
	if profile == "efficiency":
		sun.shadow_blur = 0.6
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		env.glow_enabled = false
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.75
	else:
		sun.shadow_blur = 1.6
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		env.glow_enabled = true
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0


## Tramonto in camera; dal garage in poi luce lineare dall'alto, fredda e uniforme.
func set_site(site: String, lamps: Array, tube_mat: StandardMaterial3D) -> void:
	_site = site
	_tube_mat = tube_mat
	for t in _tubes:
		t.queue_free()
	_tubes.clear()
	var home := site == "camera"
	var dir := Vector3(0.42, -0.62, 1.0) if home else Vector3(-0.42, -1.0, -0.3)
	sun.look_at_from_position(Vector3(0, 3, -3), Vector3(0, 3, -3) + dir.normalized(), Vector3.UP)
	sun.light_color = Color(1.0, 0.63, 0.38) if home else Color(0.94, 0.96, 1.0)
	env.ambient_light_color = Color(0.50, 0.54, 0.66) if home else Color(0.55, 0.60, 0.68)
	_fill.light_energy = 0.28 if home else 0.35
	for p: Vector3 in lamps:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color(0.86, 0.94, 1.0)
		l.omni_range = 3.4
		l.omni_attenuation = 1.3
		add_child(l)
		_tubes.append(l)
	set_blackout(_blackout)


func set_blackout(on: bool) -> void:
	_blackout = on
	if _site == "camera":
		# Resta la luce esterna: il rimbalzo interno si attenua leggermente.
		sun.light_energy = 3.2
		env.ambient_light_energy = 0.62
		bounce.light_energy = 0.45 if on else 0.7
		return
	bounce.light_energy = 0.0
	sun.light_energy = 0.35 if on else 1.15
	env.ambient_light_energy = 0.4 if on else 0.6
	for t in _tubes:
		t.light_energy = 0.0 if on else 0.55
	if _tube_mat != null:
		_tube_mat.emission_energy_multiplier = 0.0 if on else 2.2
