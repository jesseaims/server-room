extends RefCounted
## Bacheca, scadenze, rinnovo, recesso e avviso dei picchi, con clic del mouse veri.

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
		_game.call("_start_with_state", open_state(content), false)
		var sim: Simulation = _game.get("sim")
		sim.execute({"type": "speed", "value": 0})
		_hud.call("open_panel", "clients")
		await _frames(4)
		_check(_find("view", "active") != null, "viste presenti")
		await _click(_find("view", "board"))
		await _frames(4)
		_check(str(_hud.get("_clients_tab")) == "board", "la bacheca si apre")
		# Le quattro offerte visibili: tre della bacheca più la radio iniziale e i forum liberi.
		var want := sim.state.board.size() + sim.visible_offers().size()
		var tabs := _all(_hud.get("panel"), func(n: Node) -> bool: return n.has_meta("offer_id"))
		_check(tabs.size() == want, "una scheda per offerta (%d)" % want)
		_check(_all(_hud.get("panel"), func(n: Node) -> bool: return n is SignLine).size() == 1, "una sola firma visibile")
		var second: String = tabs[1].get_meta("offer_id")
		await _click(tabs[1])
		await _frames(4)
		_check(_hud.get("_board_pick") == second, "cambio offerta")
		await _click(_all(_hud.get("panel"), func(n: Node) -> bool: return n.has_meta("offer_id"))[0])
		await _frames(4)

		var card := _find("host_id", "h2")
		_check(card != null, "PC 2 tra le destinazioni")
		await _click(card)
		await _frames(4)
		_check(_hud.get("_offer_host").get(_hud.get("_board_pick")) == "h2", "selezione diretta di PC 2")

		# Tieni da parte.
		var pin := _button("board.pin")
		await _click(pin)
		await _frames(4)
		_check(sim.state.board.filter(func(o: Dictionary) -> bool: return bool(o["pinned"])).size() == 1, "offerta tenuta da parte")

		# Firma del primo contratto della bacheca.
		var lines := _all(_hud.get("panel"), func(n: Node) -> bool: return n is SignLine)
		await _click(lines[0])
		await _tree.create_timer(1.0).timeout
		await _frames(3)
		_check(sim.state.contracts.any(func(c: Dictionary) -> bool: return c.has("tier")), "contratto firmato dalla bacheca")
		_check(sim.state.contracts.any(func(c: Dictionary) -> bool: return c.host == "h2"), "firma sul PC scelto")

		# Schede e linea temporale con i tre tipi di cliente.
		_game.call("_start_with_state", signed_state(content), false)
		sim = _game.get("sim")
		sim.execute({"type": "speed", "value": 0})
		_hud.call("show_clients", "active")
		await _frames(4)
		var boxes := _all(_hud.get("panel"), func(n: Node) -> bool: return n is CheckButton)
		_check(boxes.size() == 1, "un solo contratto rinnovabile (%d)" % boxes.size())
		await _click(boxes[0])
		_check(bool(sim.state.contract("c1")["renew"]), "rinnovo autorizzato")
		await _click(boxes[0])
		_check(not bool(sim.state.contract("c1")["renew"]), "rinnovo revocato")
		await _click(_find("view", "deadlines"))
		await _frames(4)
		var tl := _all(_hud.get("panel"), func(n: Node) -> bool: return n is ContractTimeline)
		_check(tl.size() == 1 and (tl[0] as ContractTimeline).rows.size() == 2, "due scadenze sulla linea")
		if tl.size() == 1:
			_check(not ((tl[0] as ContractTimeline).rows[0]["peaks"] as Array).is_empty(), "il picco è sulla linea")

		# Cambiando vista si riparte dall'alto.
		_hud.call("show_clients", "board")
		await _frames(4)
		var ps: ScrollContainer = _hud.get("panel_scroll")
		ps.scroll_vertical = 200
		await _frames(2)
		_check(ps.scroll_vertical > 0, "la bacheca scorre")
		_hud.call("show_clients", "active")
		await _frames(4)
		_check(ps.scroll_vertical == 0, "la nuova vista parte dall'alto (%d)" % ps.scroll_vertical)

		# Recesso: prima la conferma con il costo, poi l'addebito.
		_hud.call("show_clients", "active")
		await _frames(4)
		await _click(_button("client.close"))
		await _frames(4)
		_check((_hud.get("critical") as Control).visible, "conferma del recesso")
		_check(sim.state.contracts.size() == 2, "nessun recesso senza conferma")
		var before := sim.state.balance
		await _click(_button("close.confirm", "critical"))
		await _frames(3)
		_check(sim.state.contracts.size() == 1 and absf(before - sim.state.balance - 45.0) < 0.01, "recesso addebitato")

		# Il picco oltre il limite viene annunciato prima della firma.
		var st := open_state(content)
		st.power_limit_w = 245.0
		st.hosts[1]["profile"] = "eco"
		st.contracts = []
		st.board = [_offer(content, "shop")]
		_game.call("_start_with_state", st, false)
		sim = _game.get("sim")
		sim.execute({"type": "speed", "value": 0})
		_game.call("run", {"type": "sign", "offer": "shop_1#50", "host": "h1"})
		await _frames(4)
		_check((_hud.get("critical") as Control).visible and bool((_hud.get("pending_overload") as Dictionary).get("peak", false)), "avviso del picco")
		_check(not sim.state.tripped, "nessuno scatto")
		_hud.call("escape")

		# Dopo il primo giorno il bilancio ha due righe e nessun riquadro esce dallo schermo.
		_game.call("_start_with_state", signed_state(content), false)
		sim = _game.get("sim")
		for i in 650:
			sim.step()
		sim.execute({"type": "speed", "value": 0})
		var screen := tree.root.get_visible_rect().grow(1.0)
		for k: String in ["active", "board", "deadlines", "balance"]:
			if k == "balance":
				_hud.call("open_panel", k)
			else:
				_hud.call("show_clients", k)
			await _frames(4)
			for part: String in ["statement", "clock_card", "obj_card", "panel", "nav"]:
				_check(screen.encloses((_hud.get(part) as Control).get_global_rect()), "%s: %s dentro lo schermo" % [k, part])
			_check(not (_hud.get("statement") as Control).get_global_rect().intersects((_hud.get("obj_card") as Control).get_global_rect()), "%s: estratto conto e promemoria separati" % k)
		_hud.call("close_panel")
	game.set("playing", false)
	completed = true


static func open_state(content: Content) -> GameState:
	var s := GameState.create_new(content, 7)
	s.clock_started = true
	s.victory = true
	s.victory_ack = true
	s.objective_stage = Simulation.STAGE_DONE
	s.balance = 500.0
	s.hosts[0]["on"] = true
	s.hosts.append(GameState.new_host("h2", "tower_used", 1, 120.0))
	s.hosts[1]["on"] = true
	s.upgrades = ["power_line", "network_25"]
	s.power_limit_w = 450.0
	s.bandwidth_mbps = 25.0
	return s


static func _offer(content: Content, service: String) -> Dictionary:
	var o := {"id": service + "_1#50", "service": service, "expires": 9999, "pinned": false}
	var svc: Dictionary = content.services[service]
	if svc.has("job"):
		o.merge({"tier": "job", "pay": float(svc["pay"]) * 2.0})
	else:
		o.merge({"tier": "standard", "pay": float(svc["pay"]), "days": 1, "required": 0.9})
	return o


## Un negozio con i saldi sul PC 1 e un lavoro a consegna sul PC 2.
static func signed_state(content: Content) -> GameState:
	var sim := Simulation.new(content, open_state(content))
	for pair: Array in [["shop", "h1"], ["render", "h2"]]:
		sim.state.board.append(_offer(content, pair[0]))
		sim.execute({"type": "sign", "offer": str(pair[0]) + "_1#50", "host": pair[1]})
	for i in 30:
		sim.step()
	return sim.state


func _find(meta: String, value: String) -> Control:
	var found := _all(_hud.get("panel"), func(n: Node) -> bool: return n.has_meta(meta) and str(n.get_meta(meta)) == value)
	return found[0] if not found.is_empty() else null


func _button(key: String, part: String = "panel") -> Control:
	var text: String = _tree.root.get_node("Loc").call("t", key)
	var found := _all(_hud.get(part), func(n: Node) -> bool: return n is Button and (n as Button).text == text)
	_check(not found.is_empty(), "pulsante %s" % key)
	return found[0] if not found.is_empty() else null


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


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("bacheca: %s %s" % [_tree.root.size, msg])


func _click(b: Control) -> void:
	if b == null:
		return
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
