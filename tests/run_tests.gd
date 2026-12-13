extends SceneTree
## Runner dei test headless. Uso:
##   Godot_console.exe --headless --path . -s res://tests/run_tests.gd
## Esce con codice 1 se un test fallisce.

const SUITES := [
	"res://tests/test_simulation.gd",
	"res://tests/test_economy.gd",
	"res://tests/test_sites.gd",
	"res://tests/test_save.gd",
	"res://tests/test_balance.gd",
	"res://tests/test_pace.gd",
	"res://tests/test_loc.gd",
]

var _smoke_frames := 0
var _smoke: Node = null
var _failures: PackedStringArray = PackedStringArray()
var _checks := 0


func _initialize() -> void:
	print("Server Room — test headless")
	var quick := OS.get_cmdline_user_args().has("--sites")
	for path in SUITES:
		if quick and not path.ends_with("test_save.gd") and not path.ends_with("test_sites.gd") and not path.ends_with("test_loc.gd"):
			continue
		var script: GDScript = load(path)
		if script == null:
			_failures.append("impossibile caricare %s" % path)
			continue
		var t: TestCase = script.new()
		t.run_all()
		if t.checks == 0:
			_failures.append("Nessuna verifica eseguita in %s" % path)
		_checks += t.checks
		print("  %s: %d verifiche, %d fallite" % [path.get_file(), t.checks, t.failures.size()])
		for f in t.failures:
			print("    FALLITO %s" % f)
		_failures.append_array(t.failures)
	if quick:
		_finish()
		return
	# Prova di avvio: istanzia la scena principale e lascia girare alcuni frame.
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		_failures.append("main.tscn non caricabile")
		_finish()
		return
	_smoke = packed.instantiate()
	_smoke.set_meta("smoke_test", true)
	root.add_child(_smoke)


func _process(_delta: float) -> bool:
	if _smoke == null:
		return false
	_smoke_frames += 1
	if _smoke_frames == 5 and _smoke.has_method("smoke_test"):
		var errs: PackedStringArray = _smoke.smoke_test()
		_checks += 1
		for e in errs:
			_failures.append("avvio: %s" % e)
		print("  avvio scena principale: %d problemi" % errs.size())
	if _smoke_frames == 8:
		_run_ui_tests()
	return false


func _run_ui_tests() -> void:
	for path: String in ["res://tests/menu_flow.gd", "res://tests/panel_input.gd", "res://tests/contract_ui.gd", "res://tests/board_ui.gd", "res://tests/site_ui.gd"]:
		var t: RefCounted = (load(path) as GDScript).new()
		await t.call("run", self, _smoke)
		var f: PackedStringArray = t.get("failures")
		if not bool(t.get("completed")):
			f.append("%s: percorso interrotto da un errore di script" % path.get_file())
		_checks += int(t.get("checks"))
		print("  %s (input simulato): %d verifiche, %d fallite" % [path.get_file(), int(t.get("checks")), f.size()])
		for e in f:
			print("    FALLITO %s" % e)
		_failures.append_array(f)
	_finish()


func _finish() -> void:
	if _smoke != null:
		_smoke.queue_free()
		_smoke = null
	print("Totale: %d verifiche, %d fallite" % [_checks, _failures.size()])
	quit(1 if _failures.size() > 0 else 0)
