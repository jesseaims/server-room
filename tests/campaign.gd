extends SceneTree
## Misura il ritmo dopo la camera: --headless --path . -s res://tests/campaign.gd
func _init() -> void:
	var c := Content.load_default()
	# Prove di prezzo senza toccare i dati: -- node_compute=7500 rack=600
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			if c.machines.has(kv[0]):
				c.machines[kv[0]]["price"] = float(kv[1])
			elif kv[0] == "rack":
				c.rack["price"] = float(kv[1])
	for seed_v in ([3] if OS.get_cmdline_user_args().has("--log") or OS.get_cmdline_user_args().has("singola") else [3, 11, 29, 47]):
		var sim := CampaignSim.start(c, seed_v)
		var t0 := Time.get_ticks_msec()
		var player := CampaignSim.new(c)
		for mode in ["prudente","espansiva","playtest"]:
			if OS.get_cmdline_user_args().has(mode):
				player.strategy = mode
		var r := player.run(sim, 14400)
		var log: Array = r["log"]
		r.erase("log")
		print("seme ",seed_v," ",r, "  ", Time.get_ticks_msec() - t0, " ms")
		if OS.get_cmdline_user_args().has("--log"):
			print("\n".join(log))
			_explain(c, sim)
	quit()


## Fotografia finale: cosa blocca gli acquisti.
func _explain(c: Content, sim: Simulation) -> void:
	var m := sim.compute()
	print("corrente %s/%s picco %s, rete %s/%s, livelli %s" % [m["watts"], sim.state.power_limit_w, m["peak_watts"], m["net_used"], m["net_cap"], sim.state.levels])
	for z in m["zones"]:
		print("zona ", z)
	for h in sim.state.hosts:
		var x: Dictionary = m["hosts"][h["id"]]
		print("%s %s %s cpu %s/%s clienti %d" % [h["id"], h["model"], h["rack"], x["cpu_req"], x["cpu_cap"], sim.state.contracts.filter(func(k: Dictionary) -> bool: return k["host"] == h["id"]).size()])
	for item: String in sim.shop_items():
		print(item, " ", sim.price_of(item), " ", sim.buy_block(item))
	for o in sim.state.board + sim.visible_offers():
		print(o["id"], " ", o.get("count", 1), " ", o["tier"], " ", CampaignSim.new(c)._sign(sim, str(o["id"])))
