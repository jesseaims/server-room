extends TestCase
## Ritmo dopo la camera: le sedi arrivano in tempo e c'è sempre un acquisto utile a pochi minuti.
## Il giocatore automatico parte dai valori di fine camera e gioca 80 minuti senza accelerare.

const SECONDS := 4800


func test_always_something_to_buy() -> void:
	var sim := CampaignSim.start(content, 3)
	var r := CampaignSim.new(content).run(sim, SECONDS)
	print("  [ritmo] garage %d s, premium %d s, sala %d s, primo nodo %d s, acquisti %d, pausa più lunga %d s, soldi fermi %d s, margine %.0f" % [
		r["garage"], r["premium"], r["hall"], r["rack"], r["buys"], r["gap"], r["idle"], r["margin"]])
	check(int(r["garage"]) > 0 and int(r["garage"]) <= 900, "garage entro un quarto d'ora")
	check(int(r["premium"]) > 0 and int(r["premium"]) <= 1500, "contratti premium entro metà del terzo giorno")
	check(int(r["hall"]) > 0 and int(r["hall"]) <= 2400, "sala server entro 40 minuti")
	check(int(r["rack"]) > 0 and int(r["rack"]) <= 3000, "primo nodo entro 50 minuti")
	check(int(r["gap"]) <= 600, "mai più di 10 minuti fra un acquisto e l'altro")
	check(int(r["idle"]) <= 420, "mai più di 7 minuti con soldi e niente da comprare")
	check(not bool(r["insolvent"]), "nessuna insolvenza")
	eq(int(r["trips"]), 0, "nessuno scatto")


func test_complete() -> void:
	var sim := CampaignSim.start(content,3)
	var r := CampaignSim.new(content).run(sim,14400)
	print("  [campagna] datacenter %d, regionale %d, vittoria %d, soldi fermi %d" % [r.dc,r.regional,r.won,r.idle])
	check(r.dc > r.hall and r.dc < 5400,"datacenter raggiunto")
	check(r.regional > r.dc and r.critical > r.dc,"rete dopo i critici")
	check(r.won >= r.regional + 600,"giornata completa")
	check(not r.insolvent,"saldo sostenibile")
