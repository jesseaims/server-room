extends TestCase
## Fase 3: bacheca, qualità giornaliera, penali, rinnovi, picchi, consegne, registro.

const DAY := 600


## Partita con la demo conclusa, un tower acceso e nessun contratto, all'inizio di un giorno.
func _open(upgrades: bool = true, hosts: int = 2) -> Simulation:
	var s := GameState.create_new(content, 7)
	s.clock_started = true
	s.victory = true
	s.victory_ack = true
	s.objective_stage = Simulation.STAGE_DONE
	s.balance = 1000.0
	s.hosts[0]["on"] = true
	if hosts > 1:
		s.hosts.append(GameState.new_host("h2", "tower_used", 1, 120.0))
		s.hosts[1]["on"] = true
	if upgrades:
		s.upgrades = ["power_line", "network_25"]
		s.power_limit_w = 450.0
		s.bandwidth_mbps = 25.0
	return Simulation.new(content, s)


func _post(sim: Simulation, service: String, tier: String = "standard") -> String:
	var o := {"id": "%s_1#900" % service, "service": service, "tier": tier, "expires": 999999, "pinned": false}
	if tier == "job":
		o["pay"] = sim.job_pay(service)
	else:
		var tr: Dictionary = content.board["tiers"][tier]
		o.merge({"pay": float(content.services[service]["pay"]) * float(tr["pay_mult"]), "days": int(tr["days"]), "required": float(tr["required"])})
	sim.state.board.append(o)
	return o["id"]


func _sign(sim: Simulation, service: String, tier: String = "standard", host: String = "h1") -> Dictionary:
	var r := ok(sim, {"type": "sign", "offer": _post(sim, service, tier), "host": host})
	return sim.state.contract(str(r.get("contract", "")))


func _kinds(sim: Simulation) -> Array:
	return sim.drain_events().map(func(e: Dictionary) -> String: return str(e["kind"]))


func test_board_opens_after_victory_and_rotates() -> void:
	check(new_sim().state.board.is_empty(), "nessuna bacheca nel tutorial")
	var sim := _open()
	eq(sim.state.board.size(), 3, "tre offerte")
	var exp: Array = sim.state.board.map(func(o: Dictionary) -> int: return int(o["expires"]))
	exp.sort()
	eq(exp, [120, 240, 360], "scadenze sfalsate")
	var first: Array = sim.state.board.map(func(o: Dictionary) -> String: return str(o["id"]))
	steps(sim, 119)
	eq(sim.state.board.map(func(o: Dictionary) -> String: return str(o["id"])), first, "stabili per 119 s")
	sim.step()
	eq(sim.state.board.size(), 3, "ancora tre")
	eq(sim.state.board.filter(func(o: Dictionary) -> bool: return first.has(str(o["id"]))).size(), 2, "una sola cambia")
	steps(sim, 3000)
	eq(sim.state.board.size(), 3, "sempre tre dopo cinque giorni")


func test_pin() -> void:
	var sim := _open()
	var id := ""
	for o in sim.state.board:
		if int(o["expires"]) == 120:
			id = str(o["id"])
	ok(sim, {"type": "pin", "offer": id})
	eq(sim.execute({"type": "pin", "offer": id})["error"], "err.same_state", "si fissa una volta sola")
	steps(sim, 599)
	check(not sim.state.board_offer(id).is_empty(), "resta per un giorno")
	sim.step()
	check(sim.state.board_offer(id).is_empty(), "poi scade")


func test_offers_always_reachable() -> void:
	for rep: float in [10.0, 30.0, 100.0]:
		for upgraded: bool in [false, true]:
			var sim := _open(upgraded)
			sim.state.reputation = rep
			var seen := {}
			for i in 120:
				steps(sim, 120)
				sim.state.balance = 1000.0
				for o in sim.state.board:
					check(sim.offer_feasible(sim.state, str(o["service"]), str(o["tier"])), "offerta raggiungibile %s" % str(o))
					check(str(o["tier"]) != "critical", "nessun critico senza replica")
					check(rep >= 25.0 or str(o["tier"]) != "premium", "premium solo da 25")
					seen[str(o["service"]) + "/" + str(o["tier"])] = true
			for k: String in ["forum/standard", "archive/standard", "shop/standard", "render/job"]:
				check(seen.has(k), "compare %s" % k)
			eq(seen.has("forum/premium"), rep >= 25.0, "premium a reputazione %d" % int(rep))
			check(not seen.has("shop/premium"), "negozio premium irraggiungibile su un tower")


func test_sla_exact_threshold() -> void:
	# 540 secondi pieni su 600 = 90% esatto: superato. Un secondo in meno: fallito.
	for down: int in [60, 61]:
		var sim := _open()
		var c := _sign(sim, "archive")
		eq(sim.sla_status(c)["downtime"], 60, "fermo concesso all'inizio")
		ok(sim, {"type": "suspend", "contract": c["id"]})
		steps(sim, down)
		ok(sim, {"type": "resume", "contract": c["id"]})
		# Ogni comando sostituisce lo stato: il contratto va riletto.
		c = sim.state.contract(str(c["id"]))
		eq(sim.sla_status(c)["downtime"], 0, "fermo esaurito")
		eq(sim.sla_status(c)["lost"], down == 61, "soglia persa solo oltre il limite")
		steps(sim, DAY - down)
		var k := _kinds(sim)
		eq(k.has("block_ok"), down == 60, "esito con %d s di fermo" % down)
		near(sim.state.reputation, 14.0 if down == 60 else 7.0, "reputazione")
		near(sim.state.stats["penalties"], 0.0 if down == 60 else 39.0, "penale 15% di 260 cr")
		check(k.has("expired") and sim.state.contracts.is_empty(), "scade dopo un giorno")


func test_two_failures_close() -> void:
	var sim := _open()
	var c := _sign(sim, "forum", "premium")
	near(c["pay"], 44.8, "tariffa premium")
	ok(sim, {"type": "suspend", "contract": c["id"]})
	steps(sim, DAY)
	eq(sim.state.contracts.size(), 1, "resta dopo il primo giorno fallito")
	steps(sim, DAY)
	check(_kinds(sim).has("terminated") and sim.state.contracts.is_empty(), "chiuso al secondo")
	near(sim.state.reputation, 4.0, "10 − 3 − 3")
	near(sim.state.stats["penalties"], 2.0 * 67.2, "una penale per giorno, nessuna doppia alla scadenza")


func test_failure_then_success_resets() -> void:
	var sim := _open()
	var c := _sign(sim, "archive")
	ok(sim, {"type": "renew", "contract": c["id"], "value": true})
	for i in 2:
		ok(sim, {"type": "suspend", "contract": c["id"]})
		steps(sim, DAY)
		ok(sim, {"type": "resume", "contract": c["id"]})
		steps(sim, DAY)
	eq(sim.state.contracts.size(), 1, "due fallimenti non consecutivi non chiudono")


func test_renewal_only_if_authorized() -> void:
	var sim := _open()
	var c := _sign(sim, "archive")
	eq(c["renew"], false, "rinnovo spento all'inizio")
	ok(sim, {"type": "renew", "contract": c["id"], "value": true})
	steps(sim, DAY)
	check(_kinds(sim).has("renewed") and sim.state.contracts.size() == 1, "rinnovato")
	ok(sim, {"type": "renew", "contract": c["id"], "value": false})
	steps(sim, DAY)
	check(_kinds(sim).has("expired") and sim.state.contracts.is_empty(), "non rinnovato")
	near(sim.state.reputation, 17.0, "due giorni riusciti")


func test_withdrawal_cost() -> void:
	var sim := _open()
	var c := _sign(sim, "shop")
	var before: float = sim.state.balance
	ok(sim, {"type": "close", "contract": c["id"]})
	near(before - sim.state.balance, 45.0, "un minuto di tariffa")
	near(sim.state.reputation, 9.0, "un punto")
	var poor := _sign(sim, "shop")
	sim.state.balance = 10.0
	ok(sim, {"type": "close", "contract": poor["id"]})
	near(sim.state.balance, 0.0, "mai sotto zero")
	var t := ok(sim, {"type": "sign", "offer": "forum_a", "host": "h1"})
	ok(sim, {"type": "close", "contract": t["contract"]})
	near(sim.state.reputation, 8.0, "i clienti iniziali si disdicono gratis")


func test_replace_is_not_an_escape() -> void:
	var sim := _open()
	var c := _sign(sim, "radio")
	eq(sim.execute({"type": "replace", "contract": c["id"], "offer": "forum_a"})["error"], "err.invalid", "sostituzione vietata")
	eq(sim.state.contracts.size(), 1, "contratto intatto")


func test_peaks() -> void:
	var sim := _open()
	var c := _sign(sim, "shop")
	var radio := _sign(sim, "radio", "standard", "h2")
	steps(sim, 140)
	check(_kinds(sim).has("peak_soon"), "avviso 60 s prima dei saldi")
	near(sim.compute()["contracts"][c["id"]]["quality"], 1.0, "prima dei saldi")
	steps(sim, 60)
	near(sim.compute()["contracts"][c["id"]]["quality"], 4.0 / 6.0, "saldi: CPU raddoppiata")
	near(sim.compute()["net_used"], 22.0, "saldi: rete raddoppiata")
	steps(sim, 90)
	near(sim.compute()["contracts"][c["id"]]["quality"], 1.0, "fine dei saldi")
	steps(sim, 130)
	near(sim.compute()["net_used"], 26.0, "tramonto: radio a 20 Mbps")
	near(sim.compute()["contracts"][radio["id"]]["quality"], 25.0 / 26.0, "linea appena satura")
	steps(sim, 60)
	near(sim.compute()["net_used"], 16.0, "dopo il tramonto")
	# Firma a meno di 60 s dal picco: il primo viene saltato.
	var late := _open()
	steps(late, 141)
	var lc := _sign(late, "shop")
	steps(late, 60)
	near(late.compute()["contracts"][lc["id"]]["quality"], 1.0, "nessun picco senza preavviso")
	eq(late.next_peak(lc, late.state.tick)["start"], 800, "prossimo picco il giorno dopo")


func test_render_single_payment() -> void:
	var sim := _open()
	var c := _sign(sim, "render", "job")
	near(sim.compute()["revenue"], 0.0, "nessun ricavo continuo")
	near(sim.compute()["contracts"][c["id"]]["quality"], 0.5, "mezza velocità su un tower")
	eq(sim.job_eta(c, 0.5), 240, "consegna all'ultimo secondo utile")
	steps(sim, 239)
	eq(sim.state.contracts.size(), 1, "non ancora")
	var before := sim.state.balance
	sim.step()
	near(sim.state.balance - before, 156.0, "pagamento unico", 0.2)
	eq(_kinds(sim).count("job_done"), 1, "una sola consegna")
	steps(sim, 300)
	near(sim.state.ledger[-1]["jobs"], 156.0, "registrato una volta")
	near(sim.state.reputation, 12.0, "consegna riuscita: +2 di reputazione")
	var late := _open()
	var lc := _sign(late, "render", "job")
	ok(late, {"type": "power", "host": "h1", "on": false})
	late.step()
	ok(late, {"type": "power", "host": "h1", "on": true})
	steps(late, 239)
	check(_kinds(late).has("job_failed") and late.state.contract(lc["id"]).is_empty(), "un secondo di fermo: scaduto")
	near(late.state.stats["revenue"], 0.0, "nessun pagamento")


func test_peak_overload_is_announced() -> void:
	# Con 260 W: forum e negozio insieme reggono ora, ma non durante i saldi.
	var sim := _open(false)
	ok(sim, {"type": "profile", "host": "h2", "profile": "eco"})
	sim.state.power_limit_w = 245.0
	var id := _post(sim, "shop")
	var r := sim.execute({"type": "sign", "offer": id, "host": "h1"})
	eq(r["error"], "err.overload", "avviso prima della firma")
	eq(r["peak"], true, "per il picco")
	near(r["watts"], 260.0, "lettura prevista")
	r = sim.execute({"type": "sign", "offer": id, "host": "h1", "force": true})
	check(bool(r["ok"]) and not sim.state.tripped, "firmando comunque non scatta subito")
	steps(sim, 200)
	eq(sim.state.tripped, false, "regge fino ai saldi")
	sim.step()
	eq(sim.state.tripped, true, "scatta durante i saldi")
	var tick := sim.state.tick
	ok(sim, {"type": "restore_safe"})
	eq(sim.state.contracts.size(), 1, "contratto conservato")
	steps(sim, 90)
	eq(sim.state.tick, tick + 90, "la configurazione sicura regge il resto dei saldi")


func test_forced_sign_returns_offer() -> void:
	var sim := _open(false)
	sim.state.hosts[1]["on"] = true
	sim.state.power_limit_w = 210.0
	var id := _post(sim, "forum")
	sim.execute({"type": "sign", "offer": id, "host": "h1", "force": true})
	eq(sim.state.tripped, true, "scattato")
	ok(sim, {"type": "restore_safe"})
	check(not sim.state.board_offer(id).is_empty() and sim.state.contracts.is_empty(), "offerta di nuovo in bacheca")


func test_ledger_matches_balance() -> void:
	var sim := _open()
	_sign(sim, "shop")
	_sign(sim, "render", "job", "h2")
	steps(sim, 1500)
	var net := 0.0
	for e in sim.state.ledger:
		net += float(e["revenue"]) + float(e["jobs"]) - float(e["energy"]) - float(e["fees"]) - float(e["penalties"]) - float(e["purchases"])
	near(1000.0 + net, sim.state.balance, "il registro spiega il saldo", 0.001)
	eq(sim.state.ledger.size(), 3, "una riga per giorno")


func test_forecast_has_no_effects() -> void:
	var sim := _open()
	var id := _post(sim, "forum")
	var fp := sim.state.fingerprint()
	var f := sim.forecast({"type": "sign", "offer": id, "host": "h1"})
	var base := sim.forecast({})
	near(float(f["delta"]) - float(base["delta"]), 32.0 - 40.0 * 0.02, "forum in un minuto")
	eq(sim.state.fingerprint(), fp, "stato invariato")


func test_save_resume_same_result() -> void:
	var run := func(reload: bool) -> String:
		var sim := _open()
		_sign(sim, "shop")
		ok(sim, {"type": "renew", "contract": "c1", "value": true})
		steps(sim, 333)
		if reload:
			var svc := SaveService.new("user://test_saves_eco/")
			check(bool(svc.save(sim.state, 1)["ok"]), "salvato")
			var s := GameState.new()
			s.apply_dict(svc.load_game()["state"])
			sim = Simulation.new(content, s)
		steps(sim, 900)
		return sim.state.fingerprint()
	eq(run.call(false), run.call(true), "ripresa identica con contratti, bacheca e reputazione")


func test_version_1_save() -> void:
	var sim := new_sim()
	ok(sim, {"type": "power", "host": "h1", "on": true})
	ok(sim, {"type": "sign", "offer": "forum_a", "host": "h1"})
	steps(sim, 50)
	var d := sim.state.to_dict()
	d["schema_version"] = 1
	for k in ["reputation", "board", "board_next", "board_seq", "ledger"]:
		d.erase(k)
	for k in ["penalties", "blocks_ok", "blocks_failed", "jobs_done", "premium_done"]:
		(d["stats"] as Dictionary).erase(k)
	eq(GameState.validate_dict(d), "", "versione 1 accettata")
	for won: bool in [false, true]:
		d["victory"] = won
		var s := GameState.new()
		s.apply_dict(d)
		var old := Simulation.new(content, s)
		near(old.state.reputation, 10.0, "reputazione iniziale")
		eq(old.state.board.size(), 3 if won else 0, "bacheca solo dopo la vittoria")
		steps(old, 100)
		eq(old.state.contracts.size(), 1, "i contratti iniziali non scadono")
