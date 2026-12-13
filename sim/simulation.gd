class_name Simulation
extends RefCounted
## Simulazione a tick fissi di 1 secondo simulato. Non conosce nodi, rendering, input o orologio.
## La UI invia comandi validati (execute) e legge snapshot (compute) ed eventi (pending_events).

const EPS := 0.000001
const MAX_TICKS_PER_ADVANCE := 30
const CONFIG_COMMANDS := ["ops", "cool_move", "power", "profile", "sign", "suspend", "resume", "close", "move", "replace", "buy", "sell", "place", "service", "relocate", "protect", "keep"]
const STAGE_POWER_ON := 0
const STAGE_SIGN := 1
const STAGE_GOAL := 2
const STAGE_BUY_TOWER := 3
const STAGE_TWO_CLIENTS := 4
const STAGE_DONE := 5

var content: Content
var state: GameState
## Eventi generati e non ancora letti dalla UI.
var pending_events: Array = []
var _staged: Array = []


func _init(c: Content, s: GameState = null) -> void:
	content = c
	state = s if s != null else GameState.create_new(c)
	# Le partite già vinte con una versione precedente trovano la bacheca aperta.
	if _ensure_board(state):
		_commit_events()


# ---------------------------------------------------------------- metriche

## Snapshot derivato dallo stato. Nessun effetto collaterale.
func compute(s: GameState = null) -> Dictionary:
	if s == null:
		s = state
	var hosts_m := {}
	var powered := {}
	var outage := external_outage(s)
	for h in s.hosts:
		var hid: String = str(h["id"])
		powered[hid] = (h.get("remote",false) or not outage or (s.ops.charge > EPS and hid in s.ops.protected)) and bool(h["on"]) and (not s.tripped or h.get("remote",false)) and not bool(h["broken"]) and (h["work"] as Dictionary).is_empty()
		hosts_m[hid] = {"cpu_req": 0.0, "ram_used": 0.0, "disk_used": 0.0, "net_req": 0.0, "cpu_peak": 0.0}
	var net_demand := 0.0
	var traffic := float(content.incidents["traffic_mult"]) if incident_active(s, "traffic") else 1.0
	for c in s.contracts:
		var hid: String = str(c["host"])
		var svc: Dictionary = content.services[str(c["service"])]
		var hm: Dictionary = hosts_m[hid]
		hm["disk_used"] = float(hm["disk_used"]) + float(svc["disk"])
		if str(c["state"]) == "active":
			var peak := _peak_of(c)
			var now := peak_active(c, s.tick)
			var cpu := float(svc["cpu"]) * (float(peak["cpu"]) if now else 1.0)
			var net := float(svc["net"]) * (float(peak["net"]) if now else 1.0) * traffic
			hm["cpu_req"] = float(hm["cpu_req"]) + cpu
			hm["cpu_peak"] = float(hm["cpu_peak"]) + float(svc["cpu"]) * float(peak.get("cpu", 1.0))
			hm["ram_used"] = float(hm["ram_used"]) + float(svc["ram"])
			if powered[hid]:
				hm["net_req"] = float(hm["net_req"]) + net
				net_demand += net
		if c.has("standby"):
			var backup: Dictionary = hosts_m[c.standby]
			backup.disk_used += float(svc.disk)
			backup.ram_used += float(svc.ram)
			if c.state == "active":
				backup.cpu_req += float(svc.cpu)*0.1
				backup.cpu_peak += float(svc.cpu)*0.1
				if powered[c.standby]:
					backup.net_req += float(svc.net)*traffic*0.1
					net_demand += float(svc.net)*traffic*0.1
	var region: Dictionary = content.economy.regional
	var remote_net := 0.0
	var remote_w := 0.0
	var remote_income := 0.0
	if s.ops.regional:
		for h in s.hosts:
			if h.get("remote",false):
				remote_net += float(hosts_m[h.id].net_req)
		net_demand = maxf(0, net_demand - remote_net)
	var remote_factor := minf(1, float(region.net)/maxf(EPS,remote_net))
	var fnet := 1.0 if net_demand <= 0.0 else minf(1.0, s.bandwidth_mbps / net_demand)
	var place := SiteRules.site(content, s)
	var cooling_w := 0.0
	for u in s.cooling:
		cooling_w += float(content.cooling[str(u["kind"])]["watts"])
	if s.tripped or outage:
		cooling_w = 0.0
	if s.ops.efficiency >= 2:
		cooling_w *= 0.85
	var lab := 0.0
	var watts := float(place["base_load_w"]) + cooling_w
	var peak_watts := watts
	var zones_m: Array = []
	for z in s.zones:
		zones_m.append({"t": float(z["t"]), "it": 0.0, "cooling": 0.0, "hot": bool(z["hot"])})
	for u in s.cooling:
		if int(u["zone"]) < zones_m.size() and not s.tripped and not outage:
			zones_m[int(u["zone"])]["cooling"] += float(content.cooling[str(u["kind"])]["dissipates"])
	for h in s.hosts:
		var hid: String = str(h["id"])
		var model: Dictionary = content.machines[str(h["model"])]
		var prof: Dictionary = content.profiles[str(h["profile"])]
		var hm: Dictionary = hosts_m[hid]
		var limit := float(prof["limit"])
		var zone := SiteRules.zone_of(content, s, h)
		var thermal := float(content.heat["throttle_cpu"]) if zone >= 0 and zone < zones_m.size() and bool(zones_m[zone]["hot"]) else 1.0
		var cap := float(model["cpu"]) * limit * thermal
		var req := float(hm["cpu_req"])
		var fcpu := 1.0 if req <= 0.0 else minf(1.0, cap / req)
		var w := 0.0
		if powered[hid]:
			var research := maxf(0,cap-req) * float(s.ops.research)/100.0 if s.site == "dc" else 0.0
			lab += research
			req += research
			hm.cpu_req = req
			var dynamic := float(model.w_dynamic) * (0.9 if s.ops.efficiency >= 1 else 1.0)
			w = float(model["w_base"]) * float(prof["base_mult"]) + dynamic * minf(1.0, minf(req / float(model["cpu"]), limit * thermal))
			if not h.get("remote",false):
				peak_watts += float(model["w_base"]) * float(prof["base_mult"]) + dynamic * minf(1.0, minf(float(hm["cpu_peak"]) / float(model["cpu"]), limit * thermal))
		hm["on"] = powered[hid]
		hm["watts"] = w
		hm["cpu_cap"] = cap
		hm["cpu_total"] = float(model["cpu"])
		hm["fcpu"] = fcpu
		hm["ram_total"] = SiteRules.ram_of(content, h)
		hm["disk_total"] = SiteRules.disk_of(content, h)
		hm["zone"] = zone
		hm["throttled"] = thermal < 1.0
		if zone >= 0 and zone < zones_m.size():
			zones_m[zone]["it"] = float(zones_m[zone]["it"]) + w
		hm["load"] = 0.0 if not powered[hid] else minf(1.0, req / maxf(cap, EPS))
		if h.get("remote",false):
			remote_w += w
		else:
			watts += w
	var ambient := float(content.heat["ambient"]) + (float(content.incidents["heat_degrees"]) if incident_active(s, "heat") else 0.0)
	for z in zones_m:
		z["target"] = ambient + float(content.heat["per_watt"]) * maxf(0.0, float(z["it"]) - float(z["cooling"]))
	var contracts_m := {}
	var revenue := 0.0
	var full_quality := 0
	var serving := 0
	for c in s.contracts:
		var cid: String = str(c["id"])
		var hid: String = str(c["host"])
		var svc: Dictionary = content.services[str(c["service"])]
		var q := 0.0
		var bottleneck := ""
		if str(c["state"]) != "active":
			bottleneck = "suspended"
		elif not powered[hid]:
			bottleneck = "off"
		else:
			var fcpu: float = hosts_m[hid]["fcpu"]
			var network := remote_factor if s.ops.regional and is_remote(s,hid) else fnet
			q = minf(fcpu, network)
			if q < 1.0 - EPS:
				bottleneck = ("heat" if bool(hosts_m[hid]["throttled"]) else "cpu") if fcpu <= network else "net"
		# I lavori a consegna non producono ricavo continuo.
		var rev := 0.0 if svc.has("job") else contract_pay(c) * q
		revenue += rev
		if s.ops.regional and is_remote(s,hid):
			remote_income += rev
		if q >= 1.0 - EPS:
			full_quality += 1
		if q > 0.0:
			serving += 1
		contracts_m[cid] = {"quality": q, "bottleneck": bottleneck, "revenue": rev}
	var charging := s.clock_started
	var energy := (watts + remote_w) * energy_rate(s) if charging else 0.0
	var fee := float(content.economy["network_fee_cr_min"]) + float(content.site_rules["level_fee"]) * float(s.levels["net"]) if charging else 0.0
	for role in content.economy.staff:
		if s.ops[role] and charging:
			fee += float(content.economy.staff[role])
	var rent := float(place["rent"]) if charging and not s.rent_relief else 0.0
	var remote_margin := remote_income - remote_w * energy_rate(s)
	if s.ops.regional and charging:
		var extra := 0.0 if s.rent_relief else float(region.rent)
		rent += extra
		fee += float(region.fee)
		remote_margin -= extra + float(region.fee)
	return {
		"remote_w":remote_w,"remote_net":remote_net,"remote_margin":remote_margin,
		"research":lab, "watts": watts,
		"limit": s.power_limit_w,
		"peak_watts": maxf(watts, peak_watts),
		"overload": watts > s.power_limit_w + EPS,
		"excess": maxf(0.0, watts - s.power_limit_w),
		"hosts": hosts_m,
		"net_used": net_demand,
		"net_cap": s.bandwidth_mbps,
		"fnet": fnet,
		"contracts": contracts_m,
		"revenue": revenue,
		"energy": energy,
		"fee": fee,
		"rent": rent,
		"zones": zones_m,
		"cooling_watts": cooling_w,
		"margin": revenue - energy - fee - rent,
		"full_quality": full_quality,
		"serving": serving,
	}


func energy_rate(s: GameState = null) -> float:
	if s == null:
		s = state
	return float(content.economy["energy_cr_per_w_min"]) * (float(content.incidents["tariff_mult"]) if incident_active(s, "tariff") else 1.0)


func incident_active(s: GameState, kind: String) -> bool:
	if s.incident.is_empty() or str(s.incident["kind"]) != kind:
		return false
	var start := int(s.incident["start"])
	return s.tick >= start and s.tick < start + int(content.incidents["duration"])


## Copia in cui gli spostamenti in corso sono già conclusi: serve a prevedere il carico finale.
func _settled(s: GameState) -> GameState:
	if not s.contracts.any(func(c: Dictionary) -> bool: return c.has("mig")):
		return s
	var out := s.duplicate_state()
	for c in out.contracts:
		if c.has("mig"):
			c["host"] = c["mig"]["to"]
			c.erase("mig")
	return out


## Secondi simulati necessari a raggiungere il saldo obiettivo al ritmo attuale, -1 se irraggiungibile.
func eta_to(target: float, m: Dictionary = {}) -> float:
	if m.is_empty():
		m = compute()
	if state.balance >= target - EPS:
		return 0.0
	var margin: float = m["margin"]
	if margin <= EPS:
		return -1.0
	return ceilf((target - state.balance) / margin * 60.0 - EPS)


func offer_available(offer_id: String, s: GameState = null) -> bool:
	if s == null:
		s = state
	var o := find_offer(offer_id, s)
	if o.is_empty():
		return false
	if o.has("tier"):
		return true
	if s.hosts.size() < int(o.get("requires_hosts", 1)):
		return false
	return s.contract_for_offer(offer_id).is_empty()


## Offerta della bacheca oppure offerta iniziale.
func find_offer(offer_id: String, s: GameState = null) -> Dictionary:
	var o := (s if s != null else state).board_offer(offer_id)
	return o if not o.is_empty() else content.offer(offer_id)


## Offerte visibili ora (le offerte tutorial restano sempre disponibili finché non firmate).
func visible_offers() -> Array:
	var out: Array = []
	for o in content.offers:
		if offer_available(str(o["id"])):
			out.append(o)
	return out


# ---------------------------------------------------------------- contratti

func day_len() -> int:
	return int(content.economy["ticks_per_day"])


func contract_pay(c: Dictionary) -> float:
	return float(c.get("pay", content.services[str(c["service"])]["pay"]))


## Contratto con qualità misurata ogni giorno, penali e scadenza.
func is_sla(c: Dictionary) -> bool:
	return (content.board["tiers"] as Dictionary).has(str(c.get("tier", "")))


func is_job(c: Dictionary) -> bool:
	return str(c.get("tier", "")) == "job"


## Istanze dello stesso pacchetto aziendale (il contratto stesso se non è un pacchetto).
func members(c: Dictionary, s: GameState = null) -> Array:
	if not c.has("group"):
		return [c]
	return (s if s != null else state).contracts.filter(func(x: Dictionary) -> bool: return str(x.get("group", "")) == str(c["group"]))


## Solo la prima istanza di un pacchetto risponde di scadenze, penali e reputazione.
func is_leader(c: Dictionary, s: GameState = null) -> bool:
	if not c.has("group"):
		return true
	var all := members(c, s)
	return not all.is_empty() and str(all[0]["id"]) == str(c["id"])


func clients(s: GameState = null) -> Array:
	if s == null:
		s = state
	return s.contracts.filter(func(c: Dictionary) -> bool: return is_leader(c, s))


func count_of(c: Dictionary) -> int:
	return int(c.get("group_n", c.get("count", 1)))


## Punti per un giorno riuscito: rapidi all'inizio, più lenti quando la reputazione è già alta.
func pass_gain(s: GameState = null) -> float:
	if s == null:
		s = state
	return maxf(1.0, roundf(float(content.board["block_pass"]) * (1.0 - s.reputation / float(content.board["reputation_max"]))))


## Solo i contratti della bacheca hanno picchi: le offerte iniziali restano costanti.
func _peak_of(c: Dictionary) -> Dictionary:
	if not is_sla(c):
		return {}
	return content.services[str(c["service"])].get("peak", {})


func peak_active(c: Dictionary, tick: int) -> bool:
	var p := _peak_of(c)
	if p.is_empty():
		return false
	var since := posmod(tick, day_len()) - int(p["start"])
	if since < 0 or since >= int(p["duration"]):
		return false
	# Un picco senza preavviso completo viene saltato.
	return tick - since - int(c.get("signed_tick", tick)) >= int(content.board["peak_notice"])


## Prossimo picco che colpirà davvero il contratto: {start, duration}, vuoto se non ne ha.
func next_peak(c: Dictionary, tick: int) -> Dictionary:
	var p := _peak_of(c)
	if p.is_empty():
		return {}
	var base := tick - posmod(tick, day_len()) + int(p["start"])
	for i in 3:
		var at := base + i * day_len()
		if at + int(p["duration"]) > tick and at - int(c.get("signed_tick", tick)) >= int(content.board["peak_notice"]):
			return {"start": at, "duration": int(p["duration"])}
	return {}


## Situazione del giorno in corso: qualità maturata e secondi di fermo ancora tollerati.
func sla_status(c: Dictionary) -> Dictionary:
	var n := int(c["q_ticks"])
	var left := day_len() - n
	var sum := _q_sum(c, state)
	var slack := sum + float(left) - float(c["required"]) * float(day_len())
	return {
		"quality": sum / float(n) if n > 0 else 1.0,
		"block_left": left,
		"downtime": clampi(int(floorf(slack + EPS)), 0, left),
		"lost": slack < -EPS,
		"ends_in": left + (int(c["days"]) - int(c["blocks"]) - 1) * day_len(),
		"penalty": penalty_of(c),
	}


func _q_sum(c: Dictionary, s: GameState) -> float:
	var all := members(c, s)
	var sum := 0.0
	for x in all:
		sum += float(x["q_sum"])
	return sum / float(maxi(1, all.size()))


func penalty_of(c: Dictionary) -> float:
	return contract_pay(c) * float(count_of(c)) * float(day_len()) / 60.0 * float(content.board["penalty_share"])


func exit_cost(c: Dictionary) -> float:
	return contract_pay(c) * float(count_of(c)) * float(content.board["exit_minutes"]) if is_sla(c) else 0.0


func job_pay(service: String) -> float:
	var svc: Dictionary = content.services[service]
	return float(svc["pay"]) * float(svc["job"]["pay_minutes"])


## Secondi mancanti alla consegna con la qualità indicata, -1 se non avanza.
func job_eta(c: Dictionary, quality: float) -> int:
	if quality <= EPS:
		return -1
	return int(ceilf((float(content.services[str(c["service"])]["job"]["units"]) - float(c.get("units", 0.0))) / quality - EPS))


## Previsione sui prossimi secondi, calcolata su copie: saldo con e senza il comando.
func forecast(cmd: Dictionary, seconds: int = 60) -> Dictionary:
	var copy := Simulation.new(content, state.duplicate_state())
	var c := cmd.duplicate(true)
	c["force"] = false
	if not cmd.is_empty() and not bool(copy.execute(c).get("ok", false)):
		return {"ok": false}
	copy.state.clock_started = true
	if state.site != "camera":
		# Con molte macchine bastano campioni ogni 10 secondi: picchi, imprevisti e spostamenti compresi.
		var gained := copy.state.balance - state.balance
		var from := copy.state.tick
		for at in range(0, seconds, 10):
			copy.state.tick = from + at
			gained += float(compute(_settled(copy.state) if at >= 10 else copy.state)["margin"]) / 6.0
		return {"ok": true, "balance": state.balance + gained, "delta": gained}
	for i in seconds:
		copy.step()
	return {"ok": true, "balance": copy.state.balance, "delta": copy.state.balance - state.balance}


# ---------------------------------------------------------------- bacheca

## Macchina consigliata per un servizio: la più piena fra quelle che lo reggono anche nel picco,
## altrimenti quella con più CPU libera. "" se non entra da nessuna parte.
func best_host(service: String, exclude: String = "") -> String:
	var svc: Dictionary = content.services[service]
	var need := float(svc["cpu"]) * float((svc.get("peak", {}) as Dictionary).get("cpu", 1.0))
	var m := compute(_settled(state))
	var tight := ""
	var tight_free := INF
	var loose := ""
	var loose_free := -INF
	for h in state.hosts:
		var hid := str(h["id"])
		var hm: Dictionary = m["hosts"][hid]
		if hid == exclude or not bool(hm["on"]) or not _fit_error(state, hid, service, true, "").is_empty():
			continue
		var free := float(hm["cpu_cap"]) - float(hm["cpu_peak"])
		if free + EPS >= need and free < tight_free - EPS:
			tight = hid
			tight_free = free
		if free > loose_free + EPS:
			loose = hid
			loose_free = free
	return tight if not tight.is_empty() else loose


func _ensure_board(s: GameState) -> bool:
	if s.board_next >= 0 or not s.victory:
		return false
	s.board_next = s.tick + int(content.board["rotate_ticks"])
	_fill_board(s)
	_log(s, "board_open", {})
	return true


func _step_board(s: GameState) -> void:
	if s.board_next < 0:
		return
	for o in s.board.duplicate():
		if int(o["expires"]) <= s.tick:
			s.board.erase(o)
	if s.tick >= s.board_next:
		s.board_next += int(content.board["rotate_ticks"])
		_fill_board(s)


## Riempie i posti liberi. Le scadenze sono sfalsate: cambia un'offerta per volta.
func _fill_board(s: GameState) -> void:
	var slots := board_slots(s)
	var rotate := int(content.board["rotate_ticks"])
	while s.board.size() < slots:
		var o := _make_offer(s)
		if o.is_empty():
			return
		var expiry := s.tick + rotate * slots
		for k in range(slots, 0, -1):
			var at := s.tick + rotate * k
			if not s.board.any(func(x: Dictionary) -> bool: return int(x["expires"]) == at):
				expiry = at
				break
		o["expires"] = expiry
		s.board.append(o)


func board_slots(s: GameState) -> int:
	return int(content.board["slots"]) + int(content.board["slots_per_site"]) * int(SiteRules.site(content, s)["order"])


## Pacchetto aziendale dalla sala server: più servizi identici con un solo contratto.
func _make_pack(s: GameState, rng: RandomNumberGenerator, used: Dictionary) -> Dictionary:
	var rules: Dictionary = content.board["packs"]
	var names: Array = (content.board["pack_names"] as Array).filter(func(n: String) -> bool: return not used.has(n))
	if names.is_empty():
		return {}
	var choices: Array = []
	for i in (rules["sizes"] as Array).size():
		if s.reputation + EPS < float(rules["reputation"][i]):
			continue
		for service: String in rules["services"]:
			if pack_feasible(s, service, int(rules["sizes"][i])):
				choices.append([service, int(rules["sizes"][i])])
	if choices.is_empty():
		return {}
	var pick: Array = choices[rng.randi_range(0, choices.size() - 1)]
	var tr: Dictionary = content.board["tiers"]["standard"]
	return {
		"name": names[rng.randi_range(0, names.size() - 1)], "service": pick[0], "count": pick[1], "tier": "standard",
		"pay": float(content.services[pick[0]]["pay"]), "days": int(tr["days"]), "required": float(tr["required"]),
	}


## Il pacchetto entra nelle macchine possedute, vuote, più una macchina acquistabile.
func pack_feasible(s: GameState, service: String, count: int) -> bool:
	var svc: Dictionary = content.services[service]
	var fit := func(cpu: float, ram: float, disk: float) -> int:
		return int(minf(cpu / float(svc["cpu"]), minf(ram / float(svc["ram"]), disk / float(svc["disk"]))) + EPS)
	var total := 0
	for h in s.hosts:
		total += int(fit.call(float(content.machines[str(h["model"])]["cpu"]), SiteRules.ram_of(content, h), SiteRules.disk_of(content, h)))
	var best := 0
	for item: String in shop_items(s):
		if content.machines.has(item) and not SiteRules.spots(content, s, item).is_empty():
			var m: Dictionary = content.machines[item]
			best = maxi(best, int(fit.call(float(m["cpu"]), float(m["ram"]), float(m["disk"]))))
	return total + best >= count and float(svc["net"]) * float(count) <= s.bandwidth_mbps + EPS


func _make_offer(s: GameState) -> Dictionary:
	var used := {}
	var on_board := {}
	for o in s.board:
		used[str(o["id"]).get_slice("#", 0)] = true
		on_board[str(o["service"])] = true
	for c in s.contracts:
		used[str(c["offer"]).get_slice("#", 0)] = true
	var fresh: Array = []
	var repeated: Array = []
	for service: String in content.board["names"]:
		if int(content.services[service].get("order", 0)) > int(SiteRules.site(content, s)["order"]):
			continue
		var names: Array = (content.board["names"][service] as Array).filter(func(n: String) -> bool: return not used.has(n))
		if names.is_empty():
			if int(SiteRules.site(content, s)["order"]) < 2:
				continue
			names = content.board["names"][service]
		var tiers: Array = []
		for tier: String in (["job"] if content.services[service].has("job") else content.board["tiers"].keys()):
			if tier_unlocked(s, tier) and offer_feasible(s, service, tier):
				tiers.append(tier)
		if not tiers.is_empty():
			(repeated if on_board.has(service) else fresh).append({"service": service, "names": names, "tiers": tiers})
	var pool := fresh if not fresh.is_empty() else repeated
	if pool.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = s.rng_seed
	rng.state = s.rng_state
	if int(SiteRules.site(content, s)["order"]) >= int(content.board["packs"]["site"]) and rng.randf() < float(content.board["packs"]["weight"]):
		var pack := _make_pack(s, rng, used)
		if not pack.is_empty():
			s.rng_state = rng.state
			s.board_seq += 1
			pack["id"] = "%s#%d" % [pack["name"], s.board_seq]
			pack.erase("name")
			pack.merge({"expires": 0, "pinned": false})
			return pack
	var pick: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	var total := 0
	for tier: String in pick["tiers"]:
		total += int(content.board["tiers"][tier]["weight"]) if tier != "job" else 1
	var roll := rng.randi_range(1, total)
	var chosen := ""
	for tier: String in pick["tiers"]:
		chosen = tier
		roll -= int(content.board["tiers"][tier]["weight"]) if tier != "job" else 1
		if roll <= 0:
			break
	if "critical" in pick.tiers and not s.board.any(func(o: Dictionary) -> bool: return o.tier == "critical"):
		chosen = "critical"
	var name: String = pick["names"][rng.randi_range(0, (pick["names"] as Array).size() - 1)]
	s.rng_state = rng.state
	s.board_seq += 1
	var service_id: String = pick["service"]
	var offer := {"id": "%s#%d" % [name, s.board_seq], "service": service_id, "tier": chosen, "expires": 0, "pinned": false}
	if chosen == "job":
		offer["pay"] = job_pay(service_id)
	else:
		var tr: Dictionary = content.board["tiers"][chosen]
		offer["pay"] = float(content.services[service_id]["pay"]) * float(tr["pay_mult"])
		offer["days"] = int(tr["days"])
		offer["required"] = float(tr["required"])
	return offer


## Le offerte critiche richiedono Continuità I e una riserva alla firma.
func tier_unlocked(s: GameState, tier: String) -> bool:
	if tier == "job":
		return true
	var tr: Dictionary = content.board["tiers"][tier]
	return s.reputation + EPS >= float(tr["reputation"]) and (not bool(tr.get("requires_replica", false)) or int(s.ops.continuity) >= 1)


## L'offerta è rispettabile nella sede attuale da sola, con al massimo un acquisto.
func offer_feasible(s: GameState, service: String, tier: String) -> bool:
	var owned := {}
	for h in s.hosts:
		owned[str(h["model"])] = true
	var options: Array = [{"models": owned.keys(), "limit": s.power_limit_w, "net": s.bandwidth_mbps}]
	for item: String in shop_items(s):
		if content.machines.has(item):
			if not SiteRules.spots(content, s, item).is_empty():
				options.append({"models": [item], "limit": s.power_limit_w, "net": s.bandwidth_mbps})
		elif content.upgrades.has(item) and not s.upgrades.has(item):
			var up: Dictionary = content.upgrades[item]
			options.append({"models": owned.keys(), "limit": maxf(s.power_limit_w, float(up.get("power_limit_w", 0.0))), "net": maxf(s.bandwidth_mbps, float(up.get("bandwidth_mbps", 0.0)))})
	for opt: Dictionary in options:
		for model: String in opt["models"]:
			if _model_meets(content.machines[model], service, tier, float(opt["limit"]), float(opt["net"])):
				return true
	return false


func _model_meets(model: Dictionary, service: String, tier: String, limit: float, net: float) -> bool:
	var svc: Dictionary = content.services[service]
	if float(svc["ram"]) > float(model["ram"]) + EPS or float(svc["disk"]) > float(model["disk"]) + EPS:
		return false
	var peak: Dictionary = svc.get("peak", {})
	var cpu_hi := float(svc["cpu"]) * float(peak.get("cpu", 1.0))
	if float(SiteRules.site(content, state)["base_load_w"]) + float(model["w_base"]) + float(model["w_dynamic"]) * minf(1.0, cpu_hi / float(model["cpu"])) > limit + EPS:
		return false
	var q := minf(1.0, minf(float(model["cpu"]) / float(svc["cpu"]), net / float(svc["net"])))
	if tier == "job":
		return q * float(svc["job"]["deadline"]) >= float(svc["job"]["units"]) - EPS
	var q_peak := minf(1.0, minf(float(model["cpu"]) / cpu_hi, net / (float(svc["net"]) * float(peak.get("net", 1.0)))))
	var share := float(peak.get("duration", 0.0)) / float(day_len())
	return q * (1.0 - share) + q_peak * share >= float(content.board["tiers"][tier]["required"]) - EPS


# ---------------------------------------------------------------- tempo

## Avanza in base al tempo reale trascorso. Restituisce i tick elaborati.
func advance(real_dt: float) -> int:
	if state.speed <= 0 or not state.clock_started or _halted():
		return 0
	state.accumulator += maxf(0.0, real_dt) * float(state.speed)
	var n := 0
	while state.accumulator >= 1.0 and n < MAX_TICKS_PER_ADVANCE:
		state.accumulator -= 1.0
		step()
		n += 1
		if state.speed == 0:
			break
	if n >= MAX_TICKS_PER_ADVANCE:
		state.accumulator = minf(state.accumulator, 1.0)
	return n


## In camera il blackout ferma il tempo; nelle sedi successive il tempo continua.
func _halted() -> bool:
	return state.insolvent or (state.tripped and state.site == "camera")


## Un tick simulato, in ordine deterministico.
func step() -> void:
	if not state.clock_started or _halted():
		return
	_staged.clear()
	if state.site != "camera":
		_step_works(state)
		_step_migrations(state)
		if state.ops.finale.is_empty():
			_step_incident(state)
		_staff_step(state)
		if not state.ops.rules.is_empty() or state.ops.get("eco",false):
			_rules_step(state)
	var m := compute()
	if bool(m["overload"]) and state.protect:
		_shed(state)
		m = compute()
	if bool(m["overload"]):
		# Un picco di carico ha superato il limite mentre il tempo scorreva.
		_trip(float(m["watts"]), "", _config_of(_safe_for_peaks()))
		_commit_events()
		return
	var margin: float = m["margin"]
	var delta := margin / 60.0
	if delta < 0.0 and state.balance + delta <= EPS:
		state.balance = 0.0
		state.insolvent = true
		if state.speed > 0:
			state.resume_speed = state.speed
		state.speed = 0
		_log(state, "insolvent", {})
		_commit_events()
		return
	if m.research > 0:
		state.ops.progress += float(m.research)
		var unit := float(content.economy.research.unit)
		while state.ops.progress >= unit:
			state.ops.progress -= unit
			state.ops.points += 1
	state.balance += delta
	state.stats["revenue"] = float(state.stats["revenue"]) + float(m["revenue"]) / 60.0
	state.stats["energy"] = float(state.stats["energy"]) + float(m["energy"]) / 60.0
	state.stats["fees"] = float(state.stats["fees"]) + float(m["fee"]) / 60.0
	_book(state, "revenue", float(m["revenue"]) / 60.0)
	_book(state, "energy", float(m["energy"]) / 60.0)
	_book(state, "fees", float(m["fee"]) / 60.0)
	_book(state, "rent", float(m["rent"]) / 60.0)
	state.stats["rent"] = float(state.stats["rent"]) + float(m["rent"]) / 60.0
	if state.rent_relief and margin >= float(SiteRules.site(content, state)["rent"]):
		state.rent_relief = false
		_log(state, "rent_back", {"amount": float(SiteRules.site(content, state)["rent"])})
	state.stats["best_margin"] = maxf(float(state.stats["best_margin"]), margin)
	if int(m["serving"]) > 0:
		state.stats["uptime_ticks"] = int(state.stats["uptime_ticks"]) + 1
	if state.ops.ups:
		var ups: Dictionary = content.economy.ups
		if external_outage(state):
			if not state.ops.protected.is_empty():
				state.ops.charge = maxf(0,float(state.ops.charge)-1.0/float(ups.duration))
		elif not state.tripped:
			state.ops.charge = minf(1,float(state.ops.charge)+1.0/float(ups.recharge))
	state.tick += 1
	if not bool(state.stats.get("first_credit", false)) and float(m["revenue"]) > 0.0:
		state.stats["first_credit"] = true
		_log(state, "first_credit", {"amount": delta})
	_step_heat(state, m)
	if not state.ops.finale.is_empty():
		_final_step(state,m)
	_step_contracts(state, m)
	if state.ops.continuity > 0:
		for c in state.contracts:
			if not c.has("standby") or c.state != "active" or c.has("mig"):
				continue
			c.down = 0 if m.hosts[c.host].on else int(c.get("down",0)) + 1
			if c.down >= 5 and m.hosts[c.standby].on:
				_swap(c)
				_log(state,"failover",{"host":c.host,"offer":c.offer})
	state.history.append(state.balance)
	while state.history.size() > GameState.HISTORY_LEN:
		state.history.pop_front()
	_update_stage(state)
	if state.objective_stage == STAGE_TWO_CLIENTS:
		if int(m["full_quality"]) >= int(content.economy["victory_clients"]):
			state.streak += 1
		else:
			state.streak = 0
		if state.streak >= int(content.economy["victory_streak_ticks"]):
			state.objective_stage = STAGE_DONE
			state.victory = true
			if state.speed > 0:
				state.resume_speed = state.speed
			state.speed = 0
			_log(state, "victory", {})
			_ensure_board(state)
	_step_board(state)
	_commit_events()


## Voce del registro giornaliero.
func _book(s: GameState, key: String, amount: float) -> void:
	var day := s.tick / day_len()
	if s.ledger.is_empty() or int(s.ledger[-1]["day"]) != day:
		s.ledger.append({"day": day, "revenue": 0.0, "jobs": 0.0, "energy": 0.0, "fees": 0.0, "penalties": 0.0, "purchases": 0.0, "rent": 0.0, "upkeep": 0.0})
		while s.ledger.size() > GameState.LEDGER_DAYS:
			s.ledger.pop_front()
	var e: Dictionary = s.ledger[-1]
	e[key] = float(e[key]) + amount


## Addebito una tantum, mai oltre il saldo disponibile. Restituisce quanto è stato pagato.
func _charge(s: GameState, amount: float) -> float:
	var paid := minf(s.balance, amount)
	s.balance -= paid
	s.stats["penalties"] = float(s.stats["penalties"]) + paid
	_book(s, "penalties", paid)
	return paid


func _reputation(s: GameState, change: float) -> void:
	s.reputation = clampf(s.reputation + change, 0.0, float(content.board["reputation_max"]))


## Manutenzioni e riparazioni: la macchina resta ferma, poi riparte da sola se era accesa.
func _step_works(s: GameState) -> void:
	for h in s.hosts:
		var w: Dictionary = h["work"]
		if w.is_empty():
			continue
		w["left"] = int(w["left"]) - 1
		if int(w["left"]) <= 0:
			h["work"] = {}
			h["wear"] = 0.0
			h["broken"] = false
			s.stats["repairs"] = int(s.stats["repairs"]) + 1
			_log(s, "serviced", {"host": h["id"]})


## Spostamenti: l'origine lavora finché il conto finisce, poi il servizio passa in un colpo solo.
func _step_migrations(s: GameState) -> void:
	for c in s.contracts:
		if not c.has("mig"):
			continue
		var to := str(c["mig"]["to"])
		if s.host(to).is_empty() or bool(s.host(to)["broken"]):
			c.erase("mig")
			_log(s, "move_failed", {"offer": c["offer"], "host": to})
			continue
		c["mig"]["left"] = int(c["mig"]["left"]) - 1
		if int(c["mig"]["left"]) <= 0:
			c["host"] = to
			c.erase("mig")
			_log(s, "moved", {"contract": c["id"], "offer": c["offer"], "host": to})


func _step_incident(s: GameState) -> void:
	var rules := content.incidents
	if not s.incident.is_empty():
		var start := int(s.incident["start"])
		var kind := str(s.incident["kind"])
		if s.tick == start:
			_log(s, "incident_start", {"kind": kind})
		elif s.tick >= start + int(rules["duration"]):
			_log(s, "incident_end", {"kind": kind})
			s.incident = {}
		return
	if s.incident_next < 0 or s.tick < s.incident_next:
		return
	s.incident_next = s.tick + int(rules["every_days"]) * day_len()
	var rng := RandomNumberGenerator.new()
	rng.seed = s.rng_seed
	rng.state = s.rng_state
	var kinds: Array = rules["kinds"].duplicate()
	if s.site == "dc" and not s.ops.finale and s.ops.regional:
		kinds.append("outage")
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	s.rng_state = rng.state
	if kind == "rush":
		# Commessa facoltativa: un rendering pagato il doppio, oltre ai posti della bacheca.
		if offer_feasible(s, "render", "job"):
			s.board_seq += 1
			s.board.append({
				"id": "rush_1#%d" % s.board_seq, "service": "render", "tier": "job", "rush": true, "pinned": true,
				"expires": s.tick + int(rules["rush_time"]), "pay": job_pay("render") * float(rules["rush_pay"]),
			})
			_log(s, "rush", {"amount": job_pay("render") * float(rules["rush_pay"])})
		return
	s.incident = {"kind": kind, "start": s.tick + int(rules["notice"])}
	_log(s, "incident_soon", {"kind": kind, "seconds": int(rules["notice"])})


## Protezione attiva: scollega prima le macchine che rendono meno, per ultime quelle segnate come essenziali.
func _shed(s: GameState) -> void:
	var m := compute(s)
	var order := s.hosts.filter(func(h: Dictionary) -> bool: return bool(m["hosts"][str(h["id"])]["on"]))
	var value := {}
	for h in order:
		value[str(h["id"])] = 100000.0 if bool(h["keep"]) else 0.0
	for c in s.contracts:
		if value.has(str(c["host"])):
			value[str(c["host"])] += contract_pay(c)
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var va: float = value[str(a["id"])]
		var vb: float = value[str(b["id"])]
		return va < vb if va != vb else str(a["id"]) < str(b["id"]))
	for h in order:
		if not bool(compute(s)["overload"]):
			return
		h["on"] = false
		_log(s, "shed", {"host": h["id"]})


func _step_heat(s: GameState, m: Dictionary) -> void:
	var hr := content.heat
	var wr := content.wear
	for i in s.zones.size():
		var z: Dictionary = s.zones[i]
		var t := float(z["t"]) + (float(m["zones"][i]["target"]) - float(z["t"])) / float(hr["inertia"])
		z["t"] = t
		z["wait"] = maxi(0, int(z["wait"]) - 1)
		if t >= float(hr["warn"]) and not bool(z["warned"]):
			z["warned"] = true
			_log(s, "heat_warn", {"zone": i})
		elif t < float(hr["warn"]) - 1.0:
			z["warned"] = false
		if t >= float(hr["throttle"]) and not bool(z["hot"]):
			z["hot"] = true
			_log(s, "heat_slow", {"zone": i})
		elif t < float(hr["recover"]) and bool(z["hot"]):
			z["hot"] = false
			_log(s, "heat_ok", {"zone": i})
		if t >= float(hr["halt"]) and int(z["wait"]) == 0:
			var worst := {}
			var top := 0.0
			for h in s.hosts:
				var hm: Dictionary = m["hosts"][str(h["id"])]
				if int(hm["zone"]) == i and bool(hm["on"]) and bool(h["on"]) and float(hm["watts"]) > top + EPS:
					worst = h
					top = float(hm["watts"])
			if not worst.is_empty():
				worst["on"] = false
				worst["halt"] = true
				z["wait"] = int(hr["halt_wait"])
				_log(s, "heat_halt", {"zone": i, "host": worst["id"]})
	if s.zones.is_empty():
		return
	for h in s.hosts:
		var hm: Dictionary = m["hosts"][str(h["id"])]
		if not bool(hm["on"]):
			continue
		var zone := int(hm["zone"])
		var hot := zone >= 0 and float(s.zones[zone]["t"]) > float(hr["throttle"])
		var use := minf(1.0, float(hm["cpu_req"]) / maxf(float(hm["cpu_total"]), EPS))
		var was := float(h["wear"])
		h["wear"] = minf(100.0, was + (float(wr["base"]) + float(wr["load"]) * use + (float(wr["hot"]) if hot else 0.0)) / 60.0)
		if was < float(wr["warn"]) and float(h["wear"]) >= float(wr["warn"]):
			_log(s, "wear_warn", {"host": h["id"]})
		if float(h["wear"]) >= 100.0 - EPS and not bool(h["broken"]):
			h["broken"] = true
			_log(s, "broken", {"host": h["id"]})


func _step_contracts(s: GameState, m: Dictionary) -> void:
	for c in s.contracts:
		if is_sla(c):
			c["q_sum"] = float(c["q_sum"]) + float(m["contracts"][str(c["id"])]["quality"])
			c["q_ticks"] = int(c["q_ticks"]) + 1
	for c in s.contracts.duplicate():
		if is_job(c):
			_step_job(s, c, float(m["contracts"][str(c["id"])]["quality"]))
		elif is_sla(c) and is_leader(c, s):
			var all := members(c, s)
			var q := 0.0
			for x in all:
				q += float(m["contracts"][str(x["id"])]["quality"])
			_step_sla(s, c, all, q / float(all.size()))


func _step_job(s: GameState, c: Dictionary, q: float) -> void:
	var job: Dictionary = content.services[str(c["service"])]["job"]
	c["units"] = float(c["units"]) + q
	if float(c["units"]) >= float(job["units"]) - EPS:
		var pay := float(c["pay"])
		s.balance += pay
		s.stats["revenue"] = float(s.stats["revenue"]) + pay
		s.stats["jobs_done"] = int(s.stats["jobs_done"]) + 1
		_book(s, "jobs", pay)
		s.contracts.erase(c)
		_reputation(s, float(content.board["job_pass"]))
		_log(s, "job_done", {"offer": c["offer"], "amount": pay, "rep": float(content.board["job_pass"])})
	elif s.tick - int(c["signed_tick"]) >= int(job["deadline"]):
		s.contracts.erase(c)
		_log(s, "job_failed", {"offer": c["offer"]})


func _step_sla(s: GameState, c: Dictionary, all: Array, q: float) -> void:
	var rules := content.board
	var pk := next_peak(c, s.tick)
	if not pk.is_empty() and int(pk["start"]) - s.tick == int(rules["peak_notice"]) and str(c["state"]) == "active":
		_log(s, "peak_soon", {"offer": c["offer"], "seconds": int(rules["peak_notice"])})
	# Un picco superato senza scendere sotto la qualità richiesta vale reputazione.
	if peak_active(c, s.tick - 1):
		c["pk_min"] = minf(float(c.get("pk_min", 1.0)), q)
		if not peak_active(c, s.tick):
			if float(c["pk_min"]) >= float(c["required"]) - EPS:
				s.stats["peaks_ok"] = int(s.stats["peaks_ok"]) + 1
				_reputation(s, float(rules["peak_pass"]))
				_log(s, "peak_ok", {"offer": c["offer"], "rep": float(rules["peak_pass"])})
			c.erase("pk_min")
	if int(c["q_ticks"]) < day_len():
		if not bool(c["renew"]) and day_len() - int(c["q_ticks"]) + (int(c["days"]) - int(c["blocks"]) - 1) * day_len() == 60:
			_log(s, "ending_soon", {"offer": c["offer"], "seconds": 60})
		return
	var avg := _q_sum(c, s) / float(day_len())
	for x in all:
		x["q_sum"] = 0.0
		x["q_ticks"] = 0
		x["blocks"] = int(x["blocks"]) + 1
	if avg >= float(c["required"]) - EPS:
		var gain := pass_gain(s)
		c["fails"] = 0
		s.stats["blocks_ok"] = int(s.stats["blocks_ok"]) + 1
		_reputation(s, gain)
		_log(s, "block_ok", {"offer": c["offer"], "quality": avg, "rep": gain})
	else:
		c["fails"] = int(c["fails"]) + 1
		c.failed_day = true
		s.stats["blocks_failed"] = int(s.stats["blocks_failed"]) + 1
		_reputation(s, -float(rules["block_fail"]))
		var paid := _charge(s, penalty_of(c))
		_log(s, "block_failed", {"offer": c["offer"], "quality": avg, "rep": -float(rules["block_fail"]), "amount": paid})
		if int(c["fails"]) >= int(rules["fails_to_close"]):
			_drop(s, all)
			_log(s, "terminated", {"offer": c["offer"]})
			return
	if int(c["blocks"]) < int(c["days"]):
		return
	if c.tier == "critical" and c.fails == 0 and not c.get("failed_day",false):
		s.ops.completed = int(s.ops.get("completed",0)) + 1
		s.ops.revision += 1
	c.erase("failed_day")
	if str(c["tier"]) == "premium" and int(c["fails"]) == 0:
		s.stats["premium_done"] = int(s.stats["premium_done"]) + 1
	if bool(c["renew"]):
		for x in all:
			x["blocks"] = 0
		_log(s, "renewed", {"offer": c["offer"]})
	else:
		_drop(s, all)
		_log(s, "expired", {"offer": c["offer"]})


func _drop(s: GameState, all: Array) -> void:
	for x in all:
		s.contracts.erase(x)


## Configurazione che regge anche i picchi: prima Eco, poi spegnendo le macchine più recenti.
func _safe_for_peaks() -> GameState:
	var s := state.duplicate_state()
	for step_kind: String in ["eco", "off"]:
		for i in range(s.hosts.size() - 1, -1, -1):
			if float(compute(s)["peak_watts"]) <= s.power_limit_w + EPS:
				return s
			if step_kind == "eco":
				s.hosts[i]["profile"] = "eco"
			else:
				s.hosts[i]["on"] = false
	return s


# ---------------------------------------------------------------- comandi

func execute(cmd: Dictionary) -> Dictionary:
	_staged.clear()
	var kind: String = str(cmd.get("type", ""))
	var res: Dictionary
	if CONFIG_COMMANDS.has(kind):
		res = _execute_config(cmd)
	else:
		match kind:
			"speed":
				res = _cmd_speed(cmd)
			"rename":
				res = _cmd_rename(cmd)
			"restore_safe":
				res = _cmd_restore_safe()
			"minimal_restart":
				res = _cmd_minimal_restart()
			"continue":
				res = _cmd_continue()
			"pin":
				res = _cmd_pin(cmd)
			"renew":
				res = _cmd_renew(cmd)
			_:
				res = _fail("err.invalid")
	if bool(res.get("ok", false)):
		_commit_events()
	else:
		_staged.clear()
	return res


## Anteprima su una copia dello stato: non cambia saldo, eventi né generatore casuale.
func preview(cmd: Dictionary) -> Dictionary:
	var copy := Simulation.new(content, state.duplicate_state())
	var c := cmd.duplicate(true)
	c["force"] = false
	var before := compute()
	var res := copy.execute(c)
	var out := {"ok": res.get("ok", false), "error": res.get("error", ""), "result": res, "before": before}
	if bool(res.get("ok", false)):
		out["after"] = compute(_settled(copy.state))
		out["state_after"] = copy.state
	elif res.has("after"):
		out["after"] = res["after"]
	return out


func _fail(key: String, extra: Dictionary = {}) -> Dictionary:
	var d := {"ok": false, "error": key}
	d.merge(extra)
	return d


func _execute_config(cmd: Dictionary) -> Dictionary:
	if state.tripped:
		return _fail("err.tripped")
	var force := bool(cmd.get("force", false))
	var before := compute(_settled(state))
	var clone := state.duplicate_state()
	var res := _apply(clone, cmd)
	if not bool(res.get("ok", false)):
		return res
	var after := compute(_settled(clone))
	var now := compute(clone)
	var grows := float(now["watts"]) > float(compute(state)["watts"]) + EPS
	# Il limite vale anche per i picchi già previsti e per gli spostamenti in corso.
	var peak_over := not bool(now["overload"]) and float(after["peak_watts"]) > clone.power_limit_w + EPS and float(after["peak_watts"]) > float(before["peak_watts"]) + EPS
	if (bool(now["overload"]) and grows) or (peak_over and not force):
		var reading: float = after["peak_watts"] if peak_over else now["watts"]
		var info := {
			"watts": reading, "limit": clone.power_limit_w,
			"excess": reading - clone.power_limit_w, "host": res.get("host", ""),
			"before": before, "after": after, "peak": peak_over,
		}
		if not force:
			return _fail("err.overload", info)
		var safe := _config_of(state)
		state.apply_dict(clone.to_dict())
		_trip(float(now["watts"]), str(res.get("host", "")), safe)
		res["tripped"] = true
		res.merge(info)
		return res
	state.apply_dict(clone.to_dict())
	_update_stage(state)
	if state.insolvent and float(compute()["margin"]) > 0.0:
		state.insolvent = false
		_log(state, "solvent", {})
	return res


func _apply(s: GameState, cmd: Dictionary) -> Dictionary:
	var kind: String = str(cmd.get("type", ""))
	match kind:
		"ops":
			if s.site not in ["hall","dc"]:
				return _fail("err.needs")
			s.ops.revision += 1
			return _operations(s, cmd)
		"cool_move":
			var dest := int(cmd.get("zone", -1))
			if dest < 0 or dest >= s.zones.size() or SiteRules.cooling_in(s, dest).size() >= int(content.heat["units_per_zone"]):
				return _fail("err.no_slot")
			for u in s.cooling:
				if u.id == cmd.get("id") and u.zone != dest:
					u.zone = dest
					return {"ok": true}
			return _fail("err.invalid")
		"power":
			var h := s.host(str(cmd.get("host", "")))
			if h.is_empty():
				return _fail("err.host_unknown")
			var on := bool(cmd.get("on", true))
			if bool(h["on"]) == on:
				return _fail("err.same_state")
			if on:
				if bool(h["broken"]):
					return _fail("err.broken")
				var zone := SiteRules.zone_of(content, s, h)
				if bool(h["halt"]) and zone >= 0 and float(s.zones[zone]["t"]) >= float(content.heat["recover"]):
					return _fail("err.hot")
				h["halt"] = false
			h["on"] = on
			_log(s, "power_on" if on else "power_off", {"host": h["id"]})
			return {"ok": true, "host": h["id"]}
		"profile":
			var h := s.host(str(cmd.get("host", "")))
			if h.is_empty():
				return _fail("err.host_unknown")
			var p: String = str(cmd.get("profile", ""))
			if not content.profiles.has(p):
				return _fail("err.invalid")
			if str(h["profile"]) == p:
				return _fail("err.same_state")
			h["profile"] = p
			h.erase("auto_eco")
			_log(s, "profile", {"host": h["id"], "profile": p})
			return {"ok": true, "host": h["id"]}
		"sign":
			return _apply_sign(s, str(cmd.get("offer", "")), str(cmd.get("host", "")))
		"suspend":
			var c := s.contract(str(cmd.get("contract", "")))
			if c.is_empty():
				return _fail("err.contract_unknown")
			if str(c["state"]) != "active":
				return _fail("err.same_state")
			for x in members(c, s):
				x["state"] = "suspended"
				x.erase("mig")
			_log(s, "suspended", {"contract": c["id"], "offer": c["offer"]})
			return {"ok": true, "host": c["host"]}
		"resume":
			var c := s.contract(str(cmd.get("contract", "")))
			if c.is_empty():
				return _fail("err.contract_unknown")
			if str(c["state"]) != "suspended":
				return _fail("err.same_state")
			for x in members(c, s):
				var err := _fit_error(s, str(x["host"]), str(x["service"]), true, str(x["id"]))
				if not err.is_empty():
					return _fail(err)
				x["state"] = "active"
			_log(s, "resumed", {"contract": c["id"], "offer": c["offer"]})
			return {"ok": true, "host": c["host"]}
		"close":
			var c := s.contract(str(cmd.get("contract", "")))
			if c.is_empty():
				return _fail("err.contract_unknown")
			_drop(s, members(c, s))
			if is_sla(c):
				var paid := _charge(s, exit_cost(c))
				_reputation(s, -float(content.board["exit_reputation"]))
				_log(s, "withdrawn", {"offer": c["offer"], "amount": paid, "rep": -float(content.board["exit_reputation"])})
			else:
				_log(s, "closed", {"contract": c["id"], "offer": c["offer"]})
			return {"ok": true, "host": c["host"]}
		"move":
			var c := s.contract(str(cmd.get("contract", "")))
			if c.is_empty():
				return _fail("err.contract_unknown")
			var target: String = str(cmd.get("host", ""))
			if s.host(target).is_empty():
				return _fail("err.host_unknown")
			if c.has("standby") and target == c.standby and not c.has("mig"):
				if not compute(s).hosts[target].on:
					return _fail("err.replica")
				_swap(c)
				return {"ok":true,"host":target}
			if str(c["host"]) == target or c.has("mig"):
				return _fail("err.same_state")
			if c.has("standby") and s.ops.continuity < 2 and is_remote(s,target) != is_remote(s,c.standby):
				return _fail("err.replica")
			if bool(s.host(target)["broken"]):
				return _fail("err.broken")
			var err := _fit_error(s, target, str(c["service"]), str(c["state"]) == "active", str(c["id"]))
			if not err.is_empty():
				return _fail(err)
			if s.site != "camera" and str(c["state"]) == "active":
				c["mig"] = {"to": target, "left": int(content.site_rules["migration_s"])}
				_log(s, "moving", {"offer": c["offer"], "host": target, "seconds": int(content.site_rules["migration_s"])})
				return {"ok": true, "host": target}
			c["host"] = target
			_log(s, "moved", {"contract": c["id"], "offer": c["offer"], "host": target})
			return {"ok": true, "host": target}
		"replace":
			var c := s.contract(str(cmd.get("contract", "")))
			if c.is_empty():
				return _fail("err.contract_unknown")
			# La sostituzione gratuita vale solo per i clienti iniziali.
			if c.has("tier"):
				return _fail("err.invalid")
			var offer_id: String = str(cmd.get("offer", ""))
			var host_id: String = str(c["host"])
			s.contracts.erase(c)
			var r := _apply_sign(s, offer_id, host_id, false)
			if not bool(r.get("ok", false)):
				return r
			_log(s, "replaced", {"old": c["offer"], "offer": offer_id, "host": host_id})
			return r
		"buy":
			return _apply_buy(s, cmd)
		"sell":
			return _apply_sell(s, str(cmd.get("id", "")))
		"place":
			return _apply_place(s, cmd)
		"service":
			return _apply_service(s, str(cmd.get("host", "")))
		"relocate":
			return _apply_relocate(s)
		"protect":
			if s.site == "camera":
				return _fail("err.invalid")
			s.protect = bool(cmd.get("value", true))
			return {"ok": true}
		"keep":
			var h := s.host(str(cmd.get("host", "")))
			if h.is_empty():
				return _fail("err.host_unknown")
			h["keep"] = bool(cmd.get("value", true))
			return {"ok": true}
	return _fail("err.invalid")


func _apply_sign(s: GameState, offer_id: String, host_id: String, log_it: bool = true) -> Dictionary:
	if not offer_available(offer_id, s):
		return _fail("err.offer_unavailable")
	var h := s.host(host_id)
	if h.is_empty():
		return _fail("err.host_unknown")
	var o := find_offer(offer_id, s)
	var service: String = str(o["service"])
	if o.has("count"):
		return _sign_pack(s, o, host_id)
	var err := _fit_error(s, host_id, service, true, "")
	if not err.is_empty():
		return _fail(err)
	if bool(h["broken"]):
		return _fail("err.broken")
	var cid := "c%d" % s.next_id
	s.next_id += 1
	var c := {
		"id": cid, "offer": offer_id, "service": service, "host": host_id,
		"state": "active", "signed_tick": s.tick,
	}
	if o.has("tier"):
		c["tier"] = str(o["tier"])
		c["pay"] = float(o["pay"])
		if is_job(c):
			c["units"] = 0.0
		else:
			c.merge({"days": int(o["days"]), "required": float(o["required"]), "q_sum": 0.0, "q_ticks": 0, "blocks": 0, "fails": 0, "renew": false})
		s.board.erase(o)
	s.contracts.append(c)
	if c.get("tier","") == "critical":
		if not tier_unlocked(s,"critical") or not reserve(s,c):
			return _fail("err.replica")
	if not s.clock_started:
		s.clock_started = true
		s.speed = 1
		s.resume_speed = 1
		s.accumulator = 0.75
	if log_it:
		_log(s, "signed", {"contract": cid, "offer": offer_id, "host": host_id})
	return {"ok": true, "host": host_id, "contract": cid}


## Distribuisce le istanze del pacchetto: prima la macchina scelta, poi quelle con più CPU libera.
func _sign_pack(s: GameState, o: Dictionary, first: String) -> Dictionary:
	var service := str(o["service"])
	var need := float(content.services[service]["cpu"])
	var m := compute(_settled(s))
	var room := {}
	for h in s.hosts:
		var hm: Dictionary = m["hosts"][str(h["id"])]
		if bool(hm["on"]):
			room[str(h["id"])] = float(hm["cpu_cap"]) - float(hm["cpu_req"])
	var group := "g%d" % s.next_id
	var lead := "c%d" % s.next_id
	for i in int(o["count"]):
		var best := ""
		for hid: String in room:
			if float(room[hid]) + EPS < need or not _fit_error(s, hid, service, true, "").is_empty():
				continue
			if hid == first:
				best = hid
				break
			if best.is_empty() or float(room[hid]) > float(room[best]) + EPS:
				best = hid
		if best.is_empty():
			return _fail("err.pack_room")
		room[best] = float(room[best]) - need
		s.contracts.append({
			"id": "c%d" % s.next_id, "offer": o["id"], "service": service, "host": best, "state": "active", "signed_tick": s.tick,
			"tier": str(o["tier"]), "pay": float(o["pay"]), "days": int(o["days"]), "required": float(o["required"]),
			"q_sum": 0.0, "q_ticks": 0, "blocks": 0, "fails": 0, "renew": false, "group": group, "group_n": int(o["count"]), "part": i + 1,
		})
		s.next_id += 1
	s.board.erase(o)
	_log(s, "signed", {"contract": lead, "offer": o["id"], "host": first})
	return {"ok": true, "host": first, "contract": lead}


# ---------------------------------------------------------------- acquisti e sede

func shop_items(s: GameState = null) -> Array:
	if s == null:
		s = state
	var items: Array = (SiteRules.site(content, s)["shop"] as Array).duplicate()
	if s.board_next >= 0:
		items.append("ad")
	return items


func ads_today(s: GameState) -> int:
	return s.ads if s.ads_day == s.tick / day_len() else 0


## Prezzo attuale: i livelli di corrente e rete raddoppiano a ogni acquisto.
func price_of(item: String, s: GameState = null) -> float:
	if s == null:
		s = state
	if item in ["power_level", "net_level"]:
		var lv := int(s.levels[item.get_slice("_", 0)])
		return float(SiteRules.site(content, s)["price"]) * float(content.site_rules["level_price_share"]) * pow(2.0, lv)
	if item == "ad":
		# Ogni annuncio nello stesso giorno costa il doppio del precedente.
		return float(SiteRules.site(content, s)["ad"]) * pow(2.0, ads_today(s))
	return content.item_price(item)


## "" se l'articolo ha ancora posto, altrimenti la chiave del motivo.
func buy_block(item: String, s: GameState = null) -> String:
	if s == null:
		s = state
	if not shop_items(s).has(item):
		return "err.invalid"
	if item == "ad":
		return ""
	if content.upgrades.has(item):
		return "err.owned" if s.upgrades.has(item) else ""
	if item in ["power_level", "net_level"]:
		return "err.level_max" if int(s.levels[item.get_slice("_", 0)]) >= int(content.site_rules["level_max"]) else ""
	if SiteRules.spots(content, s, item).is_empty():
		if content.cooling.has(item):
			return "err.no_zone"
		return "err.no_rack" if content.machines.has(item) and int(content.machines[item]["units"]) > 0 else "err.no_slot"
	return ""


## Capacità della sede dopo il prossimo livello.
func next_level_value(item: String, s: GameState = null) -> float:
	if s == null:
		s = state
	var key := "power_limit_w" if item == "power_level" else "bandwidth_mbps"
	var lv := int(s.levels[item.get_slice("_", 0)]) + 1
	var base := float(SiteRules.site(content, s)[key])
	var now := s.power_limit_w if item == "power_level" else s.bandwidth_mbps
	return maxf(now, base * (1.0 + float(content.site_rules["level_gain"]) * float(lv)))


func _apply_buy(s: GameState, cmd: Dictionary) -> Dictionary:
	var item := str(cmd.get("item", ""))
	var part := content.parts.has(item)
	var h := {}
	if part:
		h = s.host(str(cmd.get("host", "")))
		if h.is_empty() or s.site == "camera":
			return _fail("err.invalid")
		if int(h["ram_up"]) + int(h["ssd_up"]) >= content.parts_max:
			return _fail("err.parts_max")
		if bool(h["on"]):
			return _fail("err.must_be_off")
	else:
		var why := buy_block(item, s)
		if not why.is_empty():
			return _fail(why)
	var price := price_of(item, s)
	if s.balance + EPS < price:
		return _fail("err.no_funds", {"missing": price - s.balance})
	var spot := {}
	if content.machines.has(item) or content.cooling.has(item) or item == "rack":
		var spots := SiteRules.spots(content, s, item)
		spot = best_spot(item, s)
		for key: String in ["cell", "rack", "zone"]:
			if cmd.has(key):
				spot = {}
				for x: Dictionary in spots:
					if x.has(key) and x[key] == cmd[key]:
						spot = x
				if spot.is_empty():
					return _fail("err.spot_taken")
	s.balance = maxf(0.0, s.balance - price)
	_book(s, "purchases", price)
	var host_id := ""
	if content.machines.has(item):
		var n := 1
		while not s.host("h%d" % n).is_empty():
			n += 1
		host_id = "h%d" % n
		var nh := GameState.new_host(host_id, item, int(spot.get("cell", 0)), price)
		if spot.has("rack"):
			nh["rack"] = spot["rack"]
			nh["unit"] = SiteRules.free_unit(content, s, str(spot["rack"]), int(content.machines[item]["units"]))
		s.hosts.append(nh)
		if s.site != "camera" and not s.tripped:
			# Fuori dalla camera la macchina arriva accesa, se la corrente basta.
			nh["on"] = true
			if float(compute(s)["peak_watts"]) > s.power_limit_w + EPS:
				nh["on"] = false
	elif item == "rack":
		s.racks.append({"id": _free_id("r", s.racks), "cell": int(spot["cell"]), "paid": price})
	elif content.cooling.has(item):
		s.cooling.append({"id": _free_id("k", s.cooling), "kind": item, "zone": int(spot["zone"]), "paid": price})
	elif part:
		h[item + "_up"] = int(h[item + "_up"]) + 1
		h["paid"] = float(h["paid"]) + price
	elif item == "ad":
		s.ads = ads_today(s) + 1
		s.ads_day = s.tick / day_len()
		for o in s.board.duplicate():
			if not bool(o["pinned"]):
				s.board.erase(o)
		_fill_board(s)
	elif item == "power_level":
		s.power_limit_w = next_level_value(item, s)
		s.levels["power"] = int(s.levels["power"]) + 1
	elif item == "net_level":
		s.bandwidth_mbps = next_level_value(item, s)
		s.levels["net"] = int(s.levels["net"]) + 1
	else:
		s.upgrades.append(item)
		var up: Dictionary = content.upgrades[item]
		if up.has("power_limit_w"):
			s.power_limit_w = maxf(s.power_limit_w, float(up["power_limit_w"]))
		if up.has("bandwidth_mbps"):
			s.bandwidth_mbps = maxf(s.bandwidth_mbps, float(up["bandwidth_mbps"]))
	_log(s, "bought", {"item": item, "price": price, "host": host_id})
	return {"ok": true, "item": item, "host": host_id}


func _free_id(prefix: String, list: Array) -> String:
	var n := 1
	while list.any(func(x: Dictionary) -> bool: return str(x["id"]) == "%s%d" % [prefix, n]):
		n += 1
	return "%s%d" % [prefix, n]


## Posto consigliato: la zona che a regime resterà più fresca.
func best_spot(item: String, s: GameState = null) -> Dictionary:
	if s == null:
		s = state
	var spots := SiteRules.spots(content, s, item)
	if spots.is_empty():
		return {}
	var m := compute(s)
	var best: Dictionary = spots[0]
	var best_t := INF
	for x: Dictionary in spots:
		var zone: int = x["zone"] if x.has("zone") else SiteRules.zone_of_cell(content, s, int(x["cell"]) if x.has("cell") else int(s.rack(str(x["rack"]))["cell"]))
		if zone < 0:
			return x
		var t := float(m["zones"][zone]["it"]) - float(m["zones"][zone]["cooling"])
		# Il raffreddamento va dove serve di più, le macchine dove c'è più margine.
		if content.cooling.has(item):
			t = -t
		elif item == "rack":
			# I rack si dividono fra le zone: due vicini si scalderebbero a vicenda.
			t = float(m["zones"][zone]["it"])
			for r in s.racks:
				if SiteRules.zone_of_cell(content, s, int(r["cell"])) == zone:
					t += 2000.0
		if t < best_t - EPS:
			best_t = t
			best = x
	return best


func resale_of(thing: Dictionary) -> float:
	return floorf(float(thing.get("paid", 0.0)) * float(content.site_rules["resale"]))


func _apply_sell(s: GameState, id: String) -> Dictionary:
	if s.site == "camera":
		return _fail("err.invalid")
	var list: Array = []
	var what := ""
	if not s.host(id).is_empty():
		if s.ops.queue.has(id):
			return _fail("err.queued")
		if bool(s.host(id)["starter"]):
			return _fail("err.keepsake")
		for c in s.contracts:
			if c.get("standby","") == id or str(c["host"]) == id or str((c.get("mig", {}) as Dictionary).get("to", "")) == id:
				return _fail("err.has_data")
		if not (s.host(id)["work"] as Dictionary).is_empty():
			return _fail("err.working")
		s.ops.protected.erase(id)
		list = s.hosts
		what = str(s.host(id)["model"])
	elif not s.rack(id).is_empty():
		if SiteRules.used_units(content, s, id) > 0:
			return _fail("err.rack_full")
		list = s.racks
		what = "rack"
	else:
		list = s.cooling
	for x in list:
		if str(x["id"]) == id:
			if what.is_empty():
				what = str(x["kind"])
			var back := resale_of(x)
			s.balance += back
			_book(s, "purchases", -back)
			list.erase(x)
			_log(s, "sold", {"item": what, "amount": back})
			return {"ok": true}
	return _fail("err.invalid")


## Riordino gratuito di una macchina spenta.
func _apply_place(s: GameState, cmd: Dictionary) -> Dictionary:
	var h := s.host(str(cmd.get("host", "")))
	if h.is_empty():
		return _fail("err.host_unknown")
	if h.get("remote",false):
		return _fail("err.invalid")
	if bool(h["on"]):
		return _fail("err.must_be_off")
	if not (h["work"] as Dictionary).is_empty():
		return _fail("err.working")
	var units := SiteRules.units_of(content, h)
	if units > 0:
		var rid := str(cmd.get("rack", ""))
		if s.rack(rid).is_empty():
			return _fail("err.invalid")
		var u := SiteRules.free_unit(content, s, rid, units, str(h["id"]))
		if u < 0:
			return _fail("err.spot_taken")
		h["rack"] = rid
		h["unit"] = u
	else:
		var cell := int(cmd.get("cell", -1))
		if not SiteRules.free_cells(content, s).has(cell):
			return _fail("err.spot_taken")
		h["slot"] = cell
	_log(s, "placed", {"host": h["id"]})
	return {"ok": true, "host": h["id"]}


func service_cost(h: Dictionary) -> float:
	if bool(h["starter"]):
		return 0.0
	var share: float = content.wear["repair_share"] if bool(h["broken"]) else content.wear["service_share"]
	return roundf(float(content.machines[str(h["model"])]["price"]) * share)


func service_time(h: Dictionary) -> int:
	var normal := int(content.wear["repair_s"]) if bool(h["broken"]) or bool(h["starter"]) else int(content.wear["service_s"])
	return ceili(normal * 0.5) if state.ops.operations >= 2 else normal


func _apply_service(s: GameState, hid: String) -> Dictionary:
	var h := s.host(hid)
	if h.is_empty():
		return _fail("err.host_unknown")
	if s.site == "camera" or float(h["wear"]) < 1.0:
		return _fail("err.invalid")
	if not (h["work"] as Dictionary).is_empty():
		return _fail("err.working")
	var cost := service_cost(h)
	if s.balance + EPS < cost:
		return _fail("err.no_funds", {"missing": cost - s.balance})
	s.balance -= cost
	_book(s, "upkeep", cost)
	h["work"] = {"left": service_time(h), "repair": bool(h["broken"])}
	_log(s, "service", {"host": hid, "price": cost, "seconds": service_time(h)})
	return {"ok": true, "host": hid}


## Requisiti della prossima sede: {site, price, clients:{have,need}, reputation:{have,need}, ready}. Vuoto se non esiste.
func occupied(s: GameState) -> int:
	return s.racks.filter(func(r: Dictionary) -> bool: return SiteRules.used_units(content, s, r.id) > 0).size()


func relocation() -> Dictionary:
	var to := SiteRules.next_site(content, state)
	if to.is_empty() or not state.victory:
		return {}
	var d: Dictionary = content.sites[to]
	var needs: Dictionary = d["needs"]
	var active := _active_services(state)
	var racks := int(content.site_rules.goal_racks) if to == "dc" else 0
	var have := occupied(state)
	return {
		"site": to, "price": float(d["price"]),
		"clients": {"have": active, "need": int(needs["clients"])},
		"reputation": {"have": state.reputation, "need": float(needs["reputation"])},
		"racks": {"need": racks, "have": have},
		"ready": have >= racks and active >= int(needs["clients"]) and state.reputation + EPS >= float(needs["reputation"]),
	}


func _active_services(s: GameState) -> int:
	return s.contracts.filter(func(c: Dictionary) -> bool: return str(c["state"]) == "active").size()


func _apply_relocate(s: GameState) -> Dictionary:
	var to := SiteRules.next_site(content, s)
	if to.is_empty() or not s.victory:
		return _fail("err.invalid")
	var d: Dictionary = content.sites[to]
	if to == "dc" and occupied(s) < int(content.site_rules.goal_racks):
		return _fail("err.needs")
	if _active_services(s) < int(d["needs"]["clients"]) or s.reputation + EPS < float(d["needs"]["reputation"]):
		return _fail("err.needs")
	var price := float(d["price"])
	if s.balance + EPS < price:
		return _fail("err.no_funds", {"missing": price - s.balance})
	s.balance = maxf(0.0, s.balance - price)
	_book(s, "purchases", price)
	s.site = to
	s.zones = SiteRules.fresh_zones(content, to)
	s.levels = {"power": 0, "net": 0}
	# Vale la dotazione migliore fra la sede nuova e quella già pagata.
	s.power_limit_w = maxf(s.power_limit_w, float(d["power_limit_w"]))
	s.bandwidth_mbps = maxf(s.bandwidth_mbps, float(d["bandwidth_mbps"]))
	s.incident = {}
	s.incident_next = s.tick + int(content.incidents["every_days"]) * day_len()
	_log(s, "relocated", {"site": to, "price": price})
	_fill_board(s)
	return {"ok": true, "site": to}


## Prossimo traguardo dopo la camera: {key, have, need}.
func next_goal() -> Dictionary:
	var r := relocation()
	var st := state
	if not r.is_empty():
		if int(r.racks.have) < int(r.racks.need):
			return {"key":"racks", "have":r.racks.have, "need":r.racks.need}
		if int(r["clients"]["have"]) < int(r["clients"]["need"]):
			return {"key": "clients", "have": float(r["clients"]["have"]), "need": float(r["clients"]["need"])}
		if float(r["reputation"]["have"]) + EPS < float(r["reputation"]["need"]):
			return {"key": "reputation", "have": float(r["reputation"]["have"]), "need": float(r["reputation"]["need"])}
		return {"key": "site_" + str(r["site"]), "have": minf(st.balance, float(r["price"])), "need": float(r["price"])}
	if st.site == "dc":
		var key := "critical" if st.ops.continuity > 0 else "research"
		if st.ops.regional:
			key = "free" if st.ops.won else "final"
		return {"key":key,"have":minf(2,st.ops.completed),"need":2.0}
	var full := 0
	for k in st.racks:
		if SiteRules.used_units(content, st, str(k["id"])) > 0:
			full += 1
	var want := int(content.site_rules["goal_racks"])
	if full < want:
		return {"key": "racks", "have": float(full), "need": float(want)}
	if st.reputation + EPS < float(content.site_rules["goal_reputation"]):
		return {"key": "reputation", "have": st.reputation, "need": float(content.site_rules["goal_reputation"])}
	return {"key": "free", "have": 0.0, "need": 0.0}


## "" se il servizio entra nell'host, altrimenti la chiave d'errore.
func _fit_error(s: GameState, host_id: String, service: String, needs_ram: bool, exclude: String) -> String:
	var h := s.host(host_id)
	var svc: Dictionary = content.services[service]
	var ram := 0.0
	var disk := 0.0
	for c in s.contracts:
		# Uno spostamento in corso occupa già il posto di arrivo.
		var here: bool = c.get("standby","") == host_id or str(c["host"]) == host_id or str((c.get("mig", {}) as Dictionary).get("to", "")) == host_id
		if not here or str(c["id"]) == exclude:
			continue
		var cs: Dictionary = content.services[str(c["service"])]
		disk += float(cs["disk"])
		if str(c["state"]) == "active" or c.get("standby","") == host_id:
			ram += float(cs["ram"])
	if needs_ram and ram + float(svc["ram"]) > SiteRules.ram_of(content, h) + EPS:
		return "err.ram"
	if disk + float(svc["disk"]) > SiteRules.disk_of(content, h) + EPS:
		return "err.disk"
	return ""


func fit_error(host_id: String, service: String) -> String:
	return _fit_error(state, host_id, service, true, "")


func _config_of(s: GameState) -> Dictionary:
	var hs: Array = []
	for h in s.hosts:
		hs.append({"id": h["id"], "on": h["on"], "profile": h["profile"]})
	return {"hosts": hs, "contracts": s.contracts.duplicate(true), "board": s.board.duplicate(true)}


func _trip(watts: float, host_id: String, safe: Dictionary) -> void:
	state.tripped = true
	state.trip_reading_w = watts
	state.trip_host = host_id
	state.safe_config = safe
	for h in state.hosts:
		if not h.get("remote",false):
			h["on"] = false
	if state.speed > 0:
		state.resume_speed = state.speed
		# Fuori dalla camera il tempo non si ferma, ma rallenta per lasciar reagire.
		state.speed = 0 if state.site == "camera" else 1
	state.stats["trips"] = int(state.stats["trips"]) + 1
	_log(state, "trip", {"watts": watts, "limit": state.power_limit_w, "host": host_id})


func _cmd_restore_safe() -> Dictionary:
	if not state.tripped:
		return _fail("err.invalid")
	var safe := state.safe_config
	var by_id := {}
	for sh in safe.get("hosts", []):
		by_id[str(sh["id"])] = sh
	for h in state.hosts:
		if h.get("remote",false):
			continue
		var sh: Dictionary = by_id.get(str(h["id"]), {})
		h["on"] = bool(sh.get("on", false))
		h["profile"] = str(sh.get("profile", h["profile"]))
	state.tripped = false
	if state.site == "camera":
		state.contracts = (safe.get("contracts", []) as Array).duplicate(true)
		if safe.has("board"):
			state.board = (safe["board"] as Array).duplicate(true)
	else:
		# Ripartenza graduale: il tempo è passato, quindi si riaccende solo ciò che il contatore regge adesso.
		for i in range(state.hosts.size() - 1, -1, -1):
			if float(compute()["peak_watts"]) <= state.power_limit_w + EPS:
				break
			if not state.hosts[i].get("remote",false):
				state.hosts[i]["on"] = false
	state.safe_config = {}
	state.speed = maxi(1, state.resume_speed) if state.clock_started else 0
	_log(state, "restored", {})
	return {"ok": true}


func _cmd_speed(cmd: Dictionary) -> Dictionary:
	var v := int(cmd.get("value", -1))
	if not [0, 1, 3].has(v):
		return _fail("err.invalid")
	if v > 0:
		if not state.clock_started:
			return _fail("err.clock_not_started")
		if state.tripped and state.site == "camera":
			return _fail("err.tripped")
		if state.insolvent:
			return _fail("err.insolvent")
		if state.victory and not state.victory_ack:
			return _fail("err.invalid")
		state.resume_speed = v
	state.speed = v
	return {"ok": true}


func _cmd_rename(cmd: Dictionary) -> Dictionary:
	var h := state.host(str(cmd.get("host", "")))
	if h.is_empty():
		return _fail("err.host_unknown")
	var n := str(cmd.get("name", "")).strip_edges().strip_escapes()
	if n.length() > 24:
		n = n.substr(0, 24)
	h["name"] = n
	return {"ok": true, "host": h["id"]}


func _cmd_continue() -> Dictionary:
	if not state.victory or state.victory_ack:
		return _fail("err.invalid")
	state.victory_ack = true
	state.speed = maxi(1, state.resume_speed)
	return {"ok": true}


## Tiene da parte un'offerta per un giorno. Si può fare una volta per offerta.
func _cmd_pin(cmd: Dictionary) -> Dictionary:
	var o := state.board_offer(str(cmd.get("offer", "")))
	if o.is_empty():
		return _fail("err.offer_unavailable")
	if bool(o["pinned"]):
		return _fail("err.same_state")
	o["pinned"] = true
	o["expires"] = state.tick + int(content.board["pin_ticks"])
	return {"ok": true}


func _cmd_renew(cmd: Dictionary) -> Dictionary:
	var c := state.contract(str(cmd.get("contract", "")))
	if c.is_empty():
		return _fail("err.contract_unknown")
	if not is_sla(c):
		return _fail("err.invalid")
	for x in members(c):
		x["renew"] = bool(cmd.get("value", true))
	return {"ok": true}


## Piano del Riavvio minimo, calcolato senza modificare lo stato.
func minimal_restart_plan() -> Dictionary:
	var copy := state.duplicate_state()
	var summary := _minimal_restart_apply(copy)
	return summary


func _minimal_restart_apply(s: GameState) -> Dictionary:
	s.ops.queue.clear()
	s.ops.tech = false
	s.ops.operator = false
	s.ops.leaving.clear()
	s.ops.rules.clear()
	s.ops.research = 0
	s.ops.finale = {}
	s.ops.revision += 1
	var off: Array = []
	var closed: Array = []
	for h in s.hosts:
		if str(h["id"]) != "h1" and bool(h["on"]):
			off.append(h["id"])
			h["on"] = false
	var keep := {}
	for c in s.contracts:
		if str(c["service"]) == "forum" and (keep.is_empty() or str(c["host"]) == "h1"):
			keep = c
	for c in s.contracts.duplicate():
		if c != keep:
			closed.append(c["offer"])
			s.contracts.erase(c)
	var h1 := s.host("h1")
	h1["on"] = true
	h1["profile"] = "eco"
	h1["work"] = {}
	h1["halt"] = false
	if bool(h1["broken"]):
		h1["broken"] = false
		h1["wear"] = 0.0
	s.tripped = false
	s.safe_config = {}
	s.rent_relief = s.site != "camera"
	var forum := ""
	if keep.is_empty():
		var r := _apply_sign(s, "forum_a", "h1", false)
		forum = "forum_a" if bool(r.get("ok", false)) else ""
	else:
		keep["host"] = "h1"
		keep["state"] = "active"
		for k in ["mig", "group", "group_n", "part","standby","down"]:
			keep.erase(k)
		forum = str(keep["offer"])
	return {"hosts_off": off, "closed": closed, "forum": forum}


func _cmd_minimal_restart() -> Dictionary:
	if not state.insolvent:
		return _fail("err.invalid")
	var summary := _minimal_restart_apply(state)
	state.insolvent = false
	state.speed = 1
	state.resume_speed = 1
	_update_stage(state)
	_log(state, "restart", summary)
	var r := {"ok": true}
	r.merge(summary)
	return r


# ---------------------------------------------------------------- obiettivi ed eventi

func _update_stage(s: GameState) -> void:
	var goal := float(content.economy["goal_balance"])
	var advanced := true
	while advanced:
		advanced = false
		var st := s.objective_stage
		match st:
			STAGE_POWER_ON:
				for h in s.hosts:
					if bool(h["on"]):
						advanced = true
			STAGE_SIGN:
				advanced = not s.contracts.is_empty()
			STAGE_GOAL:
				advanced = s.balance >= goal - EPS or s.hosts.size() >= 2
			STAGE_BUY_TOWER:
				advanced = s.hosts.size() >= 2
		if advanced:
			s.objective_stage = st + 1
			_log(s, "goal", {"stage": st})


func _log(s: GameState, kind: String, args: Dictionary) -> void:
	s.event_seq += 1
	var e := {"seq": s.event_seq, "tick": s.tick, "kind": kind, "args": args}
	s.events.append(e)
	while s.events.size() > GameState.MAX_EVENTS:
		s.events.pop_front()
	_staged.append(e)


func _commit_events() -> void:
	pending_events.append_array(_staged)
	_staged.clear()


func drain_events() -> Array:
	var out := pending_events
	pending_events = []
	return out


func _operations(s: GameState, cmd: Dictionary) -> Dictionary:
	var a := s.ops
	var h := s.host(str(cmd.get("host","")))
	match cmd.get("action",""):
		"ups":
			var price := float(content.economy.ups.price)
			if a.ups:
				return _fail("err.owned")
			if s.balance < price:
				return _fail("err.no_funds",{"missing":price-s.balance})
			s.balance -= price
			_book(s,"purchases",price)
			a.ups = true
			a.charge = 1.0
		"assign":
			if not a.ups or h.is_empty() or h.get("remote",false):
				return _fail("err.invalid")
			if a.protected.has(h.id):
				a.protected.erase(h.id)
			elif _ups_load(s) + _max_draw(h) <= float(content.economy.ups.watts):
				a.protected.append(h.id)
			else:
				return _fail("err.ups")
		"geo":
			var c := s.contract(str(cmd.get("contract","")))
			if c.is_empty() or is_remote(s,c.host) or c.has("mig") or is_job(c) or a.continuity < 2:
				return _fail("err.replica")
			for node in s.hosts:
				if node.get("remote",false) and reserve(s,c,node.id):
					return {"ok":true}
			return _fail("reg.fail")
		"replica":
			var c := s.contract(str(cmd.get("contract","")))
			if c.is_empty() or is_job(c) or c.has("mig") or s.ops.continuity < 1:
				return _fail("err.replica")
			if cmd.get("remove",false) and c.get("tier","") != "critical":
				c.erase("standby")
				c.erase("down")
			elif not reserve(s,c,str(cmd.get("host",""))):
				return _fail("err.replica")
		"rule":
			var key := str(cmd.get("key",""))
			if key not in ["eco","wear","quality"]:
				return _fail("err.invalid")
			if cmd.get("remove",false):
				a.rules.erase(key)
			else:
				var threshold := int(cmd.get("threshold",90))
				var priority := int(cmd.get("priority",1))
				var budget := float(cmd.get("budget",0))
				if threshold < (76 if key == "eco" else 1) or threshold > 100 or priority < 1 or priority > 9 or not is_finite(budget) or budget < 0:
					return _fail("err.invalid")
				a.rules[key] = {"threshold":threshold,"priority":priority,"budget":budget,"seconds":0}
		"research":
			var percent := int(cmd.get("value",-1))
			if s.site != "dc" or percent < 0 or percent > 100:
				return _fail("err.needs")
			a.research = percent
		"tech":
			var branch := str(cmd.get("branch",""))
			if s.site != "dc" or branch not in ["efficiency","continuity","operations"] or a[branch] >= 2:
				return _fail("err.needs")
			var cost := int(content.economy.research.costs[a[branch]])
			if a.points < cost:
				return _fail("err.points")
			a.points -= cost
			a[branch] += 1
			if a.efficiency + a.operations + a.continuity == 6:
				a.research = 0
		"regional","remote":
			var region: Dictionary = content.economy.regional
			var open: bool = cmd.action == "regional"
			if s.site != "dc" or a.completed < 2 or a.regional == open:
				return _fail("err.needs")
			var item := str(cmd.get("item","node_standard"))
			if item not in ["node_standard","node_compute","node_archive"]:
				return _fail("err.invalid")
			var price := float(region.price) if open else content.item_price(item)
			if s.balance < price:
				return _fail("err.no_funds",{"missing":price-s.balance})
			if open:
				a.regional = true
			else:
				var slot := 24
				while s.hosts.any(func(x: Dictionary) -> bool: return x.slot == slot):
					slot += 1
				if slot >= 24 + int(region.slots):
					return _fail("err.no_slot")
				var id := _free_id("h",s.hosts)
				var node := GameState.new_host(id,item,slot,price)
				node.remote = true
				node.on = true
				s.hosts.append(node)
			s.balance -= price
			_book(s,"purchases",price)
		"finale":
			if not a.regional or a.won or not a.finale.is_empty() or not s.incident.is_empty():
				return _fail("err.final")
			var totals := {}
			for c in s.contracts:
				if c.get("tier","") == "critical" and c.state == "active" and c.has("standby"):
					totals[c.id] = 0.0
					if totals.size() == int(content.economy.finale.clients):
						break
			if totals.size() < int(content.economy.finale.clients):
				return _fail("err.final")
			a.finale = {"start":s.tick,"totals":totals}
			a.result = ""
		"staff":
			var role := str(cmd.get("role",""))
			if not content.economy.staff.has(role) or a.leaving.has(role):
				return _fail("err.invalid")
			if a[role] and _busy(s,role):
				a.leaving.append(role)
			else:
				a[role] = not a[role]
			if role == "tech":
				a.queue.clear()
		"queue":
			if h.is_empty() or not a.tech or a.leaving.has("tech"):
				return _fail("err.invalid")
			if a.queue.has(h.id):
				a.queue.erase(h.id)
			elif float(h.wear) >= 1 and h.work.is_empty():
				a.queue.append(h.id)
			else:
				return _fail("err.invalid")
		_:
			return _fail("err.invalid")
	return {"ok":true}


func _busy(s: GameState, role: String) -> bool:
	if role == "tech":
		return s.hosts.any(func(h: Dictionary) -> bool: return h.work.get("staff",false))
	return s.contracts.any(func(c: Dictionary) -> bool: return c.get("mig",{}).get("staff",false))


func _staff_step(s: GameState) -> void:
	var a := s.ops
	for role in a.leaving.duplicate():
		if not _busy(s,role):
			a[role] = false
			a.leaving.erase(role)
			a.revision += 1
	if a.tech and not a.queue.is_empty() and not _busy(s,"tech"):
		var h := s.host(a.queue[0])
		if h.is_empty() or not h.work.is_empty() or float(h.wear) < 1:
			a.queue.pop_front()
			a.revision += 1
		elif _apply_service(s,h.id).ok:
			h.work.staff = true
			a.queue.pop_front()
			a.revision += 1
	if a.operator and not a.leaving.has("operator") and not a.rules.has("quality") and s.tick % 30 == 0 and not _busy(s,"operator"):
		var m := compute(s)
		for c in s.contracts:
			if s.tick >= int(s.host(c.host).get("locked",0)) and not c.has("mig") and c.state == "active" and m.contracts[c.id].quality < 0.95 and _auto_move(s,c,m):
				break


func _auto_move(s: GameState, c: Dictionary, m: Dictionary) -> bool:
	var best := ""
	var headroom := -1.0
	for h in s.hosts:
		var x: Dictionary = m.hosts[h.id]
		var free := float(x.cpu_cap) - float(x.cpu_req) - float(content.services[c.service].cpu)
		if h.id != c.get("standby","") and h.id != c.host and s.tick >= int(h.get("locked",0)) and x.on and free > headroom and free >= 0 and _fit_error(s,h.id,c.service,true,c.id).is_empty():
			headroom = free
			best = h.id
	if best.is_empty():
		return false
	var cmd := {"type":"move","contract":c.id,"host":best}
	var trial := s.duplicate_state()
	trial.contract(c.id).host = best
	var after := compute(trial)
	if after.peak_watts > s.power_limit_w or after.contracts[c.id].quality <= m.contracts[c.id].quality:
		return false
	if not _apply(s,cmd).ok:
		return false
	c.mig.staff = true
	s.host(best).locked = s.tick + 30
	s.host(c.host).locked = s.tick + 30
	return true


func external_outage(s: GameState) -> bool:
	if not s.ops.finale.is_empty():
		var elapsed := s.tick - int(s.ops.finale.start) - int(content.economy.finale.notice)
		return elapsed >= 0 and elapsed < int(content.economy.finale.duration)
	return incident_active(s,"outage")


func _max_draw(h: Dictionary) -> float:
	var model: Dictionary = content.machines[h.model]
	return float(model.w_base) + float(model.w_dynamic)


func _ups_load(s: GameState) -> float:
	var total := 0.0
	for id in s.ops.protected:
		total += _max_draw(s.host(id))
	return total


func _decision(s: GameState, h: Dictionary, key: String, cost: float = 0) -> void:
	h.locked = s.tick + 30
	s.ops.decisions.push_front({"tick":s.tick,"host":h.id,"key":key,"cost":cost})
	if s.ops.decisions.size() > 8:
		s.ops.decisions.pop_back()
	s.ops.revision += 1


func _rules_step(s: GameState) -> void:
	var a := s.ops
	var m := compute(s)
	var percent := 100.0 * float(m.watts) / s.power_limit_w
	var keys: Array = a.rules.keys()
	keys.sort_custom(func(x: String,y: String) -> bool: return a.rules[x].priority > a.rules[y].priority if a.rules[x].priority != a.rules[y].priority else x < y)
	for key in keys:
		var r: Dictionary = a.rules[key]
		if key == "eco":
			r.seconds = int(r.seconds)+1 if percent > float(r.threshold) else 0
		for h in s.hosts:
			if s.tick < int(h.get("locked",0)) or not h.work.is_empty():
				continue
			if key == "eco" and r.seconds >= 5 and not h.keep and m.hosts[h.id].on and h.profile == "normal":
				h.profile = "eco"
				h.auto_eco = true
				a.eco = true
				r.seconds = 0
				_decision(s,h,key)
				break
			if key == "wear" and float(h.wear) > float(r.threshold):
				var cost := service_cost(h)
				if cost <= float(r.budget) and _apply_service(s,h.id).ok:
					r.budget -= cost
					_decision(s,h,key,cost)
					break
			if key == "quality" and a.operator and not a.leaving.has("operator") and not _busy(s,"operator"):
				for c in s.contracts:
					if c.host != h.id or c.has("mig") or c.state != "active":
						continue
					c.low = int(c.get("low",0))+1 if float(m.contracts[c.id].quality)*100 < float(r.threshold) else 0
					if c.low >= 10 and _auto_move(s,c,m):
						_decision(s,h,key)
						c.low = 0
						break
	if not a.get("eco",false):
		return
	a.calm = int(a.get("calm",0))+1 if percent < 75 else 0
	if a.calm >= 15:
		for h in s.hosts:
			if h.get("auto_eco",false) and s.tick >= int(h.locked):
				h.profile = "normal"
				if float(compute(s).peak_watts)*100 >= s.power_limit_w * float(a.rules.get("eco",{}).get("threshold",100)):
					h.profile = "eco"
					continue
				h.erase("auto_eco")
				_decision(s,h,"normal")
		a.eco = s.hosts.any(func(h: Dictionary) -> bool: return h.get("auto_eco",false))


func is_remote(s: GameState, hid: String) -> bool:
	return bool(s.host(hid).get("remote",false))


func _swap(c: Dictionary) -> void:
	var primary := str(c.host)
	c.host = c.standby
	c.standby = primary
	c.down = 0


func reserve(s: GameState, c: Dictionary, requested: String = "") -> bool:
	var original := str(c.get("standby",""))
	c.erase("standby")
	var m := compute(s)
	for h in s.hosts:
		if h.id == c.host or (requested != "" and requested != h.id) or not m.hosts[h.id].on:
			continue
		if s.ops.continuity < 2 and is_remote(s,c.host) != is_remote(s,h.id):
			continue
		if not _fit_error(s,h.id,c.service,true,c.id).is_empty():
			continue
		var b: Dictionary = m.hosts[h.id]
		var svc: Dictionary = content.services[c.service]
		if float(b.cpu_req)+float(svc.cpu) > float(b.cpu_cap)+EPS:
			continue
		var projected := s.duplicate_state()
		var moved := projected.contract(c.id)
		moved.host = h.id
		moved.standby = c.host
		var full := compute(projected)
		if full.contracts[c.id].quality < 0.995 or full.overload:
			continue
		c.standby = h.id
		c.down = 0
		var after := compute(s)
		if after.contracts[c.id].quality >= 0.995 and after.remote_net <= float(content.economy.regional.net) and after.fnet >= 0.995 and not after.overload:
			return true
		c.erase("standby")
	if original != "":
		c.standby = original
	return false


func _final_step(s: GameState, m: Dictionary) -> void:
	var f: Dictionary = s.ops.finale
	for id in f.totals:
		f.totals[id] += float(m.contracts.get(id,{}).get("quality",0))
	if s.tick - int(f.start) < day_len():
		return
	s.ops.won = float(f.totals.values().min()) + EPS >= day_len() * float(content.economy.finale.quality)
	s.ops.result = "won" if s.ops.won else "lost"
	s.ops.finale = {}
	s.ops.revision += 1
	_log(s,s.ops.result,{})


func trial() -> String:
	var sim := Simulation.new(content,state.duplicate_state())
	if not sim.execute({"type":"ops","action":"finale"}).ok:
		return "invalid"
	for i in day_len():
		sim.step()
		if sim.state.insolvent:
			return "lost"
	return sim.state.ops.result if sim.state.ops.result != "" else "lost"
