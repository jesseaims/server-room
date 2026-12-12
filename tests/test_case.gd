class_name TestCase
extends RefCounted
## Base minima per test headless.

var failures: PackedStringArray = PackedStringArray()
var checks: int = 0
var current: String = ""
var content: Content


func _init() -> void:
	content = Content.load_default()


func run_all() -> void:
	for m in get_method_list():
		var n: String = m["name"]
		if n.begins_with("test_"):
			current = n
			call(n)


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("%s: %s" % [current, msg])


func near(a: float, b: float, msg: String, eps: float = 0.005) -> void:
	check(absf(a - b) <= eps, "%s (atteso %s, ottenuto %s)" % [msg, str(b), str(a)])


func eq(a: Variant, b: Variant, msg: String) -> void:
	check(a == b, "%s (atteso %s, ottenuto %s)" % [msg, str(b), str(a)])


func new_sim() -> Simulation:
	return Simulation.new(content, GameState.create_new(content, 1))


func ok(sim: Simulation, cmd: Dictionary) -> Dictionary:
	var r := sim.execute(cmd)
	check(bool(r.get("ok", false)), "comando %s fallito: %s" % [str(cmd), str(r.get("error", ""))])
	return r


func steps(sim: Simulation, n: int) -> void:
	for i in n:
		sim.step()
