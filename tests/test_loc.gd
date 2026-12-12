extends TestCase
## Ogni chiave usata nel codice esiste nel file italiano; nessuna stringa di interfaccia resta senza traduzione.


func _scan(dir_path: String, out: Dictionary) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			var text := FileAccess.get_file_as_string(dir_path.path_join(f))
			var re := RegEx.new()
			re.compile("Loc\\.t\\(\"([a-z0-9_.]+)\"")
			for m in re.search_all(text):
				out[m.get_string(1)] = dir_path.path_join(f)
	for sub in d.get_directories():
		_scan(dir_path.path_join(sub), out)


func test_keys_exist() -> void:
	var strings: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/locale/it.json"))
	check(typeof(strings) == TYPE_DICTIONARY, "it.json valido")
	if typeof(strings) != TYPE_DICTIONARY:
		return
	var used := {}
	for folder in ["res://ui", "res://world", "res://services", "res://sim"]:
		_scan(folder, used)
	if FileAccess.file_exists("res://main.gd"):
		var text := FileAccess.get_file_as_string("res://main.gd")
		var re := RegEx.new()
		re.compile("Loc\\.t\\(\"([a-z0-9_.]+)\"")
		for m in re.search_all(text):
			used[m.get_string(1)] = "main.gd"
	for k in used:
		check((strings as Dictionary).has(k), "chiave mancante %s (in %s)" % [k, used[k]])
	# Chiavi dinamiche: errori, eventi, offerte e articoli.
	for k in ["err.no_funds", "err.ram", "err.disk", "err.no_slot", "err.owned", "err.offer_unavailable", "err.overload", "err.tripped", "err.clock_not_started", "err.insolvent", "err.same_state", "err.invalid", "err.host_unknown", "err.contract_unknown"]:
		check((strings as Dictionary).has(k), "chiave errore %s" % k)
	for o in content.offers:
		check((strings as Dictionary).has("offer.%s.name" % o["id"]), "nome offerta %s" % o["id"])
		check((strings as Dictionary).has("offer.%s.desc" % o["id"]), "descrizione offerta %s" % o["id"])
	var items := {"ad": true}
	for site in content.sites:
		check((strings as Dictionary).has("site.%s.name" % site), "nome sede %s" % site)
		for item in content.sites[site]["shop"]:
			items[item] = true
	for item in items:
		check((strings as Dictionary).has("item.%s.name" % item), "nome articolo %s" % item)
		check((strings as Dictionary).has("item.%s.desc" % item), "descrizione articolo %s" % item)
	for ev in ["power_on", "power_off", "profile", "signed", "suspended", "resumed", "closed", "moved", "replaced", "bought", "trip", "restored", "insolvent", "solvent", "restart", "goal", "victory", "first_credit"]:
		check((strings as Dictionary).has("ev.%s" % ev), "evento %s" % ev)
	for ev in ["board_open", "block_ok", "block_failed", "terminated", "renewed", "expired", "withdrawn", "peak_soon", "ending_soon", "job_done", "job_failed"]:
		check((strings as Dictionary).has("ev.%s" % ev), "evento %s" % ev)
	for service in content.board["names"]:
		check((strings as Dictionary).has("svc.%s.desc" % service), "descrizione servizio %s" % service)
		for n in content.board["names"][service]:
			check((strings as Dictionary).has("offer.%s.name" % n), "nome cliente %s" % n)
		if content.services[service].has("peak"):
			check((strings as Dictionary).has("peak.%s" % service) and (strings as Dictionary).has("peak.%s_now" % service), "picco %s" % service)
	for tier in content.board["tiers"].keys() + ["job"]:
		check((strings as Dictionary).has("tier.%s" % tier), "categoria %s" % tier)
	for n in content.board["pack_names"]:
		check((strings as Dictionary).has("offer.%s.name" % n), "nome pacchetto %s" % n)
	for service in content.board["packs"]["services"]:
		check((strings as Dictionary).has("pack.%s" % service), "pacchetto %s" % service)
	for kind in content.incidents["kinds"]:
		if kind != "rush":
			for suffix in ["", "_soon", "_now"]:
				check((strings as Dictionary).has("incident.%s%s" % [kind, suffix]), "imprevisto %s%s" % [kind, suffix])
	for key in ["site_garage", "site_hall", "clients", "reputation", "racks", "free"]:
		check((strings as Dictionary).has("goal.%s" % key) and (strings as Dictionary).has("goal.%s_sub" % key), "promemoria %s" % key)
	# Ogni errore ed evento prodotto dalla simulazione ha un testo.
	var sim_text := FileAccess.get_file_as_string("res://sim/simulation.gd")
	var re_err := RegEx.new()
	re_err.compile("\"(err\\.[a-z_]+)\"")
	for m in re_err.search_all(sim_text):
		check((strings as Dictionary).has(m.get_string(1)), "errore %s" % m.get_string(1))
	var re_ev := RegEx.new()
	re_ev.compile("_log\\([a-z]+, \"([a-z_]+)\"")
	for m in re_ev.search_all(sim_text):
		check((strings as Dictionary).has("ev.%s" % m.get_string(1)), "evento %s" % m.get_string(1))
	for part in content.parts:
		check((strings as Dictionary).has("item.%s.name" % part), "componente %s" % part)
