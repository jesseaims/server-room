class_name MeshFactory
extends RefCounted
## Mesh procedurali con smussi e normali corrette: box arrotondati, solidi di rotazione, tubi su curva.
## Fronte dei triangoli in senso orario (convenzione Godot), verificato rispetto alla normale.

static var _cache: Dictionary = {}


static func _commit(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	# Orienta ogni triangolo secondo la normale media dei suoi vertici.
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]
		var b := verts[idx[t + 1]]
		var c := verts[idx[t + 2]]
		var n := normals[idx[t]] + normals[idx[t + 1]] + normals[idx[t + 2]]
		if (b - a).cross(c - a).dot(n) > 0.0:
			var tmp := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = tmp
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Campioni lungo un asse di semilarghezza h con raggio r: estremità ad angolo uniforme.
static func _axis_samples(h: float, r: float, seg: int, inner: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var core := maxf(0.0, h - r)
	for i in range(seg, 0, -1):
		var th := (PI / 4.0) * float(i) / float(seg)
		out.append(-core - r * tan(th))
	for i in range(inner + 1):
		out.append(-core + 2.0 * core * float(i) / float(inner))
	for i in range(1, seg + 1):
		var th := (PI / 4.0) * float(i) / float(seg)
		out.append(core + r * tan(th))
	return out


## Box con spigoli arrotondati di raggio r. uv_scale: metri per unità di UV.
static func rounded_box(size: Vector3, radius: float, seg: int = 3, uv_scale: float = 1.0) -> ArrayMesh:
	var key := "rb_%s_%.4f_%d_%.3f" % [str(size), radius, seg, uv_scale]
	if _cache.has(key):
		return _cache[key]
	var h := size * 0.5
	var r := minf(radius, minf(h.x, minf(h.y, h.z)) * 0.999)
	var core := Vector3(maxf(0.0, h.x - r), maxf(0.0, h.y - r), maxf(0.0, h.z - r))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var sx := _axis_samples(h.x, r, seg, 1)
	var sy := _axis_samples(h.y, r, seg, 1)
	var sz := _axis_samples(h.z, r, seg, 1)
	# Sei facce: (asse normale, segno, asse u, asse v)
	var faces := [[0, 1, 2, 1], [0, -1, 2, 1], [1, 1, 0, 2], [1, -1, 0, 2], [2, 1, 0, 1], [2, -1, 0, 1]]
	var samples := [sx, sy, sz]
	for f in faces:
		var na: int = f[0]
		var sgn: float = f[1]
		var ua: int = f[2]
		var va: int = f[3]
		var su: PackedFloat32Array = samples[ua]
		var sv: PackedFloat32Array = samples[va]
		var base := verts.size()
		for j in sv.size():
			for i in su.size():
				var p := Vector3.ZERO
				p[na] = h[na] * sgn
				p[ua] = su[i]
				p[va] = sv[j]
				var inner := Vector3(clampf(p.x, -core.x, core.x), clampf(p.y, -core.y, core.y), clampf(p.z, -core.z, core.z))
				var d := p - inner
				var n := d.normalized() if d.length() > 0.000001 else Vector3.ZERO
				if n == Vector3.ZERO:
					n[na] = sgn
				var pos := inner + n * r
				verts.append(pos)
				normals.append(n)
				uvs.append(Vector2(pos[ua], pos[va]) / uv_scale)
		var w := su.size()
		for j in sv.size() - 1:
			for i in w - 1:
				var a := base + j * w + i
				idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var mesh := _commit(verts, normals, uvs, idx)
	_cache[key] = mesh
	return mesh


## Solido di rotazione attorno a Y. profile: punti (raggio, altezza) dal basso all'alto.
static func lathe(profile: PackedVector2Array, segments: int = 32, angle: float = TAU) -> ArrayMesh:
	var key := "la_%s_%d_%.3f" % [str(profile), segments, angle]
	if _cache.has(key):
		return _cache[key]
	var n := profile.size()
	# Normali 2D per vertice: media delle normali dei segmenti adiacenti (esterne).
	var pn := PackedVector2Array()
	pn.resize(n)
	for i in n:
		var acc := Vector2.ZERO
		if i > 0:
			var t := profile[i] - profile[i - 1]
			if t.length() > 0.00001:
				acc += Vector2(t.y, -t.x).normalized()
		if i < n - 1:
			var t2 := profile[i + 1] - profile[i]
			if t2.length() > 0.00001:
				acc += Vector2(t2.y, -t2.x).normalized()
		pn[i] = acc.normalized() if acc.length() > 0.00001 else Vector2(1, 0)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var cols := segments + 1
	var total_len := 0.0
	var lens := PackedFloat32Array([0.0])
	for i in range(1, n):
		total_len += profile[i].distance_to(profile[i - 1])
		lens.append(total_len)
	for s in cols:
		var a := angle * float(s) / float(segments)
		var ca := cos(a)
		var sa := sin(a)
		for i in n:
			var p := profile[i]
			verts.append(Vector3(p.x * ca, p.y, p.x * sa))
			normals.append(Vector3(pn[i].x * ca, pn[i].y, pn[i].x * sa).normalized())
			uvs.append(Vector2(float(s) / float(segments), lens[i] / maxf(total_len, 0.0001)))
	for s in segments:
		for i in n - 1:
			var a0 := s * n + i
			var b0 := (s + 1) * n + i
			idx.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1])
	var mesh := _commit(verts, normals, uvs, idx)
	_cache[key] = mesh
	return mesh


## Profilo di un cilindro smussato (raggio, altezza, smusso) per lathe().
static func bevel_cylinder_profile(radius: float, height: float, bevel: float, steps: int = 3) -> PackedVector2Array:
	var p := PackedVector2Array()
	var b := minf(bevel, minf(radius, height * 0.5) * 0.99)
	p.append(Vector2(0.0, 0.0))
	for i in range(steps + 1):
		var a := -PI / 2.0 + (PI / 2.0) * float(i) / float(steps)
		p.append(Vector2(radius - b + cos(a) * b, b + sin(a) * b))
	for i in range(steps + 1):
		var a := (PI / 2.0) * float(i) / float(steps)
		p.append(Vector2(radius - b + cos(a) * b, height - b + sin(a) * b))
	p.append(Vector2(0.0, height))
	return p


static func bevel_cylinder(radius: float, height: float, bevel: float, segments: int = 32) -> ArrayMesh:
	return lathe(bevel_cylinder_profile(radius, height, bevel), segments)


## Toro (anello) attorno a Y: raggio principale R, sezione r.
static func torus(major: float, minor: float, segments: int = 40, ring: int = 10) -> ArrayMesh:
	var p := PackedVector2Array()
	for i in range(ring + 1):
		var a := -PI / 2.0 + TAU * float(i) / float(ring)
		p.append(Vector2(major + cos(a) * minor, sin(a) * minor))
	return lathe(p, segments)


## Tubo lungo una polilinea con frame a trasporto parallelo e calotte arrotondate.
static func tube(points: PackedVector3Array, radius: float, radial: int = 8) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := points.size()
	if n < 2:
		return ArrayMesh.new()
	var tangents: Array[Vector3] = []
	for i in n:
		var t := Vector3.ZERO
		if i < n - 1:
			t += (points[i + 1] - points[i]).normalized()
		if i > 0:
			t += (points[i] - points[i - 1]).normalized()
		tangents.append(t.normalized())
	var ref := Vector3.UP if absf(tangents[0].dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var normal := tangents[0].cross(ref).normalized()
	var dist := 0.0
	for i in n:
		if i > 0:
			dist += points[i].distance_to(points[i - 1])
			var axis := tangents[i - 1].cross(tangents[i])
			if axis.length() > 0.00001:
				var ang := tangents[i - 1].angle_to(tangents[i])
				normal = normal.rotated(axis.normalized(), ang)
		var binormal := tangents[i].cross(normal).normalized()
		for k in radial + 1:
			var a := TAU * float(k) / float(radial)
			var dir := (normal * cos(a) + binormal * sin(a)).normalized()
			verts.append(points[i] + dir * radius)
			normals.append(dir)
			uvs.append(Vector2(float(k) / float(radial), dist * 4.0))
	var ring := radial + 1
	for i in n - 1:
		for k in radial:
			var a0 := i * ring + k
			var b0 := (i + 1) * ring + k
			idx.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1])
	# Calotte: un vertice centrale arretrato rispetto all'estremità.
	for end: int in [0, n - 1]:
		var t := tangents[end] * (-1.0 if end == 0 else 1.0)
		var c := verts.size()
		verts.append(points[end] + t * radius * 0.6)
		normals.append(t)
		uvs.append(Vector2(0.5, 0.0))
		for k in radial:
			var a0: int = end * ring + k
			idx.append_array([c, a0, a0 + 1])
	return _commit(verts, normals, uvs, idx)


## Campiona una curva morbida (Catmull-Rom) attraverso punti di controllo.
static func smooth_path(ctrl: PackedVector3Array, per_segment: int = 8) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := ctrl.size()
	for i in n - 1:
		var p0 := ctrl[maxi(i - 1, 0)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(i + 2, n - 1)]
		for s in per_segment:
			var t := float(s) / float(per_segment)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(ctrl[n - 1])
	return out


## Foglia curva a doppia faccia (per piante).
static func leaf(length: float, width: float, bend: float) -> ArrayMesh:
	var key := "leaf_%.3f_%.3f_%.3f" % [length, width, bend]
	if _cache.has(key):
		return _cache[key]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rows := 8
	for side: float in [1.0, -1.0]:
		var base := verts.size()
		for j in rows + 1:
			var t := float(j) / float(rows)
			var w := sin(t * PI) * width * 0.5 * (1.0 - t * 0.3)
			var y := sin(t * PI * 0.5) * length * 0.6
			var z := t * length
			var drop := bend * t * t
			for i in 3:
				var u := float(i - 1)
				var fold := absf(u) * w * 0.25
				var p := Vector3(u * w, y - drop + fold, z)
				verts.append(p)
				normals.append(Vector3(0, side, -0.3 * side).normalized())
				uvs.append(Vector2(float(i) / 2.0, t))
		for j in rows:
			for i in 2:
				var a := base + j * 3 + i
				idx.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])
	var mesh := _commit(verts, normals, uvs, idx)
	_cache[key] = mesh
	return mesh


## Pala di ventola leggermente svergolata, attorno all'asse Z.
static func fan_blade(inner_r: float, outer_r: float, thickness: float, twist: float) -> ArrayMesh:
	var key := "blade_%.3f_%.3f_%.3f_%.3f" % [inner_r, outer_r, thickness, twist]
	if _cache.has(key):
		return _cache[key]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var rows := 6
	var span := 0.75
	for side: float in [1.0, -1.0]:
		var base := verts.size()
		for j in rows + 1:
			var t := float(j) / float(rows)
			var r := lerpf(inner_r, outer_r, t)
			var a0 := -span * 0.5 + t * 0.25
			for i in 3:
				var a := a0 + span * float(i) / 2.0
				var z := (float(i) - 1.0) * twist * (0.6 + t * 0.4) + side * thickness * 0.5
				verts.append(Vector3(cos(a) * r, sin(a) * r, z))
				normals.append(Vector3(0, 0, side))
				uvs.append(Vector2(float(i) / 2.0, t))
		for j in rows:
			for i in 2:
				var a := base + j * 3 + i
				idx.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])
	var mesh := _commit(verts, normals, uvs, idx)
	_cache[key] = mesh
	return mesh
