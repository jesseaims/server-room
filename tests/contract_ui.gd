extends RefCounted
## Firma, rimedi dell'avviso e chiusura dei fogli, con clic del mouse veri.

var failures: PackedStringArray = PackedStringArray()
var checks: int = 0
var completed := false
var _tree: SceneTree
var _game: Node
var _hud: Node


func run(tree: SceneTree, game: Node) -> void:
	_tree = tree
	_game = game
	_hud = game.get("hud")
	var content: Content = game.get("content")
	for win: Vector2i in [Vector2i(1440, 900), Vector2i(1024, 600)]:
		tree.root.size = win
		await _frames(4)
		# Firma: un clic sulla riga scrive la firma e avvia il contratto, una volta sola.
		await _start(content)
		game.call("run", {"type": "power", "host": "h1", "on": true})
		_hud.call("open_panel", "clients")
		await _frames(4)
		var lines := _all(_hud.get("panel"), func(n: Node) -> bool: return n is SignLine)
		_check(lines.size() == 2, "due contratti da firmare (%d)" % lines.size())
		await _click(lines[1])
		await _click(lines[0])
		await _wait(1.0)
		var sim: Simulation = game.get("sim")
		_check(sim.state.contracts.size() == 1, "una sola firma (%d)" % sim.state.contracts.size())
		_check(not sim.state.contract_for_offer("radio").is_empty(), "firmata la radio")

		# Ogni rimedio proposto deve accendere PC 2 senza far scattare il contatore.
		for i in 3:
			await _overload(content, 200.0)
			var ticks := _all(_hud.get("critical"), func(n: Node) -> bool: return n is Button and (n as Button).theme_type_variation == "TickButton")
			_check(ticks.size() == 3, "tre rimedi (%d)" % ticks.size())
			_check(not (_hud.get("panel") as Control).visible, "il foglio lascia posto all'avviso")
			await _click(ticks[i])
			await _frames(4)
			sim = game.get("sim")
			_check(bool(sim.state.host("h2")["on"]), "rimedio %d: PC 2 acceso" % i)
			_check(not sim.state.tripped, "rimedio %d: contatore integro" % i)
			_check(float(sim.compute()["watts"]) <= sim.state.power_limit_w, "rimedio %d: entro il limite" % i)
			_check(sim.state.speed > 0, "rimedio %d: il tempo riparte" % i)
			_check(not (_hud.get("critical") as Control).visible, "rimedio %d: avviso chiuso" % i)

		# Senza soldi la linea da 450 W resta visibile ma non si può scegliere.
		await _overload(content, 120.0)
		var poor := _all(_hud.get("critical"), func(n: Node) -> bool: return n is Button and (n as Button).theme_type_variation == "TickButton")
		_check(poor.size() == 3 and (poor[2] as Button).disabled, "linea elettrica disabilitata senza saldo")

		# Contatore scattato: l'avviso è in primo piano e il foglio precedente non riappare.
		game.call("confirm_overload")
		await _frames(4)
		_check((_hud.get("critical") as Control).visible, "avviso del blackout visibile")
		_check(not (_hud.get("panel") as Control).visible, "nessun foglio dopo il blackout")
		game.call("select", "outlet")
		await _frames(4)
		_check((_hud.get("panel") as Control).visible and (_hud.get("critical") as Control).visible, "presa e avviso ridotto insieme")
		_check(not (_hud.get("panel") as Control).get_global_rect().intersects((_hud.get("critical") as Control).get_global_rect()), "presa e avviso non si coprono")
		game.call("run", {"type": "restore_safe"})

		# Esc chiude la disdetta senza chiudere il contratto.
		_hud.call("open_panel", "clients")
		sim = game.get("sim")
		_hud.call("show_close_confirm", str(sim.state.contracts[0]["id"]))
		await _frames(3)
		_check((_hud.get("critical") as Control).visible, "conferma di disdetta visibile")
		_hud.call("escape")
		await _frames(3)
		_check(not (_hud.get("critical") as Control).visible and (_hud.get("panel") as Control).visible, "Esc torna ai contratti")
		_check(sim.state.contracts.size() == 1, "il contratto resta")

		# Nessun riquadro esce dallo schermo.
		var screen := tree.root.get_visible_rect().grow(1.0)
		for k: String in ["clients", "shop", "devices", "balance", "events", "modem", "outlet"]:
			_hud.call("open_panel", k)
			await _frames(3)
			for part: String in ["statement", "clock_card", "obj_card", "panel", "nav"]:
				var r := (_hud.get(part) as Control).get_global_rect()
				_check(screen.encloses(r), "%s: %s dentro lo schermo %s" % [k, part, r])
			_check(not (_hud.get("panel") as Control).get_global_rect().intersects((_hud.get("obj_card") as Control).get_global_rect()), "%s: il promemoria non copre il foglio" % k)
		_hud.call("close_panel")
	game.set("playing", false)
	completed = true


func _start(content: Content) -> void:
	_hud.call("hide_menu")
	_game.call("_start_with_state", GameState.create_new(content), false)
	await _frames(3)


func _overload(content: Content, balance: float) -> void:
	await _start(content)
	_game.call("run", {"type": "power", "host": "h1", "on": true})
	_game.call("run", {"type": "sign", "offer": "radio", "host": "h1"})
	(_game.get("sim") as Simulation).state.balance = balance
	_game.call("run", {"type": "buy", "item": "tower_used"})
	_game.call("select", "h2")
	_game.call("run", {"type": "power", "host": "h2", "on": true})
	await _frames(5)


func _all(n: Node, test: Callable) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if test.call(c):
			out.append(c)
		out.append_array(_all(c, test))
	return out


func _frames(n: int) -> void:
	for i in n:
		await _tree.process_frame


func _wait(sec: float) -> void:
	await _tree.create_timer(sec).timeout


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("contratti: %s %s" % [_tree.root.size, msg])


func _click(b: Control) -> void:
	var n: Node = b.get_parent()
	while n != null:
		if n is ScrollContainer:
			(n as ScrollContainer).ensure_control_visible(b)
			await _frames(2)
		n = n.get_parent()
	var at := b.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		_tree.root.push_input(ev, true)
		await _tree.process_frame
