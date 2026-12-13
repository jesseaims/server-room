extends TestCase
## Persistenza: ripresa, backup, file corrotti, versioni future.

const DIR := "user://test_saves/"


func test_isolated_copy() -> void:
	if not OS.get_cmdline_user_args().has("copia"):
		return
	var loaded := SaveService.new("user://copia/").load_game()
	check(loaded.ok,"lettura copia")
	if loaded.ok:
		var s := GameState.new()
		s.apply_dict(loaded.state)
		var sim := Simulation.new(content,s)
		print("  [copia] sede %s, tick %d, saldo %.2f, margine %.2f, rack occupati %d" % [s.site,s.tick,s.balance,sim.compute().margin,sim.occupied(s)])
		var tick := s.tick
		steps(sim,60)
		eq(s.tick,tick+60,"ripresa dalla copia")


func _clean() -> void:
	var d := DirAccess.open("user://")
	if d == null:
		return
	if not d.dir_exists("test_saves"):
		d.make_dir("test_saves")
	var sd := DirAccess.open(DIR)
	for f in sd.get_files():
		sd.remove(f)


func _eco_two_forums() -> Simulation:
	var sim := new_sim()
	ok(sim, {"type": "power", "host": "h1", "on": true})
	ok(sim, {"type": "sign", "offer": "forum_a", "host": "h1"})
	steps(sim, 135)
	ok(sim, {"type": "buy", "item": "tower_used"})
	ok(sim, {"type": "profile", "host": "h1", "profile": "eco"})
	ok(sim, {"type": "profile", "host": "h2", "profile": "eco"})
	ok(sim, {"type": "power", "host": "h2", "on": true})
	ok(sim, {"type": "sign", "offer": "forum_b", "host": "h2"})
	return sim


func test_resume_streak_17_plus_13() -> void:
	_clean()
	var sim := _eco_two_forums()
	steps(sim, 17)
	eq(sim.state.streak, 17, "17 secondi di obiettivo")
	var svc := SaveService.new(DIR)
	var r := svc.save(sim.state, 1000)
	check(bool(r["ok"]), "salvataggio riuscito")
	var l := svc.load_game()
	check(bool(l["ok"]), "caricamento riuscito")
	var s2 := GameState.new()
	s2.apply_dict(l["state"])
	var sim2 := Simulation.new(content, s2)
	eq(sim2.state.fingerprint(), sim.state.fingerprint(), "stato identico dopo il riavvio")
	steps(sim2, 12)
	eq(sim2.state.victory, false, "12 secondi non bastano")
	steps(sim2, 1)
	eq(sim2.state.victory, true, "bastano altri 13 secondi")


func test_corrupt_main_recovers_backup() -> void:
	_clean()
	var sim := _eco_two_forums()
	var svc := SaveService.new(DIR)
	check(bool(svc.save(sim.state, 1)["ok"]), "primo salvataggio")
	var first_balance := sim.state.balance
	steps(sim, 5)
	check(bool(svc.save(sim.state, 2)["ok"]), "secondo salvataggio con backup")
	check(FileAccess.file_exists(svc.path_backup()), "backup presente")
	var f := FileAccess.open(svc.path_main(), FileAccess.WRITE)
	f.store_string("{\"state\": {\"tick\": ")
	f.close()
	var l := svc.load_game()
	check(bool(l["ok"]), "recupero dal backup")
	eq(l["source"], "backup", "fonte backup")
	eq(l["message"], "save.recovered_backup", "messaggio leggibile")
	var strings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/locale/it.json"))
	check(strings.has("save.recovered_backup"), "chiave localizzata presente")
	near(float(l["state"]["balance"]), first_balance, "stato del backup", 0.0001)


func test_both_corrupt_not_destroyed() -> void:
	_clean()
	var svc := SaveService.new(DIR)
	for p in [svc.path_main(), svc.path_backup()]:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string("garbage")
		f.close()
	var l := svc.load_game()
	eq(l["error"], "corrupt", "entrambi corrotti")
	check(FileAccess.file_exists(svc.path_main()) and FileAccess.file_exists(svc.path_backup()), "originali non distrutti")


func test_future_version_not_overwritten() -> void:
	_clean()
	var svc := SaveService.new(DIR)
	var st := GameState.create_new(content).to_dict()
	st["schema_version"] = GameState.SCHEMA_VERSION + 1
	var f := FileAccess.open(svc.path_main(), FileAccess.WRITE)
	var text := JSON.stringify({"schema_version": GameState.SCHEMA_VERSION + 1, "state": st})
	f.store_string(text)
	f.close()
	var l := svc.load_game()
	eq(l["error"], "future", "versione futura rilevata")
	var r := svc.save(GameState.create_new(content), 5)
	eq(r["error"], "future", "salvataggio rifiutato")
	eq(FileAccess.get_file_as_string(svc.path_main()), text, "file futuro intatto")


func test_tripped_state_survives_restart() -> void:
	_clean()
	var sim := new_sim()
	ok(sim, {"type": "power", "host": "h1", "on": true})
	ok(sim, {"type": "sign", "offer": "radio", "host": "h1"})
	steps(sim, 90)
	ok(sim, {"type": "buy", "item": "tower_used"})
	sim.execute({"type": "power", "host": "h2", "on": true, "force": true})
	var svc := SaveService.new(DIR)
	svc.save(sim.state, 3)
	var s2 := GameState.new()
	s2.apply_dict(svc.load_game()["state"])
	var sim2 := Simulation.new(content, s2)
	eq(sim2.state.tripped, true, "blackout conservato")
	ok(sim2, {"type": "restore_safe"})
	eq(sim2.state.hosts.size(), 2, "nessun acquisto duplicato")
	near(sim2.compute()["watts"], 200.0, "configurazione sicura")
