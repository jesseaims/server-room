class_name CampaignSim
extends RefCounted
## Giocatore automatico prudente dalla vittoria in camera in poi: firma, compra, raffredda, ripara e trasloca.
## Serve a misurare il ritmo: quando arrivano le sedi e quanto si resta senza un acquisto utile.

const THINK := 15

var content: Content
var _signed := 0
var strategy := "prudente"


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
	var attempts := 0
	out.regional = -1
	out.won = -1
	out.strategy = strategy
	out.critical = -1
	out.peak_net = 0.0
	out.peak_power = 0.0
	out.peak_cpu = 0.0
	out.peak_ram = 0.0
	out.peak_disk = 0.0
	while sim.state.tick - t0 < seconds and attempts < seconds + 100:
		attempts += 1
		if (sim.state.tick - t0) % THINK == 0:
			var snap := sim.compute()
			out.peak_net = maxf(out.peak_net,float(snap.net_used)/float(snap.net_cap))
			out.peak_power = maxf(out.peak_power,float(snap.watts)/float(snap.limit))
			for x in snap.hosts.values():
				out.peak_cpu = maxf(out.peak_cpu,x.load)
				out.peak_ram = maxf(out.peak_ram,float(x.ram_used)/float(x.ram_total))
				out.peak_disk = maxf(out.peak_disk,float(x.disk_used)/float(x.disk_total))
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
		if sim.state.ops.regional and out.regional < 0:
			out.regional = now
		if sim.state.ops.completed > 0 and out.critical < 0:
			out.critical = now
		if sim.state.ops.won:
			out.won = now
			break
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
	if s.site == "dc":
		_advanced(sim,bought)
		return bought
	var missed := ""
	for o in s.board.duplicate() + sim.visible_offers():
		if strategy == "playtest" and s.site == "hall" and _signed % 2 == 0 and o.get("count",1) > 3:
			continue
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


func _advanced(sim: Simulation, bought: Array) -> void:
	var s := sim.state
	var a := s.ops
	if not a.tech and sim.execute({"type":"ops","action":"staff","role":"tech"}).ok:
		bought.append("tecnico")
	if s.site == "dc" and not a.ups and s.balance >= 600 and sim.execute({"type":"ops","action":"ups"}).ok:
		bought.append("UPS")
		for h in s.hosts:
			if h.model == "node_compute" and sim.execute({"type":"ops","action":"assign","host":h.id}).ok:
				break
	if strategy == "espansiva" and not a.operator and s.balance > 8000 and sim.execute({"type":"ops","action":"staff","role":"operator"}).ok:
		bought.append("operatore")
	if a.continuity < 2 or a.efficiency < 2 or a.operations < 2:
		if a.research == 0:
			sim.execute({"type":"ops","action":"research","value":25 if strategy == "prudente" else 60})
		for key in ["continuity","efficiency","operations"]:
			if a[key] < 2:
				if a.points >= content.economy.research.costs[a[key]]:
					sim.execute({"type":"ops","action":"tech","branch":key})
				break
	var critical := s.contracts.filter(func(c: Dictionary) -> bool: return c.get("tier","") == "critical")
	if a.completed >= 2 and not a.regional and s.balance >= 35000:
		if sim.execute({"type":"ops","action":"regional"}).ok:
			bought.append("regionale")
	if a.regional and not s.hosts.any(func(h: Dictionary) -> bool: return h.get("remote",false)):
		if sim.execute({"type":"ops","action":"remote","item":"node_compute"}).ok:
			bought.append("nodo remoto")
	if s.ops.regional and s.ops.continuity == 2 and s.hosts.any(func(h: Dictionary) -> bool: return h.get("remote",false)):
		for c in critical:
			if not sim.is_remote(s,c.host) and not sim.is_remote(s,c.standby):
				sim.execute({"type":"ops","action":"geo","contract":c.id})
		if critical.size() >= 3 and a.finale.is_empty() and s.incident.is_empty():
			sim.execute({"type":"ops","action":"finale"})
		if not s.ops.finale.is_empty():
			for c in s.contracts.duplicate():
				if c.has("standby") and sim.is_remote(s,c.standby):
					sim.execute({"type":"move","contract":c.id,"host":c.standby})
	if critical.size() < 3 and a.continuity > 0:
		for o in s.board.duplicate():
			if o.tier == "critical" and _critical_sign(sim,o):
				_signed += 1
				return
		if sim.ads_today(s) == 0 and s.balance > 5000 and sim.execute({"type":"buy","item":"ad"}).ok:
			bought.append("annuncio")
	# Un rack per zona e riserve per i premium, senza riempire i rack già caldi.
	if s.balance > 2000 and a.continuity > 0:
		for zone in s.zones.size():
			var racks := s.racks.filter(func(r: Dictionary) -> bool: return SiteRules.zone_of_cell(content,s,r.cell) == zone)
			if racks.is_empty():
				for spot in SiteRules.spots(content,s,"rack"):
					if SiteRules.zone_of_cell(content,s,spot.cell) == zone:
						if sim.execute({"type":"buy","item":"rack","cell":spot.cell}).ok:
							bought.append("rack")
						return
			elif SiteRules.used_units(content,s,racks[0].id) == 0:
				if sim.execute({"type":"buy","item":"node_standard","rack":racks[0].id}).ok:
					bought.append("node_standard")
				return
	# Durante i tre giorni di verifica continua a cercare commesse e coprire i premium.
	if critical.size() >= 3 and not a.regional and s.balance > 12000:
		if sim.ads_today(s) < 2 and s.tick % 300 == 0:
			if sim.execute({"type":"buy","item":"ad"}).ok:
				bought.append("annuncio")
		if s.tick % 60 == 0:
			for offer in s.board.duplicate():
				if offer.tier in ["job","premium"] and _sign(sim,offer.id).is_empty():
					break
	if a.continuity > 0 and s.tick % 60 == 0:
		for c in s.contracts:
			if c.get("tier","") == "premium" and not c.has("standby"):
				if sim.execute({"type":"ops","action":"replica","contract":c.id}).ok:
					break
	var want := 7 if strategy == "espansiva" else 5
	if critical.size() >= 3 and s.balance > 20000:
		var snap := sim.compute()
		var free := 0.0
		for x in snap.hosts.values():
			free += maxf(0,float(x.cpu_cap)-float(x.cpu_peak))
		if free < 80:
			want += 1
	if s.hosts.filter(func(h: Dictionary) -> bool: return h.model == "node_compute").size() < want:
		if s.balance >= 6000 and sim.execute({"type":"buy","item":"node_compute"}).ok:
			bought.append("node_compute")
	if s.tick % 60 == 0 and s.balance > 3500:
		var metrics := sim.compute()
		if float(metrics.net_used) * 1.3 > float(metrics.net_cap) and sim.execute({"type":"buy","item":"net_level"}).ok:
			bought.append("rete")
	if s.tick % 60 == 0 and (strategy == "espansiva" or s.reputation < 60 or s.tick % 180 == 0):
		for o in s.board.duplicate():
			if o.tier != "critical" and not o.has("count") and _sign(sim,o.id).is_empty():
				break


func _critical_sign(sim: Simulation, o: Dictionary) -> bool:
	var m := sim.compute()
	for h in sim.state.hosts:
		var x: Dictionary = m.hosts[h.id]
		if not x.on or h.model != "node_compute" or x.cpu_peak + float(content.services[o.service].cpu)*2 > x.cpu_cap:
			continue
		var r := sim.execute({"type":"sign","host":h.id,"offer":o.id})
		if r.ok:
			sim.execute({"type":"renew","contract":r.contract,"value":true})
			return true
	return false
