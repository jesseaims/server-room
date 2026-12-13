class_name CampaignSim
extends RefCounted
## Giocatore automatico prudente dalla vittoria in camera in poi: firma, compra, raffredda, ripara e trasloca.
## Serve a misurare il ritmo: quando arrivano le sedi e quanto si resta senza un acquisto utile.

const THINK := 15

var content: Content
var _signed := 0


func _init(c: Content) -> void:
	content = c


## Camera appena vinta: due PC, due clienti, pochi crediti e nessun potenziamento.
static func start(c: Content, seed_v: int) -> Simulation:
	var sim: Simulation = (load("res://tests/test_sites.gd") as GDScript).won(c, 30.0)
	sim.state.reputation = 10.0
	sim.state.rng_seed = seed_v
	sim.state.rng_state = seed_v * 7919
	sim.state.upgrades = []
	sim.state.power_limit_w = 260.0
	sim.state.bandwidth_mbps = 10.0
	sim.state.hosts[1]["profile"] = "eco"
	return sim


func run(start: Simulation, seconds: int) -> Dictionary:
	var sim := start
	var t0 := sim.state.tick
	var last_buy := t0
	var log: Array = []
	var gap := 0
	# Secondi di fila in cui ogni articolo in vendita è alla portata e nessuno serve: soldi fermi.
	var idle := 0
	var idle_max := 0
	var after_ad := -1
	var ads := 0
	var useful := 0
	var out := {"dc": -1, "garage": -1, "hall": -1, "rack": -1, "racks3": -1, "premium": -1, "buys": 0, "trips": 0, "failed": 0}
	while sim.state.tick - t0 < seconds:
		if (sim.state.tick - t0) % THINK == 0:
			for item: String in _think(sim):
				gap = maxi(gap, sim.state.tick - last_buy)
				last_buy = sim.state.tick
				log.append("%d %s" % [sim.state.tick - t0, item])
				out["buys"] = int(out["buys"]) + 1
				if item == "annuncio":
					ads += 1
					after_ad = _signed
			# Un annuncio conta solo se porta davvero una firma.
			if after_ad >= 0 and _signed > after_ad:
				useful += 1
				idle = 0
				after_ad = -1
			var bought_thing := sim.state.tick == last_buy and not str(log[-1] if not log.is_empty() else "").ends_with("annuncio")
			idle = 0 if bought_thing or not _rich(sim) else idle + THINK
			idle_max = maxi(idle_max, idle)
		sim.step()
		sim.drain_events()
		if sim.state.insolvent:
			break
		var now := sim.state.tick - t0
		if sim.state.site == "dc" and out.dc < 0:
			out.dc = now
		if int(out["garage"]) < 0 and sim.state.site != "camera":
			out["garage"] = now
		if int(out["hall"]) < 0 and sim.state.site == "hall":
			out["hall"] = now
		if int(out["rack"]) < 0 and sim.state.hosts.any(func(h: Dictionary) -> bool: return not str(h["rack"]).is_empty()):
			out["rack"] = now
		if int(out["premium"]) < 0 and sim.state.reputation >= 25.0:
			out["premium"] = now
		if int(out["racks3"]) < 0 and sim.occupied(sim.state) >= 3:
			out["racks3"] = now
	out["gap"] = maxi(gap, sim.state.tick - last_buy)
	out["idle"] = idle_max
	out["ads"] = "%d/%d" % [useful, ads]
	out["trips"] = int(sim.state.stats["trips"])
	out["failed"] = int(sim.state.stats["blocks_failed"])
	out["balance"] = sim.state.balance
	out["margin"] = float(sim.compute()["margin"])
	out["reputation"] = sim.state.reputation
	out["insolvent"] = sim.state.insolvent
	out["log"] = log
	return out


## Il saldo copre l'articolo più caro ancora acquistabile, trasloco compreso.
func _rich(sim: Simulation) -> bool:
	var top := float(sim.relocation().get("price", 0.0))
	for item: String in sim.shop_items():
		if sim.buy_block(item).is_empty():
			top = maxf(top, sim.price_of(item))
	return sim.state.balance >= top


func _think(sim: Simulation) -> Array:
	var bought: Array = []
	var s := sim.state
	if s.tripped:
		sim.execute({"type": "restore_safe"})
	# Manutenzione e raffreddamento vengono prima della crescita.
	for h in s.hosts.duplicate():
		if s.site != "camera" and (bool(h["broken"]) or float(h["wear"]) > 75.0):
			sim.execute({"type": "service", "host": h["id"]})
		if not bool(s.host(str(h["id"]))["on"]):
			sim.execute({"type": "power", "host": h["id"], "on": true})
	var m := sim.compute()
	for i in s.zones.size():
		if float(m["zones"][i]["target"]) > 33.0:
			var units := SiteRules.cooling_in(s, i)
			var want := ["fan", "ac"] if s.site == "garage" else ["ac"]
			if units.size() >= int(content.heat["units_per_zone"]):
				# Posti finiti: una ventola lascia il posto a un climatizzatore.
				want = ["ac"]
				for u in units:
					if str(u["kind"]) == "fan" and s.balance > 600.0:
						sim.execute({"type": "sell", "id": u["id"]})
						break
			for item: String in want:
				if bool(sim.execute({"type": "buy", "item": item, "zone": i}).get("ok", false)):
					bought.append(item)
					break
	var r := sim.relocation()
	if not r.is_empty() and bool(r["ready"]):
		if bool(sim.execute({"type": "relocate"}).get("ok", false)):
			bought.append("sede " + s.site)
	# Distribuisci i carichi su tre rack prima di aumentare la densità.
	if s.site == "hall" and s.balance >= 1500 and sim.compute().peak_watts + 320 <= s.power_limit_w:
		if s.racks.size() < 3 and not _cold_rack(sim) and sim.execute({"type":"buy","item":"rack"}).ok:
			bought.append("rack")
		for rack in s.racks:
			if SiteRules.used_units(content, s, rack.id) == 0:
				if sim.execute({"type":"buy","item":"node_standard","rack":rack.id}).ok:
					bought.append("node_standard")
				break
	var missed := ""
	for o in s.board.duplicate() + sim.visible_offers():
		var why := _sign(sim, str(o["id"]))
		if not why.is_empty():
			missed = why
	# Da parte i soldi per il trasloco quando i requisiti ci sono già.
	r = sim.relocation()
	if not r.is_empty() and bool(r["ready"]) and float(r["price"]) < 4.0 * maxf(1.0, float(sim.compute()["margin"])):
		return bought
	if missed == "power":
		if bool(sim.execute({"type": "buy", "item": "power_level" if s.site != "camera" else "power_line"}).get("ok", false)):
			bought.append("corrente")
	elif missed == "net":
		if bool(sim.execute({"type": "buy", "item": "net_level" if s.site != "camera" else "network_25"}).get("ok", false)):
			bought.append("rete")
	elif missed == "room" and s.site in ["hall","dc"] and float(sim.compute()["peak_watts"]) + 650.0 > s.power_limit_w and sim.buy_block("power_level").is_empty():
		if bool(sim.execute({"type": "buy", "item": "power_level"}).get("ok", false)):
			bought.append("corrente")
	elif missed == "room":
		var nodes := s.hosts.filter(func(h: Dictionary) -> bool: return str(h["model"]) == "node_standard").size()
		var wish: Array = ["mini_pc", "tower_used"]
		if s.site in ["hall","dc"]:
			# Dopo i primi nodi conviene risparmiare per quelli da calcolo.
			wish = ["node_compute", "node_standard"] if nodes < 5 else ["node_compute"]
			if s.balance > content.item_price("node_compute") and sim.buy_block("node_compute").is_empty() and not _fits(sim, "node_compute"):
				_retire(sim)
		for item: String in wish:
			if sim.shop_items().has(item) and _fits(sim, item) and bool(sim.execute({"type": "buy", "item": item}).get("ok", false)):
				bought.append(item)
				break
		if bought.is_empty() and sim.shop_items().has("rack") and not _rack_room(sim) and not _cold_rack(sim):
			if _rack_zone_free(sim):
				if bool(sim.execute({"type": "buy", "item": "rack"}).get("ok", false)):
					bought.append("rack")
			else:
				_retire(sim)
	var saving := not r.is_empty() and bool(r["ready"])
	if bought.is_empty() and not saving and s.balance > 5.0 * sim.price_of("ad"):
		if bool(sim.execute({"type": "buy", "item": "ad"}).get("ok", false)):
			bought.append("annuncio")
	return bought


## Libera calore per un nodo migliore: svuota e rivende la macchina più debole che si riesce a svuotare.
func _retire(sim: Simulation) -> void:
	var order := sim.state.hosts.filter(func(h: Dictionary) -> bool: return not bool(h["starter"]) and str(h["model"]) != "node_compute")
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(content.machines[a["model"]]["cpu"]) < int(content.machines[b["model"]]["cpu"]))
	for h: Dictionary in order:
		var hid := str(h["id"])
		for c in sim.state.contracts.duplicate():
			if str(c["host"]) == hid and not c.has("mig"):
				var to := sim.best_host(str(c["service"]), hid)
				if not to.is_empty():
					sim.execute({"type": "move", "contract": c["id"], "host": to})
		if bool(sim.execute({"type": "sell", "id": hid}).get("ok", false)):
			return


## C'è un rack con posto in una zona che può ancora scaldarsi.
func _rack_room(sim: Simulation) -> bool:
	var m := sim.compute()
	for x: Dictionary in SiteRules.spots(content, sim.state, "node_standard"):
		var zone := SiteRules.zone_of_cell(content, sim.state, int(sim.state.rack(str(x["rack"]))["cell"]))
		if float(m["zones"][zone]["it"]) < 1500.0:
			return true
	return false


## Il posto consigliato sta in una zona senza rack: altrimenti prima si tolgono i vecchi tower.
func _rack_zone_free(sim: Simulation) -> bool:
	var spot := sim.best_spot("rack")
	if spot.is_empty():
		return false
	var zone := SiteRules.zone_of_cell(content, sim.state, int(spot["cell"]))
	return not sim.state.racks.any(func(r: Dictionary) -> bool: return SiteRules.zone_of_cell(content, sim.state, int(r["cell"])) == zone)


## Un rack ancora vuoto: prima si riempie quello.
func _cold_rack(sim: Simulation) -> bool:
	return sim.state.racks.any(func(r: Dictionary) -> bool: return SiteRules.used_units(content, sim.state, str(r["id"])) == 0)


func _fits(sim: Simulation, item: String) -> bool:
	if not sim.buy_block(item).is_empty():
		return false
	var mm: Dictionary = content.machines[item]
	if sim.state.site == "hall":
		# Non riempire una zona che il raffreddamento non può reggere.
		var zone := SiteRules.zone_of_cell(content, sim.state, int(sim.state.rack(str(sim.best_spot(item)["rack"]))["cell"]))
		if float(sim.compute()["zones"][zone]["it"]) + float(mm["w_dynamic"]) + float(mm["w_base"]) > 1850.0:
			return false
	return float(sim.compute()["peak_watts"]) + float(mm["w_base"]) + float(mm["w_dynamic"]) <= sim.state.power_limit_w


## "" se firmata o rifiutata dal giocatore, altrimenti cosa manca: room, power, net.
func _sign(sim: Simulation, oid: String) -> String:
	var lack := ""
	var o := sim.find_offer(oid)
	var best := sim.best_host(str(o["service"]))
	if best.is_empty():
		return "room"
	for hid: String in [best]:
		var pv := sim.preview({"type": "sign", "offer": oid, "host": hid})
		if not bool(pv["ok"]):
			if str(pv["error"]) == "err.overload":
				lack = "power"
			elif lack.is_empty():
				lack = "room"
			continue
		var a: Dictionary = pv["after"]
		var good := true
		var before: Dictionary = sim.compute()["contracts"]
		for c in a["contracts"]:
			good = good and float(a["contracts"][c]["quality"]) > minf(0.999, float((before.get(c, {}) as Dictionary).get("quality", 1.0)) - 0.0001)
		if good:
			var cid := str(sim.execute({"type": "sign", "offer": oid, "host": hid}).get("contract", ""))
			_signed += 1
			sim.execute({"type": "renew", "contract": cid, "value": true})
			return ""
		if float(a["fnet"]) < 0.999:
			lack = "net"
		elif lack.is_empty():
			lack = "room"
	return lack
