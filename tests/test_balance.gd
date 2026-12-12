extends TestCase
## Entrambe le strade della demo sono completabili, senza blackout e senza upgrade obbligatori.


func test_strategies_complete() -> void:
	var bs := BalanceSim.new(content)
	for strat in ["forum_eco", "radio_swap", "radio_upgrades"]:
		var r := bs.run(strat)
		print("  [bilanciamento] %s: 120 cr a %d s, tower a %d s, vittoria a %d s, scatti %d, upgrade %s, saldo %.2f" % [
			strat, r["goal_tick"], r["tower_tick"], r["victory_tick"], r["trips"], str(r["upgrades"]), r["balance"]])
		check(int(r["victory_tick"]) > 0, "%s completabile" % strat)
		eq(int(r["trips"]), 0, "%s senza blackout" % strat)
		eq(int(r["rejected"]), 0, "%s nessun comando rifiutato" % strat)
	var safe := bs.run("forum_eco")
	check((safe["upgrades"] as Array).is_empty(), "strada prudente senza upgrade")
	eq(int(safe["goal_tick"]), 135, "forum: 120 cr a 135 s")
	var radio := bs.run("radio_swap")
	eq(int(radio["goal_tick"]), 90, "radio: 120 cr a 90 s")


func test_content_valid() -> void:
	check(content.is_valid(), "contenuti validi: %s" % ", ".join(content.errors))
	var bad := Content.new()
	bad.setup({"content_version": 1, "economy": {}, "room": {}, "machines": {}, "profiles": {}, "services": {}, "offers": [{"id": "x", "service": "nope"}], "upgrades": {}, "shop": ["gold"]})
	check(not bad.is_valid(), "contenuti non validi rifiutati")
