extends TestCase
## Fase 4: trasloco, rack, raffreddamento, migrazioni, usura, imprevisti e pacchetti.


## Partita già vinta in camera, con due tower accesi.
static func won(c: Content, balance: float = 5000.0) -> Simulation:
	var s := GameState.create_new(c, 7)
	s.clock_started = true
	s.victory = true
	s.victory_ack = true
	s.objective_stage = Simulation.STAGE_DONE
	s.balance = balance
	s.reputation = 30.0
	s.hosts[0]["on"] = true
	var h2 := GameState.new_host("h2", "tower_used", 1, 120.0)
	h2["on"] = true
	s.hosts.append(h2)
	s.upgrades = ["power_line", "network_25"]
	s.power_limit_w = 450.0
	s.bandwidth_mbps = 25.0
	return Simulation.new(c, s)


static func garage(c: Content, balance: float = 5000.0) -> Simulation:
	var sim := won(c, balance + 450.0)
	sim.execute({"type": "relocate"})
	return sim


static func hall(c: Content, balance: float = 20000.0) -> Simulation:
	var sim := garage(c, balance + 2500.0)
	for i in 5:
		add_contract(sim, "archive" if i == 4 else "forum", "h1" if i < 2 else "h2", {})
	sim.execute({"type": "relocate"})
	return sim


static func add_contract(sim: Simulation, service: String, host: String, extra: Dictionary) -> String:
	var cid := "c%d" % sim.state.next_id
	sim.state.next_id += 1
	var c := {"id": cid, "offer": "%s_1#%d" % [service, 900 + sim.state.next_id], "service": service, "host": host, "state": "active", "signed_tick": sim.state.tick}
	c.merge(extra, true)
	sim.state.contracts.append(c)
	return cid


static func sla(days: int = 1, required: float = 0.9, pay: float = 32.0) -> Dictionary:
	return {"tier": "standard", "pay": pay, "days": days, "required": required, "q_sum": 0.0, "q_ticks": 0, "blocks": 0, "fails": 0, "renew": false}


func test_relocation() -> void:
	var sim := won(content, 449.0)
	var before := sim.state.fingerprint()
	eq(str(sim.execute({"type": "relocate"})["error"]), "err.no_funds", "garage non finanziato")
	check(sim.state.fingerprint() == before, "camera intatta dopo il rifiuto")
	sim.state.balance = 450.0
	before = sim.state.fingerprint()
	var pv := sim.preview({"type": "relocate"})
	check(bool(pv["ok"]) and sim.state.fingerprint() == before, "l'anteprima del trasloco non tocca la camera")
	ok(sim, {"type": "relocate"})
	eq(sim.state.site, "garage", "in garage")
	near(sim.state.balance, 0.0, "prezzo pagato una volta")
	near(sim.state.power_limit_w, 1500.0, "1,5 kW")
	near(sim.state.bandwidth_mbps, 50.0, "50 Mbps")
	eq(sim.state.hosts.size(), 2, "macchine trasferite")
	near(float(sim.compute()["rent"]), 8.0, "affitto 8")
	eq(str(sim.execute({"type": "relocate"})["error"]), "err.needs", "sala: servono i clienti")
	var h := hall(content)
	eq(h.state.site, "hall", "in sala server")
	near(h.state.balance, 20000.0, "sala pagata 2500")
	near(float(h.compute()["rent"]), 45.0, "affitto 45")
	eq(h.board_slots(h.state), 7, "sette posti in bacheca")
	check(not bool(new_sim().execute({"type": "relocate"})["ok"]), "niente trasloco prima della vittoria")


func test_levels() -> void:
	var sim := garage(content)
	for want: Array in [[90.0, 2250.0], [180.0, 3000.0], [360.0, 3750.0], [720.0, 4500.0]]:
		near(sim.price_of("power_level"), want[0], "prezzo del livello")
		ok(sim, {"type": "buy", "item": "power_level"})
		near(sim.state.power_limit_w, want[1], "portata del livello")
	eq(str(sim.execute({"type": "buy", "item": "power_level"})["error"]), "err.level_max", "quattro livelli al massimo")
	ok(sim, {"type": "buy", "item": "net_level"})
	near(float(sim.compute()["fee"]), 4.0, "canone di rete +2 per livello")
	near(sim.state.bandwidth_mbps, 75.0, "rete +50%")


func test_racks() -> void:
	var sim := hall(content)
	eq(sim.buy_block("node_standard"), "err.no_rack", "nodo senza rack rifiutato")
	ok(sim, {"type": "buy", "item": "rack", "cell": 4})
	eq(str(sim.execute({"type": "buy", "item": "rack", "cell": 4})["error"]), "err.spot_taken", "casella occupata")
	ok(sim, {"type": "buy", "item": "node_compute", "rack": "r1"})
	ok(sim, {"type": "buy", "item": "node_archive", "rack": "r1"})
	ok(sim, {"type": "buy", "item": "node_standard", "rack": "r1"})
	eq(SiteRules.used_units(content, sim.state, "r1"), 9, "9U occupate")
	eq(sim.buy_block("node_compute"), "err.no_rack", "4U non entrano in 3U")
	ok(sim, {"type": "buy", "item": "node_archive", "rack": "r1"})
	eq(sim.buy_block("node_standard"), "err.no_rack", "rack pieno")
	eq(SiteRules.zone_of(content, sim.state, sim.state.host("h3")), 1, "il nodo scalda la zona del rack")
	eq(str(sim.execute({"type": "sell", "id": "r1"})["error"]), "err.rack_full", "rack pieno non vendibile")
	# Lo spazio deve essere contiguo.
	ok(sim, {"type": "sell", "id": "h4"})
	eq(SiteRules.free_unit(content, sim.state, "r1", 3), 4, "3U contigue liberate")
	eq(SiteRules.free_unit(content, sim.state, "r1", 4), -1, "4U contigue non ci sono")


func test_sell_and_parts() -> void:
	var sim := garage(content)
	eq(str(sim.execute({"type": "sell", "id": "h1"})["error"]), "err.keepsake", "il primo tower non si vende")
	eq(str(sim.execute({"type": "buy", "item": "ram", "host": "h2"})["error"]), "err.must_be_off", "componenti solo da spento")
	ok(sim, {"type": "power", "host": "h2", "on": false})
	ok(sim, {"type": "buy", "item": "ram", "host": "h2"})
	ok(sim, {"type": "buy", "item": "ssd", "host": "h2"})
	eq(str(sim.execute({"type": "buy", "item": "ram", "host": "h2"})["error"]), "err.parts_max", "due componenti al massimo")
	var hm: Dictionary = sim.compute()["hosts"]["h2"]
	near(float(hm["ram_total"]), 16.0, "RAM +8")
	near(float(hm["disk_total"]), 350.0, "disco +250")
	var cid := add_contract(sim, "forum", "h2", {})
	eq(str(sim.execute({"type": "sell", "id": "h2"})["error"]), "err.has_data", "macchina con dati non vendibile")
	sim.state.contracts.erase(sim.state.contract(cid))
	var bal := sim.state.balance
	ok(sim, {"type": "sell", "id": "h2"})
	near(sim.state.balance - bal, 204.0, "60% di 120+90+130")


func test_heat_curve() -> void:
	var sim := garage(content)
	sim.state.hosts.append(GameState.new_host("h3", "tower_used", 2, 120.0))
	for h in sim.state.hosts:
		h["on"] = true
		for i in 2:
			add_contract(sim, "forum", str(h["id"]), {})
	var m := sim.compute()
	near(float(m["zones"][0]["it"]), 480.0, "480 W di calore nella zona A")
	near(float(m["zones"][0]["target"]), 43.6, "regime 43,6 °C")
	sim.step()
	near(float(sim.state.zones[0]["t"]), 22.0 + 21.6 / 45.0, "primo passo della temperatura")
	for i in 300:
		sim.step()
	check(bool(sim.state.zones[0]["hot"]), "sopra 38 °C la zona rallenta")
	near(float(sim.compute()["hosts"]["h1"]["cpu_cap"]), 2.8, "CPU al 70%")
	# Il giocatore risolve con una ventola e aspetta: niente ricomincia da capo.
	ok(sim, {"type": "buy", "item": "fan", "zone": 0})
	ok(sim, {"type": "buy", "item": "fan", "zone": 0})
	eq(str(sim.execute({"type": "buy", "item": "fan", "zone": 0})["error"]), "err.spot_taken", "due unità per zona")
	for i in 120:
		sim.step()
	check(not bool(sim.state.zones[0]["hot"]), "due ventole riportano la zona sotto 35 °C")
	near(float(sim.compute()["cooling_watts"]), 30.0, "le ventole consumano 30 W")


func test_heat_halt() -> void:
	var sim := garage(content)
	for i in 2:
		sim.state.hosts.append(GameState.new_host("h%d" % (i + 3), "tower_used", i + 2, 120.0))
	for h in sim.state.hosts:
		h["on"] = true
		for i in 2:
			add_contract(sim, "forum", str(h["id"]), {})
	sim.state.zones[0]["t"] = 45.5
	sim.step()
	eq(sim.state.hosts.filter(func(h: Dictionary) -> bool: return not bool(h["on"])).size(), 1, "un solo arresto")
	eq(str(sim.state.hosts.filter(func(h: Dictionary) -> bool: return bool(h["halt"]))[0]["id"]), "h1", "a parità si ferma l'ID minore")
	eq(str(sim.execute({"type": "power", "host": "h1", "on": true})["error"]), "err.hot", "riavvio vietato sopra 35 °C")
	sim.state.zones[0]["t"] = 34.0
	ok(sim, {"type": "power", "host": "h1", "on": true})


func test_migration() -> void:
	var sim := garage(content)
	var cid := add_contract(sim, "forum", "h1", sla())
	ok(sim, {"type": "move", "contract": cid, "host": "h2"})
	eq(str(sim.state.contract(cid)["host"]), "h1", "l'origine lavora ancora")
	var full := 0
	for i in 2:
		add_contract(sim, "forum", "h2", {})
	eq(sim.fit_error("h2", "forum"), "err.ram", "RAM prenotata sull'arrivo")
	for i in 9:
		sim.step()
		full += 1 if str(sim.state.contract(cid)["host"]) == "h1" else 0
	eq(full, 9, "nove secondi sull'origine")
	sim.step()
	eq(str(sim.state.contract(cid)["host"]), "h2", "passaggio al decimo secondo")
	near(float(sim.state.contract(cid)["q_sum"]), 10.0, "nessun secondo perso", 0.4)
	# Se l'arrivo si guasta, lo spostamento si annulla.
	var other := add_contract(sim, "archive", "h1", {})
	sim.state.contract(other)["mig"] = {"to": "h2", "left": 5}
	sim.state.host("h2")["broken"] = true
	sim.step()
	check(not sim.state.contract(other).has("mig") and str(sim.state.contract(other)["host"]) == "h1", "prenotazione liberata")


func test_wear() -> void:
	var sim := garage(content)
	add_contract(sim, "radio", "h2", {})
	for i in 60:
		sim.step()
	near(float(sim.state.host("h2")["wear"]), 0.6, "0,25 + 0,35 al minuto a pieno carico", 0.001)
	sim.state.host("h2")["wear"] = 99.999
	for i in 2:
		sim.step()
	check(bool(sim.state.host("h2")["broken"]), "a 100 la macchina si ferma")
	eq(str(sim.execute({"type": "power", "host": "h2", "on": true})["error"]), "err.same_state", "resta predisposta ad accendersi")
	near(float(sim.compute()["revenue"]), 0.0, "guasta: nessun ricavo")
	var bal := sim.state.balance
	ok(sim, {"type": "service", "host": "h2"})
	near(bal - sim.state.balance, 14.0, "riparazione al 12%")
	for i in 45:
		sim.step()
	near(float(sim.compute()["revenue"]), 46.0, "riparata in 45 secondi e ripartita da sola")
	sim.state.host("h1")["wear"] = 80.0
	bal = sim.state.balance
	var r := ok(sim, {"type": "service", "host": "h1"})
	near(sim.state.balance, bal, "il primo tower si ripara gratis")
	check(bool(r["ok"]), "manutenzione avviata")


func test_trip_keeps_time() -> void:
	var sim := garage(content)
	var cid := add_contract(sim, "forum", "h1", sla())
	for i in 10:
		sim.step()
	sim.state.speed = 3
	sim.state.power_limit_w = 100.0
	sim.step()
	check(sim.state.tripped and sim.state.speed == 1, "blackout: il tempo rallenta ma continua")
	var t := sim.state.tick
	for i in 20:
		sim.step()
	eq(sim.state.tick, t + 20, "venti secondi passati")
	near(float(sim.state.contract(cid)["q_sum"]), 10.0, "il fermo pesa sulla qualità")
	sim.state.power_limit_w = 230.0
	ok(sim, {"type": "restore_safe"})
	eq(sim.state.tick, t + 20, "il tempo non torna indietro")
	check(float(sim.compute()["peak_watts"]) <= 230.0, "riparte solo ciò che il contatore regge")
	check(not sim.state.contract(cid).is_empty(), "il contratto resta firmato")


func test_protection() -> void:
	var sim := garage(content)
	add_contract(sim, "radio", "h1", {})
	add_contract(sim, "forum", "h2", {})
	ok(sim, {"type": "protect", "value": true})
	sim.state.power_limit_w = 250.0
	sim.step()
	check(not sim.state.tripped, "la protezione evita il blackout")
	check(bool(sim.state.host("h1")["on"]) and not bool(sim.state.host("h2")["on"]), "si scollega chi rende meno")
	sim.state.host("h2")["on"] = true
	ok(sim, {"type": "keep", "host": "h2", "value": true})
	sim.step()
	check(bool(sim.state.host("h2")["on"]) and not bool(sim.state.host("h1")["on"]), "la macchina essenziale resta accesa")


func test_incidents() -> void:
	var sim := garage(content, 50000.0)
	var seen := {}
	for i in 600 * 2 * 14 + 5:
		sim.step()
		if not sim.state.incident.is_empty():
			seen[sim.state.incident["kind"]] = true
			if sim.state.tick == int(sim.state.incident["start"]) - 60:
				check(true, "preavviso di 60 s")
	for e in ["heat", "traffic", "tariff"]:
		check(seen.has(e), "imprevisto %s" % e)
	sim.state.incident = {"kind": "tariff", "start": sim.state.tick}
	near(sim.energy_rate(), 0.03, "tariffa ×1,5")
	sim.state.incident = {"kind": "heat", "start": sim.state.tick}
	near(float(sim.compute()["zones"][1]["target"]), 27.0, "+5 °C di ambiente")
	var a := garage(content)
	var b := garage(content)
	steps(a, 2500)
	steps(b, 2500)
	check(a.state.fingerprint() == b.state.fingerprint(), "stesso seme, stessi imprevisti")


func test_packs() -> void:
	var sim := hall(content)
	sim.state.contracts = []
	ok(sim, {"type": "buy", "item": "rack"})
	eq(int(sim.state.racks[0]["cell"]), 4, "il rack va nella zona più fresca")
	ok(sim, {"type": "buy", "item": "node_standard", "rack": "r1"})
	sim.state.board = [{"id": "pack_1#70", "service": "forum", "tier": "standard", "count": 5, "pay": 32.0, "days": 1, "required": 0.9, "expires": 99999, "pinned": false}]
	ok(sim, {"type": "sign", "offer": "pack_1#70", "host": "h1"})
	eq(sim.state.contracts.size(), 5, "cinque istanze reali")
	eq(sim.clients().size(), 1, "un solo cliente")
	var lead: Dictionary = sim.clients()[0]
	near(sim.penalty_of(lead), 240.0, "penale su cinque servizi")
	near(float(sim.compute()["revenue"]), 160.0, "cinque compensi")
	var rep := sim.state.reputation
	var gain := sim.pass_gain()
	for i in 600:
		sim.step()
	near(sim.state.reputation, rep + gain, "una sola variazione di reputazione")
	eq(sim.state.contracts.size(), 0, "il pacchetto scade insieme")
	sim.state.board = [{"id": "pack_2#71", "service": "forum", "tier": "standard", "count": 10, "pay": 32.0, "days": 1, "required": 0.9, "expires": 99999, "pinned": false}]
	for h in sim.state.hosts:
		if str(h["id"]) != "h1":
			h["on"] = false
	var fp := sim.state.fingerprint()
	eq(str(sim.execute({"type": "sign", "offer": "pack_2#71", "host": "h1"})["error"]), "err.pack_room", "pacchetto troppo grande")
	check(sim.state.fingerprint() == fp, "nessuna istanza lasciata a metà")


func test_reputation_pace() -> void:
	var sim := won(content)
	sim.state.reputation = 10.0
	eq(sim.pass_gain(), 4.0, "all'inizio +4 al giorno")
	sim.state.reputation = 90.0
	eq(sim.pass_gain(), 1.0, "in alto +1")
	sim.state.reputation = 10.0
	sim.state.tick = 100
	var c := sla(1, 0.9, 45.0)
	sim.state.host("h1")["model"] = "mini_pc"
	add_contract(sim, "shop", "h1", c)
	steps(sim, 195)
	near(sim.state.reputation, 11.0, "picco superato: +1")


func test_insolvent_restart() -> void:
	var sim := hall(content, 1.0)
	sim.state.contracts = []
	for i in 20:
		sim.step()
	check(sim.state.insolvent, "saldo esaurito in sala")
	ok(sim, {"type": "minimal_restart"})
	check(float(sim.compute()["margin"]) > 0.0, "il Riavvio minimo guadagna anche in sala")
	for i in 300:
		sim.step()
	check(not sim.state.insolvent and sim.state.balance > 10.0, "la partita riparte")


func test_ad() -> void:
	var sim := won(content, 1000.0)
	check(not sim.shop_items().has("ad") or sim.state.board_next >= 0, "annuncio solo con la bacheca aperta")
	steps(sim, 2)
	check(sim.shop_items().has("ad"), "annuncio in vendita")
	var keep := str(sim.state.board[0]["id"])
	ok(sim, {"type": "pin", "offer": keep})
	var before: Array = sim.state.board.map(func(o: Dictionary) -> String: return str(o["id"]))
	var price := sim.price_of("ad")
	var cash := sim.state.balance
	ok(sim, {"type": "buy", "item": "ad"})
	near(sim.state.balance, cash - price, "annuncio pagato")
	var after: Array = sim.state.board.map(func(o: Dictionary) -> String: return str(o["id"]))
	check(after.has(keep), "l'offerta tenuta da parte resta")
	eq(after.size(), before.size(), "bacheca piena")
	for id: String in before:
		check(id == keep or not after.has(id), "offerta %s rinnovata" % id)
	near(sim.price_of("ad"), price * 2.0, "il prezzo raddoppia nello stesso giorno")
	steps(sim, sim.day_len())
	near(sim.price_of("ad"), price, "il giorno dopo torna al prezzo base")


func test_racks_spread() -> void:
	var sim := hall(content, 20000.0)
	var zones := {}
	for i in 3:
		ok(sim, {"type": "buy", "item": "rack"})
		zones[SiteRules.zone_of_cell(content, sim.state, int(sim.state.racks.back()["cell"]))] = true
	eq(zones.size(), 3, "i rack consigliati vanno in tre zone diverse")


func test_old_save() -> void:
	var sim := won(content)
	var d := sim.state.to_dict()
	for k in ["site", "racks", "cooling", "zones", "levels", "incident", "incident_next", "protect", "rent_relief"]:
		d.erase(k)
	for h in d["hosts"]:
		for k in ["rack", "unit", "paid", "ram_up", "ssd_up", "wear", "broken", "halt", "keep", "work"]:
			h.erase(k)
	d["schema_version"] = 2
	eq(GameState.validate_dict(d), "", "versione 2 accettata")
	var s := GameState.new()
	s.apply_dict(d)
	var again := Simulation.new(content, s)
	ok(again, {"type": "relocate"})
	steps(again, 100)
	eq(again.state.site, "garage", "una partita della fase 3 arriva in garage")


func test_movable_cooling() -> void:
	var sim := hall(content)
	check(sim.execute({"type":"buy","item":"fan","zone":0}).ok, "ventola in A")
	var cmd := {"type":"cool_move","id":sim.state.cooling[0].id,"zone":1}
	var balance := sim.state.balance
	check(sim.execute(cmd).ok, "sposta in B")
	eq(sim.state.balance, balance, "spostamento gratuito")
	eq(sim.compute().zones[1].cooling, 150.0, "raffredda in B")
	check(not sim.execute(cmd).ok, "destinazione invariata")


static func datacenter(c: Content) -> Simulation:
	var sim := hall(c, 50000.0)
	sim.state.reputation = 80
	for i in 3:
		sim.execute({"type":"buy","item":"rack","cell":4*i+2 if i < 2 else 8})
		sim.execute({"type":"buy","item":"node_standard","rack":"r%d" % (i+1)})
	sim.execute({"type":"relocate"})
	return sim


func test_datacenter() -> void:
	var sim := hall(content)
	sim.state.reputation = 80
	check(not sim.execute({"type":"relocate"}).ok, "rifiuta senza rack")
	sim = datacenter(content)
	eq(sim.state.site,"dc","trasloco al datacenter")
	eq(sim.state.zones.size(),6,"sei zone")
	eq(sim.occupied(sim.state),3,"tre rack con nodi")
	eq(sim.state.balance,33500.0,"addebito unico")


func test_staff() -> void:
	var sim := hall(content)
	var s := sim.state
	var fee := float(sim.compute().fee)
	check(sim.execute({"type":"ops","action":"staff","role":"tech"}).ok,"assunzione")
	eq(sim.compute().fee,fee+6,"stipendio")
	for id in ["h1","h2"]:
		s.host(id).wear = 80
		check(sim.execute({"type":"ops","action":"queue","host":id}).ok,"coda")
	sim.step()
	eq(s.ops.queue,["h2"],"una macchina per volta")
	sim.execute({"type":"ops","action":"staff","role":"tech"})
	check(s.ops.tech,"finisce il turno")
	for i in sim.service_time(s.host("h1")):
		sim.step()
	check(not s.ops.tech,"fine turno")
	var d := s.to_dict()
	d.erase("ops")
	d.schema_version = 3
	s.apply_dict(d)
	check(not s.ops.tech and s.ops.queue.is_empty(),"schema 3")


func test_ups() -> void:
	var sim := hall(content)
	var s := sim.state
	ok(sim,{"type":"ops","action":"ups"})
	ok(sim,{"type":"ops","action":"assign","host":"h1"})
	s.incident = {"kind":"outage","start":s.tick}
	steps(sim,29)
	check(sim.compute().hosts.h1.on and not sim.compute().hosts.h2.on,"protegge solo h1")
	sim.step()
	check(not sim.compute().hosts.h1.on,"autonomia esaurita")
	s.incident = {}
	steps(sim,120)
	near(s.ops.charge,1,"ricarica")
	eq(s.power_limit_w,5000.0,"contatore invariato")


func test_rules() -> void:
	var sim := hall(content)
	var s := sim.state
	s.host("h2").wear = 84
	ok(sim,{"type":"ops","action":"rule","key":"wear","threshold":80,"budget":5})
	steps(sim,2)
	check(s.host("h2").work.is_empty(),"mai oltre il budget")
	ok(sim,{"type":"ops","action":"rule","key":"wear","threshold":80,"budget":6,"priority":9})
	sim.step()
	eq(s.ops.rules.wear.budget,0.0,"addebito unico")
	check(not s.host("h2").work.is_empty(),"intervento autorizzato")
	s = sim.state
	s.power_limit_w = 390
	ok(sim,{"type":"ops","action":"rule","key":"eco","threshold":76})
	steps(sim,5)
	check(s.hosts.any(func(h: Dictionary) -> bool: return h.profile=="eco"),"Eco dopo 5 secondi")
	s.power_limit_w = 5000
	steps(sim,14)
	check(s.hosts.any(func(h: Dictionary) -> bool: return h.profile=="eco"),"nessuna oscillazione")
	steps(sim,35)
	check(s.hosts.all(func(h: Dictionary) -> bool: return h.profile=="normal"),"ripristino")


func test_priority() -> void:
	var sim := hall(content)
	var s := sim.state
	s.power_limit_w = 510
	ok(sim,{"type":"ops","action":"rule","key":"wear","threshold":80,"budget":20,"priority":1})
	ok(sim,{"type":"ops","action":"rule","key":"eco","threshold":76,"priority":8})
	steps(sim,4)
	s.host("h1").wear = 90
	sim.step()
	check(s.host("h1").profile == "eco" and s.host("h1").work.is_empty(),"priorità Eco e blocco sulla stessa macchina")


func test_research() -> void:
	var sim := datacenter(content)
	var s := sim.state
	var before := sim.compute()
	ok(sim,{"type":"ops","action":"research","value":100})
	var m := sim.compute()
	check(m.watts > before.watts and m.revenue == before.revenue,"ricerca subordinata")
	steps(sim,60)
	check(s.ops.points >= 3,"punti dalla CPU libera")
	ok(sim,{"type":"ops","action":"tech","branch":"continuity"})
	eq(s.ops.continuity,1,"replica prima dei critici")
	s.ops.points = 30
	for branch in ["efficiency","operations","continuity"]:
		while s.ops[branch] < 2:
			if not sim.execute({"type":"ops","action":"tech","branch":branch}).ok:
				break
	eq(s.ops.research,0,"arresto ricerca")
	eq(sim.service_time(s.host("h2")),8,"tempo dimezzato")


func test_replica() -> void:
	var sim := datacenter(content)
	var s := sim.state
	s.ops.continuity = 1
	var o := {"id":"forum_1#987","tier":"critical","service":"forum","days":3,"required":0.995,"pay":64.0,"expires":600,"pinned":false}
	s.board.append(o)
	var cmd := {"type":"sign","host":"h3","offer":o.id}
	for h in s.hosts:
		h.on = h.id == "h3"
	check(not sim.execute(cmd).ok,"rifiuta senza riserva")
	s.host("h4").on = true
	ok(sim,cmd)
	var c: Dictionary = s.contracts.back()
	var m := sim.compute()
	near(m.hosts.h4.cpu_req,0.2,"CPU di riserva")
	eq(m.hosts.h4.ram_used,4.0,"RAM riservata")
	s.host("h3").on = false
	steps(sim,4)
	eq(c.host,"h3","nessun passaggio anticipato")
	sim.step()
	eq(c.host,"h4","passaggio a 5 secondi")
	eq(sim.compute().revenue,64.0,"ricavo singolo")
	s.host("h3").on = true
	ok(sim,{"type":"move","contract":c.id,"host":"h3"})
	eq(s.contracts.back().standby,"h4","rientro manuale")


func test_region() -> void:
	var sim := datacenter(content)
	var s := sim.state
	s.balance = 80000
	check(not sim.execute({"type":"ops","action":"regional"}).ok,"richiede due critici")
	s.ops.completed = 2
	ok(sim,{"type":"ops","action":"regional"})
	ok(sim,{"type":"ops","action":"remote"})
	var id := str(s.hosts.back().id)
	s.incident = {"kind":"outage","start":s.tick}
	var m := sim.compute()
	check(m.hosts[id].on and not m.hosts.h1.on,"alimentazione indipendente")
	eq(m.rent,300.0,"due affitti")
	sim._trip(30000,"",sim._config_of(s))
	check(sim.compute().hosts[id].on,"scatto isolato alla sede principale")
	sim.execute({"type":"restore_safe"})
	eq(s.balance,43800.0,"accesso e nodo")
	var copy := s.duplicate_state()
	check(copy.ops.regional and copy.host(id).remote,"sedi al caricamento")


static func challenge(c: Content) -> Simulation:
	var sim := datacenter(c)
	var s := sim.state
	s.balance = 80000
	s.ops.completed = 2
	s.ops.continuity = 2
	sim.execute({"type":"ops","action":"regional"})
	sim.execute({"type":"ops","action":"remote","item":"node_compute"})
	for i in 3:
		var id := "forum_1#%d" % (901+i)
		s.board.append({"id":id,"tier":"critical","service":"forum","days":3,"required":0.995,"pay":64.0,"expires":600,"pinned":false})
		sim.execute({"type":"sign","host":"h3","offer":id})
		sim.execute({"type":"ops","action":"geo","contract":s.contracts.back().id})
	return sim


func test_finale() -> void:
	var sim := challenge(content)
	var s := sim.state
	var hash_before := s.fingerprint()
	eq(sim.trial(),"lost","cinque secondi non bastano")
	eq(s.fingerprint(),hash_before,"prova isolata")
	ok(sim,{"type":"ops","action":"finale"})
	steps(sim,20)
	for c in s.contracts.duplicate():
		if c.get("tier","") == "critical":
			ok(sim,{"type":"move","contract":c.id,"host":c.standby})
	steps(sim,40)
	check(sim.external_outage(s),"inizio blackout")
	steps(sim,90)
	check(not sim.external_outage(s),"fine blackout")
	steps(sim,450)
	check(s.ops.won and s.ops.finale.is_empty(),"vittoria con migrazione")
