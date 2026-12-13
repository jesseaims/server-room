class_name GameState
extends RefCounted
## Unica fonte dei dati della partita. Nessuna dipendenza da nodi, rendering o orologio.

const SCHEMA_VERSION := 4
const MAX_EVENTS := 60
const HISTORY_LEN := 60
const LEDGER_DAYS := 14

var content_version: int = 0
var tick: int = 0
var accumulator: float = 0.0
var clock_started: bool = false
var speed: int = 0
var resume_speed: int = 1
var balance: float = 0.0
var rng_seed: int = 0
var rng_state: int = 0
var power_limit_w: float = 0.0
var bandwidth_mbps: float = 0.0
var upgrades: Array = []
var hosts: Array = []
var contracts: Array = []
var next_id: int = 1
var tripped: bool = false
var trip_reading_w: float = 0.0
var trip_host: String = ""
var safe_config: Dictionary = {}
var insolvent: bool = false
var objective_stage: int = 0
var streak: int = 0
var victory: bool = false
var victory_ack: bool = false
var stats: Dictionary = {}
var history: Array = []
var events: Array = []
var event_seq: int = 0
## Fase 3: reputazione, bacheca (board_next -1 = non ancora aperta) e registro per giorno.
var reputation: float = 10.0
var board: Array = []
var board_next: int = -1
var board_seq: int = 0
var ledger: Array = []
## Fase 4: sede, rack, raffreddamento, zone termiche, livelli e imprevisti.
var site: String = "camera"
var racks: Array = []
var cooling: Array = []
var zones: Array = []
var levels: Dictionary = {"power": 0, "net": 0}
## Annunci comprati oggi: ognuno raddoppia il prezzo del successivo.
var ads: int = 0
var ads_day: int = 0
var incident: Dictionary = {}
var incident_next: int = -1
static func initial_ops() -> Dictionary:
	return {"ups":false,"charge":0.0,"protected":[], "rules":{},"decisions":[], "research":0,"points":0,"progress":0.0,"efficiency":0,"continuity":0,"operations":0, "regional":false,"completed":0, "finale":{},"result":"","won":false, "tech":false,"operator":false,"queue":[],"leaving":[],"revision":0}


var ops := initial_ops()
var protect: bool = false
## Affitto sospeso dopo un Riavvio minimo, finché i ricavi non tornano a coprirlo.
var rent_relief: bool = false


static func create_new(content: Content, seed_value: int = 1) -> GameState:
	var s := GameState.new()
	s.content_version = content.content_version
	s.balance = float(content.economy["start_balance"])
	s.power_limit_w = float(content.room["power_limit_w"])
	s.bandwidth_mbps = float(content.room["bandwidth_mbps"])
	s.reputation = float(content.board["reputation_start"])
	s.rng_seed = seed_value
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	s.rng_state = rng.state
	s.hosts = [new_host("h1", "tower_used", 0, 0.0)]
	s.hosts[0]["starter"] = true
	s.stats = _empty_stats()
	return s


static func new_host(id: String, model: String, cell: int, paid: float) -> Dictionary:
	return {
		"id": id, "model": model, "name": "", "slot": cell, "on": false, "profile": "normal", "starter": false,
		"rack": "", "unit": 0, "paid": paid, "ram_up": 0, "ssd_up": 0,
		"wear": 0.0, "broken": false, "halt": false, "keep": false, "work": {},
	}


static func _empty_stats() -> Dictionary:
	return {
		"best_margin": 0.0, "uptime_ticks": 0, "revenue": 0.0,
		"energy": 0.0, "fees": 0.0, "trips": 0,
		"penalties": 0.0, "blocks_ok": 0, "blocks_failed": 0, "jobs_done": 0, "premium_done": 0,
		"repairs": 0, "peaks_ok": 0, "rent": 0.0,
	}


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"content_version": content_version,
		"tick": tick,
		"accumulator": accumulator,
		"clock_started": clock_started,
		"speed": speed,
		"resume_speed": resume_speed,
		"balance": balance,
		"rng_seed": rng_seed,
		"rng_state": rng_state,
		"power_limit_w": power_limit_w,
		"bandwidth_mbps": bandwidth_mbps,
		"upgrades": upgrades.duplicate(true),
		"hosts": hosts.duplicate(true),
		"contracts": contracts.duplicate(true),
		"next_id": next_id,
		"tripped": tripped,
		"trip_reading_w": trip_reading_w,
		"trip_host": trip_host,
		"safe_config": safe_config.duplicate(true),
		"insolvent": insolvent,
		"objective_stage": objective_stage,
		"streak": streak,
		"victory": victory,
		"victory_ack": victory_ack,
		"stats": stats.duplicate(true),
		"history": history.duplicate(true),
		"events": events.duplicate(true),
		"event_seq": event_seq,
		"reputation": reputation,
		"board": board.duplicate(true),
		"board_next": board_next,
		"board_seq": board_seq,
		"ledger": ledger.duplicate(true),
		"site": site,
		"racks": racks.duplicate(true),
		"cooling": cooling.duplicate(true),
		"zones": zones.duplicate(true),
		"levels": levels.duplicate(true),
		"ads": ads,
		"ads_day": ads_day,
		"incident": incident.duplicate(true),
		"incident_next": incident_next,
		"protect": protect,
		"ops": ops.duplicate(true),
		"rent_relief": rent_relief,
	}


func duplicate_state() -> GameState:
	var copy := GameState.new()
	copy.apply_dict(to_dict())
	return copy


## Valida un dizionario (anche proveniente da JSON) e restituisce "" se valido.
static func validate_dict(d: Variant) -> String:
	if typeof(d) != TYPE_DICTIONARY:
		return "non è un oggetto"
	var dict: Dictionary = d
	for k in ["schema_version", "tick", "balance", "hosts", "contracts", "power_limit_w", "bandwidth_mbps", "objective_stage", "stats"]:
		if not dict.has(k):
			return "campo mancante: %s" % k
	if int(dict["schema_version"]) > SCHEMA_VERSION:
		return "future"
	if int(dict["schema_version"]) < 1:
		return "versione schema non valida"
	var bal: Variant = dict["balance"]
	if typeof(bal) != TYPE_FLOAT and typeof(bal) != TYPE_INT:
		return "saldo non numerico"
	if is_nan(float(bal)) or float(bal) < -0.000001:
		return "saldo non valido"
	if typeof(dict["hosts"]) != TYPE_ARRAY or (dict["hosts"] as Array).is_empty():
		return "nessuna macchina"
	var ids := {}
	for h in dict["hosts"]:
		if typeof(h) != TYPE_DICTIONARY or not h.has("id") or not h.has("model") or not h.has("on") or not h.has("profile"):
			return "macchina non valida"
		ids[str(h["id"])] = true
	if not ids.has("h1"):
		return "manca il primo tower"
	if typeof(dict["contracts"]) != TYPE_ARRAY:
		return "contratti non validi"
	for c in dict["contracts"]:
		if typeof(c) != TYPE_DICTIONARY or not c.has("id") or not c.has("service") or not c.has("host") or not c.has("state"):
			return "contratto non valido"
		if c.has("standby") and (c.standby == c.host or not ids.has(str(c.standby))):
			return "riserva non valida"
		if not ids.has(str(c["host"])):
			return "contratto su macchina inesistente"
	if typeof(dict.get("ops",{})) != TYPE_DICTIONARY:
		return "gestione non valida"
	for id in dict.get("ops",{}).get("protected",[]):
		if not ids.has(str(id)):
			return "assegnazione UPS non valida"
	for k in ["board", "ledger", "racks", "cooling", "zones"]:
		if dict.has(k) and typeof(dict[k]) != TYPE_ARRAY:
			return "%s non valido" % k
	for o in dict.get("board", []):
		if typeof(o) != TYPE_DICTIONARY or not o.has("id") or not o.has("service") or not o.has("expires"):
			return "offerta non valida"
	if typeof(dict["stats"]) != TYPE_DICTIONARY:
		return "statistiche non valide"
	return ""


func apply_dict(d: Dictionary) -> void:
	content_version = int(d.get("content_version", 0))
	tick = int(d.get("tick", 0))
	accumulator = float(d.get("accumulator", 0.0))
	clock_started = bool(d.get("clock_started", false))
	speed = int(d.get("speed", 0))
	resume_speed = int(d.get("resume_speed", 1))
	balance = maxf(0.0, float(d.get("balance", 0.0)))
	rng_seed = int(d.get("rng_seed", 0))
	rng_state = int(d.get("rng_state", 0))
	power_limit_w = float(d.get("power_limit_w", 0.0))
	bandwidth_mbps = float(d.get("bandwidth_mbps", 0.0))
	upgrades = (d.get("upgrades", []) as Array).duplicate(true)
	hosts = []
	for h in d.get("hosts", []):
		var hd: Dictionary = (h as Dictionary).duplicate(true)
		# Le macchine salvate prima della fase 4 non hanno componenti, usura e posizione nel rack.
		hd.merge(new_host("", "", 0, 0.0 if bool(hd.get("starter", false)) else 120.0))
		for k in ["unit", "ram_up", "ssd_up"]:
			hd[k] = int(hd[k])
		hd["slot"] = int(hd.get("slot", 0))
		hd["on"] = bool(hd.get("on", false))
		hd["starter"] = bool(hd.get("starter", false))
		hd["name"] = str(hd.get("name", ""))
		hosts.append(hd)
	contracts = (d.get("contracts", []) as Array).duplicate(true)
	next_id = int(d.get("next_id", 1))
	tripped = bool(d.get("tripped", false))
	trip_reading_w = float(d.get("trip_reading_w", 0.0))
	trip_host = str(d.get("trip_host", ""))
	safe_config = (d.get("safe_config", {}) as Dictionary).duplicate(true)
	insolvent = bool(d.get("insolvent", false))
	objective_stage = int(d.get("objective_stage", 0))
	streak = int(d.get("streak", 0))
	victory = bool(d.get("victory", false))
	victory_ack = bool(d.get("victory_ack", false))
	stats = _empty_stats()
	var st: Dictionary = d.get("stats", {})
	for k in st:
		stats[k] = st[k]
	stats["uptime_ticks"] = int(stats["uptime_ticks"])
	for k in ["trips", "blocks_ok", "blocks_failed", "jobs_done", "premium_done", "repairs", "peaks_ok"]:
		stats[k] = int(stats[k])
	history = (d.get("history", []) as Array).duplicate(true)
	events = (d.get("events", []) as Array).duplicate(true)
	event_seq = int(d.get("event_seq", 0))
	reputation = clampf(float(d.get("reputation", 10.0)), 0.0, 100.0)
	board = (d.get("board", []) as Array).duplicate(true)
	board_next = int(d.get("board_next", -1))
	board_seq = int(d.get("board_seq", 0))
	ledger = (d.get("ledger", []) as Array).duplicate(true)
	for e in ledger:
		e.merge({"rent": 0.0, "upkeep": 0.0})
	site = str(d.get("site", "camera"))
	racks = (d.get("racks", []) as Array).duplicate(true)
	cooling = (d.get("cooling", []) as Array).duplicate(true)
	zones = (d.get("zones", []) as Array).duplicate(true)
	ads = int(d.get("ads", 0))
	ads_day = int(d.get("ads_day", 0))
	var lv: Dictionary = d.get("levels", {})
	levels = {"power": int(lv.get("power", 0)), "net": int(lv.get("net", 0))}
	incident = (d.get("incident", {}) as Dictionary).duplicate(true)
	incident_next = int(d.get("incident_next", -1))
	ops = initial_ops()
	ops.merge(d.get("ops", {}).duplicate(true), true)
	protect = bool(d.get("protect", false))
	rent_relief = bool(d.get("rent_relief", false))


func host(id: String) -> Dictionary:
	for h in hosts:
		if str(h["id"]) == id:
			return h
	return {}


func contract(id: String) -> Dictionary:
	for c in contracts:
		if str(c["id"]) == id:
			return c
	return {}


func contract_for_offer(offer_id: String) -> Dictionary:
	for c in contracts:
		if str(c["offer"]) == offer_id:
			return c
	return {}


func rack(id: String) -> Dictionary:
	for r in racks:
		if str(r["id"]) == id:
			return r
	return {}


func board_offer(id: String) -> Dictionary:
	for o in board:
		if str(o["id"]) == id:
			return o
	return {}


## Stringa canonica per confronti di determinismo.
func fingerprint() -> String:
	return JSON.stringify(to_dict(), "", true, true)
