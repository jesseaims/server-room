class_name BalanceSim
extends RefCounted
## Simulatore di bilanciamento headless con strategie riproducibili.
## Ogni strategia è una funzione che riceve la simulazione e decide i comandi del tick.

var content: Content


func _init(c: Content) -> void:
	content = c


## Esegue una strategia fino alla vittoria o al limite di tick. Restituisce un rapporto.
func run(strategy: String, max_ticks: int = 3000) -> Dictionary:
	var sim := Simulation.new(content, GameState.create_new(content, 1))
	var report := {"strategy": strategy, "goal_tick": -1, "tower_tick": -1, "victory_tick": -1, "trips": 0, "commands": 0, "rejected": 0}
	sim.execute({"type": "power", "host": "h1", "on": true})
	for t in max_ticks:
		var cmds := _decide(strategy, sim)
		for c in cmds:
			var r := sim.execute(c)
			report["commands"] = int(report["commands"]) + 1
			if not bool(r.get("ok", false)):
				report["rejected"] = int(report["rejected"]) + 1
		sim.step()
		if int(report["goal_tick"]) < 0 and sim.state.objective_stage >= Simulation.STAGE_BUY_TOWER:
			report["goal_tick"] = sim.state.tick
		if int(report["tower_tick"]) < 0 and sim.state.hosts.size() >= 2:
			report["tower_tick"] = sim.state.tick
		if sim.state.victory:
			report["victory_tick"] = sim.state.tick
			break
	report["trips"] = int(sim.state.stats["trips"])
	report["balance"] = sim.state.balance
	report["upgrades"] = sim.state.upgrades.duplicate()
	return report


func _decide(strategy: String, sim: Simulation) -> Array:
	var s := sim.state
	var out: Array = []
	match strategy:
		"forum_eco":
			# Strada prudente: forum, secondo tower, entrambi in Eco, secondo forum. Nessun upgrade.
			if s.contracts.is_empty():
				out.append({"type": "sign", "offer": "forum_a", "host": "h1"})
			elif s.hosts.size() < 2 and s.balance >= 120.0:
				out.append({"type": "buy", "item": "tower_used"})
			elif s.hosts.size() >= 2 and not bool(s.host("h2")["on"]):
				out.append({"type": "profile", "host": "h1", "profile": "eco"})
				out.append({"type": "profile", "host": "h2", "profile": "eco"})
				out.append({"type": "power", "host": "h2", "on": true})
				out.append({"type": "sign", "offer": "forum_b", "host": "h2"})
		"radio_swap":
			# Radio, poi sostituzione gratuita con il forum e due forum in Eco.
			if s.contracts.is_empty():
				out.append({"type": "sign", "offer": "radio", "host": "h1"})
			elif s.hosts.size() < 2 and s.balance >= 120.0:
				out.append({"type": "buy", "item": "tower_used"})
			elif s.hosts.size() >= 2 and not bool(s.host("h2")["on"]):
				var radio := s.contract_for_offer("radio")
				if not radio.is_empty():
					out.append({"type": "replace", "contract": radio["id"], "offer": "forum_a"})
				out.append({"type": "profile", "host": "h2", "profile": "eco"})
				out.append({"type": "power", "host": "h2", "on": true})
				out.append({"type": "sign", "offer": "forum_b", "host": "h2"})
		"radio_upgrades":
			# Radio, linea da 450 W e rete da 25 Mbps per ospitare radio e forum insieme.
			if s.contracts.is_empty():
				out.append({"type": "sign", "offer": "radio", "host": "h1"})
			elif s.hosts.size() < 2:
				if s.balance >= 120.0:
					out.append({"type": "buy", "item": "tower_used"})
			elif not s.upgrades.has("power_line"):
				if s.balance >= 75.0:
					out.append({"type": "buy", "item": "power_line"})
			elif not bool(s.host("h2")["on"]):
				out.append({"type": "power", "host": "h2", "on": true})
				out.append({"type": "sign", "offer": "forum_a", "host": "h2"})
			elif not s.upgrades.has("network_25") and s.balance >= 60.0:
				out.append({"type": "buy", "item": "network_25"})
	return out
