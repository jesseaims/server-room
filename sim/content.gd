class_name Content
extends RefCounted
## Definizioni immutabili della partita, caricate e validate da JSON.

const DEFAULT_PATH := "res://data/demo.json"

var data: Dictionary = {}
var content_version: int = 0
var economy: Dictionary = {}
var room: Dictionary = {}
var machines: Dictionary = {}
var profiles: Dictionary = {}
var services: Dictionary = {}
var offers: Array = []
var upgrades: Dictionary = {}
var board: Dictionary = {}
## Articoli della camera; per le altre sedi vedi sites[...].shop.
var shop: Array = []
var sites: Dictionary = {}
var site_rules: Dictionary = {}
var rack: Dictionary = {}
var cooling: Dictionary = {}
var parts: Dictionary = {}
var parts_max: int = 0
var heat: Dictionary = {}
var wear: Dictionary = {}
var incidents: Dictionary = {}
var errors: PackedStringArray = PackedStringArray()


static func load_default() -> Content:
	return load_from_file(DEFAULT_PATH)


static func load_from_file(path: String) -> Content:
	var c := Content.new()
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		c.errors.append("file vuoto o mancante: %s" % path)
		return c
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		c.errors.append("JSON non valido: %s" % path)
		return c
	c.setup(parsed)
	return c


func setup(d: Dictionary) -> void:
	data = d
	content_version = int(d.get("content_version", 0))
	economy = d.get("economy", {})
	sites = d.get("sites", {})
	room = sites.get("camera", {})
	site_rules = d.get("site_rules", {})
	rack = d.get("rack", {})
	cooling = d.get("cooling", {})
	parts = d.get("parts", {})
	parts_max = int(d.get("parts_max", 0))
	heat = d.get("heat", {})
	wear = d.get("wear", {})
	incidents = d.get("incidents", {})
	machines = d.get("machines", {})
	profiles = d.get("profiles", {})
	services = d.get("services", {})
	offers = d.get("offers", [])
	upgrades = d.get("upgrades", {})
	shop = room.get("shop", [])
	board = d.get("board", {})
	_validate()


func is_valid() -> bool:
	return errors.is_empty()


func _require_number(dict: Dictionary, key: String, where: String) -> void:
	var v: Variant = dict.get(key)
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		errors.append("%s.%s deve essere un numero" % [where, key])
	elif float(v) < 0.0:
		errors.append("%s.%s non può essere negativo" % [where, key])


func _validate() -> void:
	if content_version <= 0:
		errors.append("content_version mancante")
	for k in ["start_balance", "energy_cr_per_w_min", "network_fee_cr_min", "ticks_per_day", "goal_balance", "victory_streak_ticks", "victory_clients", "zero_margin_hint_s"]:
		_require_number(economy, k, "economy")
	if not sites.has("camera"):
		errors.append("manca la sede iniziale")
	for id in sites:
		for k in ["order", "price", "slots", "power_limit_w", "base_load_w", "bandwidth_mbps", "rent"]:
			_require_number(sites[id], k, "sites." + str(id))
		for item in sites[id].get("shop", []):
			if not is_item(str(item)):
				errors.append("articolo sconosciuto nel negozio: %s" % str(item))
	for k in ["level_max", "level_gain", "level_price_share", "level_fee", "resale", "migration_s", "goal_racks", "goal_reputation"]:
		_require_number(site_rules, k, "site_rules")
	for k in ["price", "units"]:
		_require_number(rack, k, "rack")
	for id in cooling:
		for k in ["price", "dissipates", "watts"]:
			_require_number(cooling[id], k, "cooling." + str(id))
	for id in parts:
		_require_number(parts[id], "price", "parts." + str(id))
	for k in ["ambient", "per_watt", "inertia", "units_per_zone", "warn", "throttle", "throttle_cpu", "recover", "halt", "halt_wait"]:
		_require_number(heat, k, "heat")
	for k in ["base", "load", "hot", "warn", "service_s", "service_share", "repair_s", "repair_share"]:
		_require_number(wear, k, "wear")
	for k in ["every_days", "notice", "duration", "heat_degrees", "traffic_mult", "tariff_mult", "rush_pay", "rush_time"]:
		_require_number(incidents, k, "incidents")
	for id in machines:
		for k in ["price", "cpu", "ram", "disk", "w_base", "w_dynamic", "units"]:
			_require_number(machines[id], k, "machines." + str(id))
	for id in profiles:
		for k in ["limit", "base_mult"]:
			_require_number(profiles[id], k, "profiles." + str(id))
	if not profiles.has("normal") or not profiles.has("eco"):
		errors.append("profili normal ed eco obbligatori")
	for id in services:
		for k in ["cpu", "ram", "disk", "net", "pay"]:
			_require_number(services[id], k, "services." + str(id))
		if (services[id] as Dictionary).has("peak"):
			for k in ["start", "duration", "cpu", "net"]:
				_require_number(services[id]["peak"], k, "services.%s.peak" % str(id))
		if (services[id] as Dictionary).has("job"):
			for k in ["units", "deadline", "pay_minutes"]:
				_require_number(services[id]["job"], k, "services.%s.job" % str(id))
	for k in ["slots", "rotate_ticks", "pin_ticks", "reputation_start", "reputation_max", "block_pass", "peak_pass", "job_pass", "slots_per_site", "block_fail", "penalty_share", "exit_minutes", "exit_reputation", "fails_to_close", "peak_notice"]:
		_require_number(board, k, "board")
	for id in board.get("tiers", {}):
		for k in ["days", "required", "pay_mult", "reputation", "weight"]:
			_require_number(board["tiers"][id], k, "board.tiers." + str(id))
	for id in board.get("names", {}):
		if not services.has(id):
			errors.append("servizio sconosciuto in bacheca: %s" % str(id))
	var seen := {}
	for o in offers:
		if typeof(o) != TYPE_DICTIONARY:
			errors.append("offerta non valida")
			continue
		var oid: String = str(o.get("id", ""))
		if oid.is_empty() or seen.has(oid):
			errors.append("id offerta mancante o duplicato: %s" % oid)
		seen[oid] = true
		if not services.has(str(o.get("service", ""))):
			errors.append("servizio sconosciuto nell'offerta %s" % oid)
	for id in upgrades:
		_require_number(upgrades[id], "price", "upgrades." + str(id))


func offer(id: String) -> Dictionary:
	for o in offers:
		if str(o["id"]) == id:
			return o
	return {}


func is_item(item: String) -> bool:
	return machines.has(item) or upgrades.has(item) or cooling.has(item) or parts.has(item) or item in ["rack", "power_level", "net_level"]


## Prezzo fisso di listino. I livelli della sede dipendono dallo stato: vedi Simulation.price_of.
func item_price(item: String) -> float:
	if item == "rack":
		return float(rack["price"])
	if cooling.has(item):
		return float(cooling[item]["price"])
	if parts.has(item):
		return float(parts[item]["price"])
	if machines.has(item):
		return float(machines[item]["price"])
	if upgrades.has(item):
		return float(upgrades[item]["price"])
	return -1.0
