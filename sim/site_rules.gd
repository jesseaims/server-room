class_name SiteRules
extends RefCounted
## Geometria logica delle sedi: caselle, zone termiche, rack e unità. Solo funzioni pure sullo stato.


static func site(c: Content, s: GameState) -> Dictionary:
	return c.sites[s.site]


static func has_heat(c: Content, s: GameState) -> bool:
	return not (site(c, s)["zones"] as Array).is_empty()


static func next_site(c: Content, s: GameState) -> String:
	var want := int(site(c, s)["order"]) + 1
	for id: String in c.sites:
		if int(c.sites[id]["order"]) == want:
			return id
	return ""


static func zone_of_cell(c: Content, s: GameState, cell: int) -> int:
	var zones: Array = site(c, s)["zones"]
	for i in zones.size():
		for k in zones[i]:
			if int(k) == cell:
				return i
	return -1


## Casella occupata dalla macchina, o dal rack che la contiene.
static func cell_of(s: GameState, h: Dictionary) -> int:
	var rid := str(h.get("rack", ""))
	return int(h["slot"]) if rid.is_empty() else int(s.rack(rid).get("cell", 0))


static func zone_of(c: Content, s: GameState, h: Dictionary) -> int:
	return zone_of_cell(c, s, cell_of(s, h))


static func free_cells(c: Content, s: GameState) -> Array:
	var used := {}
	for h in s.hosts:
		used[cell_of(s, h)] = true
	for r in s.racks:
		used[int(r["cell"])] = true
	var out: Array = []
	for i in int(site(c, s)["slots"]):
		if not used.has(i):
			out.append(i)
	return out


static func units_of(c: Content, h: Dictionary) -> int:
	return int(c.machines[str(h["model"])]["units"])


## Prima unità libera che lascia lo spazio contiguo richiesto, -1 se non c'è. exclude: macchina in spostamento.
static func free_unit(c: Content, s: GameState, rack_id: String, units: int, exclude: String = "") -> int:
	var total := int(c.rack["units"])
	var used := {}
	for h in s.hosts:
		if str(h.get("rack", "")) == rack_id and str(h["id"]) != exclude:
			for u in units_of(c, h):
				used[int(h["unit"]) + u] = true
	for start in total - units + 1:
		var ok := true
		for u in units:
			if used.has(start + u):
				ok = false
				break
		if ok:
			return start
	return -1


static func used_units(c: Content, s: GameState, rack_id: String) -> int:
	var n := 0
	for h in s.hosts:
		if str(h.get("rack", "")) == rack_id:
			n += units_of(c, h)
	return n


static func cooling_in(s: GameState, zone: int) -> Array:
	return s.cooling.filter(func(u: Dictionary) -> bool: return int(u["zone"]) == zone)


## Posizioni valide per un articolo: {"cell": n} a pavimento, {"rack": id} per i nodi, {"zone": n} per il raffreddamento.
static func spots(c: Content, s: GameState, item: String) -> Array:
	var out: Array = []
	if c.cooling.has(item):
		for z in (site(c, s)["zones"] as Array).size():
			if cooling_in(s, z).size() < int(c.heat["units_per_zone"]):
				out.append({"zone": z})
		return out
	var units := int(c.machines[item]["units"]) if c.machines.has(item) else 0
	if units > 0:
		for r in s.racks:
			if free_unit(c, s, str(r["id"]), units) >= 0:
				out.append({"rack": str(r["id"])})
		return out
	for cell: int in free_cells(c, s):
		out.append({"cell": cell})
	return out


static func ram_of(c: Content, h: Dictionary) -> float:
	return float(c.machines[str(h["model"])]["ram"]) + float(h.get("ram_up", 0)) * float(c.parts["ram"]["ram"])


static func disk_of(c: Content, h: Dictionary) -> float:
	return float(c.machines[str(h["model"])]["disk"]) + float(h.get("ssd_up", 0)) * float(c.parts["ssd"]["disk"])


static func fresh_zones(c: Content, site_id: String) -> Array:
	var out: Array = []
	for z in c.sites[site_id]["zones"]:
		out.append({"t": float(c.heat["ambient"]), "hot": false, "warned": false, "wait": 0})
	return out
