extends SceneTree
## Tempi della simulazione con una sala piena: --headless --path . -s res://tests/perf.gd
func _init() -> void:
	var c := Content.load_default()
	var t: GDScript = load("res://tests/test_sites.gd")
	var sim: Simulation = t.hall(c, 900000.0)
	for i in 4:
		sim.execute({"type": "buy", "item": "power_level"})
		sim.execute({"type": "buy", "item": "net_level"})
	for i in 4:
		sim.execute({"type": "buy", "item": "rack"})
		for k in 5:
			sim.execute({"type": "buy", "item": "node_standard"})
	for h in sim.state.hosts.duplicate():
		if str(h["model"]) == "node_standard":
			for k in 6:
				t.add_contract(sim, "archive", str(h["id"]), t.sla())
	print("macchine ", sim.state.hosts.size(), " contratti ", sim.state.contracts.size())
	_time("compute", 100, func() -> void: sim.compute())
	_time("step", 100, func() -> void: sim.step())
	_time("copia", 50, func() -> void: sim.state.duplicate_state())
	var offer := str(sim.state.board[0]["id"])
	_time("anteprima", 20, func() -> void: sim.preview({"type": "sign", "offer": offer, "host": "h3"}))
	_time("previsione 60 s", 5, func() -> void: sim.forecast({"type": "sign", "offer": offer, "host": "h3"}))
	quit()

func _time(name: String, n: int, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	for i in n:
		f.call()
	print("%s: %.2f ms" % [name, float(Time.get_ticks_usec() - t0) / 1000.0 / n])
