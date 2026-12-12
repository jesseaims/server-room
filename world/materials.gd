class_name Materials
extends RefCounted
## Materiali PBR condivisi. Le texture sono generate (rumore) e quindi originali.

static var _lib: Dictionary = {}


static func get_mat(id: String) -> Material:
	if _lib.has(id):
		return _lib[id]
	var m := _build(id)
	_lib[id] = m
	return m


static func _std(albedo: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metal
	return m


static func _noise_tex(freq: float, seed_v: int, stretch: Vector2, ramp: Gradient, w: int = 256, h: int = 256) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.fractal_octaves = 4
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var t := NoiseTexture2D.new()
	t.width = int(w * stretch.x)
	t.height = int(h * stretch.y)
	t.noise = n
	t.seamless = true
	t.color_ramp = ramp
	t.generate_mipmaps = true
	return t


static func _grad(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


static func _build(id: String) -> Material:
	match id:
		"wood":
			var m := _std(Color.WHITE, 0.55)
			var n := FastNoiseLite.new()
			n.seed = 3
			n.frequency = 0.02
			n.fractal_octaves = 3
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			var t := NoiseTexture2D.new()
			t.width = 64
			t.height = 512
			t.noise = n
			t.seamless = true
			t.color_ramp = _grad(Color(0.42, 0.25, 0.14), Color(0.66, 0.44, 0.26))
			m.albedo_texture = t
			m.uv1_scale = Vector3(0.6, 1.6, 1)
			var rt := NoiseTexture2D.new()
			rt.width = 64
			rt.height = 512
			rt.noise = n
			rt.seamless = true
			rt.color_ramp = _grad(Color(0.45, 0.45, 0.45), Color(0.65, 0.65, 0.65))
			m.roughness_texture = rt
			m.roughness = 1.0
			return m
		"wood_dark":
			var m := get_mat("wood").duplicate() as StandardMaterial3D
			m.albedo_color = Color(0.62, 0.55, 0.5)
			return m
		"ivory":
			var m := _std(Color(0.86, 0.82, 0.71), 0.62)
			return m
		"ivory_dark":
			return _std(Color(0.74, 0.70, 0.60), 0.66)
		"plastic_dark":
			return _std(Color(0.07, 0.075, 0.085), 0.45)
		"plastic_black":
			return _std(Color(0.035, 0.037, 0.04), 0.55)
		"slot_dark":
			return _std(Color(0.02, 0.02, 0.022), 0.9)
		"steel":
			return _std(Color(0.72, 0.73, 0.75), 0.32, 0.9)
		"steel_dark":
			return _std(Color(0.35, 0.36, 0.38), 0.4, 0.85)
		"node_shell":
			return _std(Color(0.24, 0.27, 0.32), 0.42, 0.55)
		"rack_steel":
			return _std(Color(0.16, 0.18, 0.21), 0.45, 0.6)
		"rack_side":
			return _std(Color(0.20, 0.23, 0.27), 0.5, 0.4)
		"accent_copper":
			return _std(Color(0.80, 0.45, 0.26), 0.35, 0.8)
		"concrete":
			var m := _std(Color.WHITE, 0.9)
			m.albedo_texture = _noise_tex(0.018, 31, Vector2(1, 1), _grad(Color(0.40, 0.41, 0.43), Color(0.50, 0.50, 0.51)))
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.45, 0.45, 0.45)
			return m
		"shutter":
			return _std(Color(0.48, 0.52, 0.55), 0.5, 0.35)
		"wall_garage":
			return _std(Color(0.50, 0.53, 0.53), 0.95)
		"wall_hall":
			return _std(Color(0.46, 0.50, 0.54), 0.95)
		"wall_band":
			return _std(Color(0.18, 0.36, 0.42), 0.8)
		"tile":
			return _std(Color(0.30, 0.335, 0.375), 0.6)
		"tile_gap":
			return _std(Color(0.13, 0.15, 0.18), 0.8)
		"hazard":
			return _std(Color(0.86, 0.66, 0.20), 0.7)
		"cardboard":
			return _std(Color(0.62, 0.47, 0.31), 0.95)
		"rubber":
			return _std(Color(0.03, 0.03, 0.032), 0.95)
		"cable":
			return _std(Color(0.06, 0.06, 0.065), 0.7)
		"cable_grey":
			return _std(Color(0.55, 0.56, 0.58), 0.6)
		"cable_blue":
			return _std(Color(0.12, 0.3, 0.55), 0.55)
		"cable_white":
			return _std(Color(0.86, 0.86, 0.84), 0.6)
		"wall":
			var m := _std(Color.WHITE, 0.95)
			m.albedo_texture = _noise_tex(0.04, 9, Vector2(1, 1), _grad(Color(0.76, 0.69, 0.61), Color(0.82, 0.75, 0.67)))
			m.uv1_scale = Vector3(0.6, 0.6, 1)
			return m
		"wall_outer":
			return _std(Color(0.30, 0.31, 0.38), 0.95)
		"baseboard":
			return _std(Color(0.92, 0.9, 0.86), 0.5)
		"floor":
			var sh := ShaderMaterial.new()
			sh.shader = load("res://world/shaders/floor.gdshader")
			return sh
		"slab":
			return _std(Color(0.16, 0.18, 0.24), 0.8)
		"fabric_teal":
			return _std(Color(0.12, 0.25, 0.30), 1.0)
		"fabric_rug":
			var m := _std(Color.WHITE, 1.0)
			m.albedo_texture = _noise_tex(0.08, 21, Vector2(1, 1), _grad(Color(0.50, 0.24, 0.20), Color(0.60, 0.32, 0.24)), 128, 128)
			return m
		"fabric_duvet":
			return _std(Color(0.30, 0.38, 0.56), 1.0)
		"fabric_white":
			return _std(Color(0.90, 0.89, 0.86), 1.0)
		"mat_antistatic":
			return _std(Color(0.26, 0.33, 0.40), 0.85)
		"ceramic":
			return _std(Color(0.93, 0.92, 0.88), 0.18)
		"ceramic_teal":
			return _std(Color(0.18, 0.52, 0.55), 0.22)
		"terracotta":
			return _std(Color(0.66, 0.34, 0.22), 0.85)
		"soil":
			return _std(Color(0.16, 0.11, 0.08), 1.0)
		"leaf":
			var m := _std(Color(0.22, 0.45, 0.20), 0.55)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			return m
		"leaf_light":
			var m := _std(Color(0.34, 0.56, 0.26), 0.55)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			return m
		"glass":
			var m := _std(Color(0.7, 0.8, 0.9, 0.12), 0.05)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic_specular = 0.8
			return m
		"window_frame":
			return _std(Color(0.93, 0.92, 0.89), 0.4)
		"screen_off":
			return _std(Color(0.02, 0.025, 0.03), 0.15)
		"paper":
			return _std(Color(0.95, 0.93, 0.88), 0.9)
		"book_red":
			return _std(Color(0.55, 0.16, 0.14), 0.7)
		"book_blue":
			return _std(Color(0.16, 0.26, 0.45), 0.7)
		"book_yellow":
			return _std(Color(0.80, 0.62, 0.22), 0.7)
		"book_green":
			return _std(Color(0.20, 0.40, 0.30), 0.7)
		"sign_board":
			return _std(Color(0.09, 0.11, 0.14), 0.5)
		"sky":
			var sh := ShaderMaterial.new()
			sh.shader = load("res://world/shaders/window_sky.gdshader")
			return sh
		"contact_shadow":
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var g := Gradient.new()
			g.set_color(0, Color(0, 0, 0, 0.55))
			g.set_color(1, Color(0, 0, 0, 0.0))
			var gt := GradientTexture2D.new()
			gt.gradient = g
			gt.fill = GradientTexture2D.FILL_RADIAL
			gt.fill_from = Vector2(0.5, 0.5)
			gt.fill_to = Vector2(1.0, 0.5)
			gt.width = 64
			gt.height = 64
			m.albedo_texture = gt
			m.albedo_color = Color(1, 1, 1, 0.7)
			return m
		"ring":
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.38, 0.87, 0.75)
			return m
		"ghost":
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.38, 0.87, 0.75, 0.28)
			return m
		"ghost_dim":
			var m := get_mat("ghost").duplicate() as StandardMaterial3D
			m.albedo_color = Color(0.45, 0.62, 0.75, 0.16)
			return m
	push_warning("materiale sconosciuto: %s" % id)
	return _std(Color.MAGENTA, 0.5)


## Materiale emissivo per LED (istanza per dispositivo, nessuna luce dedicata).
static func led(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.6)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.0
	m.roughness = 0.3
	return m
