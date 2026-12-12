extends TestCase
## Test numerici della sezione 3 e tabella di accettazione della sezione 8.


func _forum_start() -> Simulation:
	var sim := new_sim()
	ok(sim, {"type": "power", "host": "h1", "on": true})
	ok(sim, {"type": "sign", "offer": "forum_a", "host": "h1"})
	return sim


func _radio_start() -> Simulation:
	var sim := new_sim()
	ok(sim, {"type": "power", "host": "h1", "on": true})
	ok(sim, {"type": "sign", "offer": "radio", "host": "h1"})
	return sim


func test_initial_state() -> void:
	var sim := new_sim()
	near(sim.state.balance, 60.0, "saldo iniziale")
	var m := sim.compute()
	near(m["watts"], 40.0, "servizi base 40 W")
	near(m["margin"], 0.0, "nessun addebito prima della firma")
	eq(sim.state.clock_started, false, "tempo fermo")
	eq(sim.advance(10.0), 0, "nessun tick prima del primo contratto")
	var r := sim.execute({"type": "speed", "value": 1})
	eq(r["error"], "err.clock_not_started", "velocità rifiutata prima del contratto")
	ok(sim, {"type": "power", "host": "h1", "on": true})
	near(sim.compute()["watts"], 120.0, "tower acceso inattivo: 40 -> 120 W")
	eq(sim.state.objective_stage, Simulation.STAGE_SIGN, "obiettivo avanzato dopo accensione")


func test_forum_60_ticks() -> void:
	var sim := _forum_start()
	var m := sim.compute()
	near(m["watts"], 160.0, "forum 160 W")
	near(m["margin"], 26.8, "forum 26,8 cr/min netti")
	near(m["net_used"], 4.0, "rete 4 Mbps")
	near(m["net_cap"], 10.0, "rete 10 Mbps")
	steps(sim, 60)
	near(sim.state.balance, 86.80, "60 tick forum -> 86,80", 0.0001)


func test_first_credit_within_one_second() -> void:
	var sim := _forum_start()
	eq(sim.state.speed, 1, "tempo avviato alla firma")
	var before := sim.state.balance
	var n := sim.advance(0.5)
	check(n >= 1, "primo accredito entro un secondo reale")
	check(sim.state.balance > before, "saldo aumentato")


func test_forum_goal_135_ticks() -> void:
	var sim := _forum_start()
	steps(sim, 134)
	check(sim.state.balance < 120.0, "a 134 tick non ancora 120")
	eq(sim.state.objective_stage, Simulation.STAGE_GOAL, "obiettivo 120 non raggiunto")
	steps(sim, 1)
	check(sim.state.balance >= 120.0, "135 tick -> 120")
	eq(sim.state.objective_stage, Simulation.STAGE_BUY_TOWER, "obiettivo 120 raggiunto")


func test_radio_90_ticks_and_buy() -> void:
	var sim := _radio_start()
	var m := sim.compute()
	near(m["watts"], 200.0, "radio 200 W")
	near(m["margin"], 40.0, "radio 40 cr/min")
	near(sim.eta_to(120.0), 90.0, "ETA 90 s", 0.001)
	steps(sim, 89)
	var r := sim.execute({"type": "buy", "item": "tower_used"})
	eq(r["error"], "err.no_funds", "acquisto rifiutato senza saldo a 89 tick")
	eq(sim.state.hosts.size(), 1, "nessun tower aggiunto")
	steps(sim, 1)
	near(sim.state.balance, 120.0, "90 tick radio -> 120", 0.0001)
	ok(sim, {"type": "buy", "item": "tower_used"})
	eq(sim.state.hosts.size(), 2, "secondo tower installato")
	eq(bool(sim.state.host("h2")["on"]), false, "installato spento")
	near(sim.state.balance, 0.0, "saldo esattamente pari al prezzo", 0.0001)


func test_radio_overload_and_restore() -> void:
	var sim := _radio_start()
	steps(sim, 90)
	ok(sim, {"type": "buy", "item": "tower_used"})
	var before_fp := sim.state.fingerprint()
	var p := sim.preview({"type": "power", "host": "h2", "on": true})
	eq(p["error"], "err.overload", "anteprima rileva sovraccarico")
	near(p["after"]["watts"], 280.0, "proiezione 280 W")
	var r := sim.execute({"type": "power", "host": "h2", "on": true})
	eq(r["error"], "err.overload", "accensione bloccata in attesa di conferma")
	near(r["excess"], 20.0, "eccedenza 20 W")
	eq(r["host"], "h2", "macchina che cambierà stato")
	eq(sim.state.fingerprint(), before_fp, "stato intatto dopo rifiuto")
	near(sim.compute()["watts"], 200.0, "contatore reale resta a 200 W")
	var balance := sim.state.balance
	var f := sim.execute({"type": "power", "host": "h2", "on": true, "force": true})
	eq(f.get("tripped", false), true, "prova comunque: scatta il contatore")
	eq(sim.state.tripped, true, "stato blackout")
	eq(sim.state.speed, 0, "pausa")
	near(sim.state.trip_reading_w, 280.0, "ultima lettura 280 W")
	near(sim.compute()["watts"], 40.0, "tower spenti")
	eq(sim.advance(5.0), 0, "nessun avanzamento durante il blackout")
	ok(sim, {"type": "restore_safe"})
	eq(sim.state.tripped, false, "contatore ripristinato")
	eq(sim.state.hosts.size(), 2, "secondo PC resta acquistato (nessun duplicato)")
	eq(bool(sim.state.host("h2")["on"]), false, "secondo PC spento")
	eq(bool(sim.state.host("h1")["on"]), true, "primo PC riacceso")
	near(sim.state.balance, balance, "nessun costo di ripristino", 0.0001)
	near(sim.compute()["watts"], 200.0, "configurazione sicura 200 W")
	eq(sim.state.contracts.size(), 1, "contratto radio conservato")


func test_forum_second_tower_idle_240() -> void:
	var sim := _forum_start()
	steps(sim, 135)
	ok(sim, {"type": "buy", "item": "tower_used"})
	var r := ok(sim, {"type": "power", "host": "h2", "on": true})
	check(not r.get("tripped", false), "nessuno scatto")
	near(sim.compute()["watts"], 240.0, "forum + tower inattivo 240 W")


func test_two_forums_normal_detected() -> void:
	var sim := _forum_start()
	steps(sim, 135)
	ok(sim, {"type": "buy", "item": "tower_used"})
	ok(sim, {"type": "power", "host": "h2", "on": true})
	check(sim.offer_available("forum_b"), "secondo forum comparso dopo l'acquisto")
	var fp := sim.state.fingerprint()
	var r := sim.execute({"type": "sign", "offer": "forum_b", "host": "h2"})
	eq(r["error"], "err.overload", "due forum su normale: rilevato prima della conferma")
	near(r["watts"], 280.0, "280 W previsti")
	eq(sim.state.fingerprint(), fp, "nessuna firma senza conferma")


func test_two_forums_eco() -> void:
	var sim := _forum_start()
	steps(sim, 135)
	ok(sim, {"type": "buy", "item": "tower_used"})
	ok(sim, {"type": "profile", "host": "h1", "profile": "eco"})
	ok(sim, {"type": "profile", "host": "h2", "profile": "eco"})
	ok(sim, {"type": "power", "host": "h2", "on": true})
	ok(sim, {"type": "sign", "offer": "forum_b", "host": "h2"})
	var m := sim.compute()
	near(m["watts"], 240.0, "due forum Eco 240 W")
	near(m["margin"], 57.2, "margine 57,2 cr/min")
	for cid in m["contracts"]:
		near(m["contracts"][cid]["quality"], 1.0, "qualità 100%")
	eq(sim.state.objective_stage, Simulation.STAGE_TWO_CLIENTS, "obiettivo due clienti")
	var b := sim.state.balance
	steps(sim, 29)
	eq(sim.state.victory, false, "non ancora vittoria a 29 tick")
	steps(sim, 1)
	near(sim.state.balance - b, 28.60, "+28,60 cr in 30 tick", 0.0001)
	eq(sim.state.victory, true, "obiettivo raggiunto")
	eq(sim.state.speed, 0, "pausa sul riepilogo")
	ok(sim, {"type": "continue"})
	eq(sim.state.speed, 1, "si può continuare")


func test_eco_preview_values() -> void:
	var sim := _forum_start()
	var p := sim.preview({"type": "profile", "host": "h1", "profile": "eco"})
	near(p["before"]["watts"] - p["after"]["watts"], 20.0, "Eco risparmia 20 W con un forum")
	near(p["after"]["hosts"]["h1"]["cpu_cap"], 2.0, "capacità sacrificata: 2 core su 4")
	near(p["after"]["contracts"]["c1"]["quality"], 1.0, "forum resta al 100%")


func test_mixed_eco_normal_260_exact() -> void:
	var sim := _forum_start()
	steps(sim, 135)
	ok(sim, {"type": "buy", "item": "tower_used"})
	ok(sim, {"type": "profile", "host": "h2", "profile": "eco"})
	ok(sim, {"type": "power", "host": "h2", "on": true})
	var r := ok(sim, {"type": "sign", "offer": "forum_b", "host": "h2"})
	check(not r.get("tripped", false), "260 W non supera 260 (scatto solo se strettamente superiore)")
	near(sim.compute()["watts"], 260.0, "260 W")


func test_radio_forum_bandwidth() -> void:
	var sim := _radio_start()
	steps(sim, 90)
	ok(sim, {"type": "buy", "item": "tower_used"})
	steps(sim, 113)
	ok(sim, {"type": "buy", "item": "power_line"})
	near(sim.state.power_limit_w, 450.0, "linea 450 W")
	ok(sim, {"type": "power", "host": "h2", "on": true})
	ok(sim, {"type": "sign", "offer": "forum_a", "host": "h2"})
	var m := sim.compute()
	for cid in m["contracts"]:
		near(m["contracts"][cid]["quality"], 10.0 / 14.0, "qualità 10/14", 0.0001)
		eq(m["contracts"][cid]["bottleneck"], "net", "vincolo attivo: rete")
	near(m["watts"], 320.0, "320 W su 450")
	while sim.state.balance < 60.0:
		sim.step()
	ok(sim, {"type": "buy", "item": "network_25"})
	m = sim.compute()
	for cid in m["contracts"]:
		near(m["contracts"][cid]["quality"], 1.0, "100% a 25 Mbps")


func test_radio_swap_free() -> void:
	var sim := _radio_start()
	steps(sim, 90)
	ok(sim, {"type": "buy", "item": "tower_used"})
	var b := sim.state.balance
	var c: String = sim.state.contracts[0]["id"]
	ok(sim, {"type": "replace", "contract": c, "offer": "forum_a"})
	near(sim.state.balance, b, "sostituzione gratuita", 0.0001)
	eq(sim.state.contracts.size(), 1, "un solo contratto")
	eq(sim.state.contracts[0]["offer"], "forum_a", "ora forum")
	check(sim.offer_available("radio"), "la radio torna disponibile")
	ok(sim, {"type": "power", "host": "h2", "on": true})
	near(sim.compute()["watts"], 240.0, "ora l'accensione riesce")


func test_balance_exact_price_no_insolvency() -> void:
	var sim := _forum_start()
	sim.state.balance = 120.0
	ok(sim, {"type": "buy", "item": "tower_used"})
	near(sim.state.balance, 0.0, "saldo zero")
	sim.step()
	eq(sim.state.insolvent, false, "nessuna insolvenza con margine positivo")
	check(sim.state.balance > 0.0, "il saldo cresce")


func test_preview_pause_cancel_no_side_effects() -> void:
	var sim := _forum_start()
	steps(sim, 140)
	ok(sim, {"type": "speed", "value": 0})
	var fp := sim.state.fingerprint()
	var rng := sim.state.rng_state
	sim.preview({"type": "buy", "item": "tower_used"})
	sim.preview({"type": "profile", "host": "h1", "profile": "eco"})
	eq(sim.advance(10.0), 0, "in pausa nessun tick")
	eq(sim.state.fingerprint(), fp, "nessun guadagno, acquisto o cambiamento")
	eq(sim.state.rng_state, rng, "sequenza casuale invariata")
	eq(sim.drain_events().size() > 0, true, "eventi dei comandi reali presenti")


func test_ram_refusal() -> void:
	var sim := _forum_start()
	ok(sim, {"type": "sign", "offer": "radio", "host": "h1"})
	sim.state.balance = 200.0
	ok(sim, {"type": "buy", "item": "tower_used"})
	var fp := sim.state.fingerprint()
	var r := sim.execute({"type": "sign", "offer": "forum_b", "host": "h1"})
	eq(r["error"], "err.ram", "RAM insufficiente rifiutata")
	eq(sim.state.fingerprint(), fp, "stato intatto")
	var q: float = sim.compute()["contracts"]["c1"]["quality"]
	near(q, 4.0 / 6.0, "CPU condivisa: 4/6", 0.0001)


func test_suspend_resume_close() -> void:
	var sim := _forum_start()
	var cid: String = sim.state.contracts[0]["id"]
	ok(sim, {"type": "suspend", "contract": cid})
	var m := sim.compute()
	near(m["revenue"], 0.0, "sospeso: nessuna entrata")
	near(m["hosts"]["h1"]["ram_used"], 0.0, "RAM liberata")
	near(m["hosts"]["h1"]["disk_used"], 30.0, "disco conservato")
	check(not sim.offer_available("forum_a"), "offerta non duplicata mentre sospesa")
	ok(sim, {"type": "resume", "contract": cid})
	near(sim.compute()["revenue"], 32.0, "riattivato")
	ok(sim, {"type": "close", "contract": cid})
	near(sim.compute()["hosts"]["h1"]["disk_used"], 0.0, "chiusura libera il disco")
	check(sim.offer_available("forum_a"), "offerta tutorial di nuovo disponibile")


func test_invalid_commands_leave_state() -> void:
	var sim := _forum_start()
	var fp := sim.state.fingerprint()
	for cmd in [
		{"type": "nope"},
		{"type": "power", "host": "h9", "on": true},
		{"type": "power", "host": "h1", "on": true},
		{"type": "buy", "item": "gold"},
		{"type": "sign", "offer": "forum_a", "host": "h1"},
		{"type": "move", "contract": "c1", "host": "h1"},
		{"type": "speed", "value": 2},
		{"type": "restore_safe"},
		{"type": "minimal_restart"},
	]:
		var r := sim.execute(cmd)
		check(not bool(r["ok"]), "comando non valido rifiutato: %s" % str(cmd))
	eq(sim.state.fingerprint(), fp, "stato intatto")


func test_insolvency_minimal_restart() -> void:
	var sim := _forum_start()
	sim.state.balance = 0.2
	var cid: String = sim.state.contracts[0]["id"]
	ok(sim, {"type": "suspend", "contract": cid})
	check(sim.compute()["margin"] < 0.0, "margine negativo")
	steps(sim, 10)
	eq(sim.state.insolvent, true, "insolvenza rilevata")
	near(sim.state.balance, 0.0, "addebiti interrotti a zero")
	eq(sim.state.speed, 0, "in pausa")
	var plan := sim.minimal_restart_plan()
	eq(plan["forum"], "forum_a", "piano: forum recuperato")
	eq(sim.state.insolvent, true, "il piano non modifica lo stato")
	ok(sim, {"type": "minimal_restart"})
	eq(sim.state.insolvent, false, "ripartito")
	eq(sim.state.host("h1")["profile"], "eco", "primo PC in Eco")
	near(sim.state.balance, 0.0, "nessun credito regalato")
	check(sim.compute()["margin"] > 0.0, "margine positivo")


func test_determinism() -> void:
	var cmds := [
		{"at": 0, "c": {"type": "power", "host": "h1", "on": true}},
		{"at": 0, "c": {"type": "sign", "offer": "radio", "host": "h1"}},
		{"at": 95, "c": {"type": "buy", "item": "tower_used"}},
		{"at": 96, "c": {"type": "replace", "contract": "c1", "offer": "forum_a"}},
		{"at": 97, "c": {"type": "profile", "host": "h2", "profile": "eco"}},
		{"at": 98, "c": {"type": "power", "host": "h2", "on": true}},
		{"at": 99, "c": {"type": "sign", "offer": "forum_b", "host": "h2"}},
	]
	var a := _replay(cmds, 200)
	var b := _replay(cmds, 200)
	eq(a, b, "stessi comandi -> stesso stato")


func _replay(cmds: Array, total: int) -> String:
	var sim := new_sim()
	for t in total:
		for e in cmds:
			if int(e["at"]) == t:
				sim.execute(e["c"])
		sim.advance(0.37)
		sim.advance(0.63)
	return sim.state.fingerprint()


func test_streak_resets_on_drop() -> void:
	var sim := _forum_start()
	steps(sim, 135)
	ok(sim, {"type": "buy", "item": "tower_used"})
	ok(sim, {"type": "profile", "host": "h2", "profile": "eco"})
	ok(sim, {"type": "power", "host": "h2", "on": true})
	ok(sim, {"type": "sign", "offer": "forum_b", "host": "h2"})
	steps(sim, 20)
	eq(sim.state.streak, 20, "20 secondi validi")
	ok(sim, {"type": "suspend", "contract": "c2"})
	sim.step()
	eq(sim.state.streak, 0, "serie azzerata")
