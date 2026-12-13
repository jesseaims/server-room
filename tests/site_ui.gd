extends "res://tests/board_ui.gd"
## Trasloco, posizionamento nella stanza, macchine, zone e rack con clic del mouse veri.


func run(tree: SceneTree, game: Node) -> void:
	_tree = tree
	_game = game
	_hud = game.get("hud")
	var content: Content = game.get("content")
	var t: GDScript = load("res://tests/test_sites.gd")
	for win: Vector2i in [Vector2i(1440, 900), Vector2i(1024, 600)]:
		tree.root.size = win
		await _frames(4)
		# Trasloco: si può rinunciare senza effetti, poi si conferma.
		var sim := _begin(t.won(content, 480.0))
		_hud.call("open_panel", "shop")
		await _frames(4)
		await _click(_button("site.plan"))
		await _frames(4)
		_check((_hud.get("critical") as Control).visible, "conferma del trasloco")
		await _click(_button("move.stay", "critical"))
		await _frames(4)
		_check(not (_hud.get("critical") as Control).visible and sim.state.site == "camera" and sim.state.balance == 480.0, "restare non cambia nulla")
		await _click(_button("site.plan"))
		await _frames(4)
		_hud.call("escape")
		await _frames(4)
		_check(not (_hud.get("critical") as Control).visible and sim.state.site == "camera", "Esc annulla il trasloco")
		await _click(_button("site.plan"))
		await _frames(4)
		await _click(_text_button("critical", Loc_t("move.go", {"p": "450 cr"})))
		await _frames(6)
		_check(sim.state.site == "garage", "trasferiti in garage")

		# Ventola: dagli acquisti al posto scelto nella stanza.
		sim = _begin(t.garage(content, 3000.0))
		_game.call("set_build_mode", true, "fan")
		await _frames(6)
		await _click(_button("place.confirm_best"))
		await _frames(6)
		_check(sim.state.cooling.size() == 1, "ventola installata")
		_check(str(_hud.get("panel_kind")) == "zone", "si apre la zona (%s)" % _hud.get("panel_kind"))
		_hud.call("close_panel")
		_game.call("set_build_mode", true, "tower_used")
		await _frames(30)
		var n := sim.state.hosts.size()
		var spots: Array = _game.get("build_spots")
		var pick := _visible_spot(spots.size())
		_check(pick >= 0, "un posto visibile da cliccare")
		if pick >= 0:
			await _click_room("slot%s" % (str(pick) if pick > 0 else ""))
			await _frames(6)
			_check(sim.state.hosts.size() == n + 1, "tower comprato cliccando il posto")
			_check(int(sim.state.hosts.back()["slot"]) == int(spots[pick]["cell"]), "nel posto scelto")
			_check(str(_hud.get("panel_kind")) == "host", "si apre la sua scheda")

		# Componenti, vendita, manutenzione e svuotamento.
		var hid := str(sim.state.hosts.back()["id"])
		_game.call("run", {"type": "power", "host": hid, "on": false})
		_hud.call("open_panel", "host", hid)
		await _frames(4)
		await _click(_text_button("panel", Loc_t("parts.buy", {"i": Loc_t("item.ram.name"), "p": "90 cr"})))
		await _frames(4)
		_check(int(sim.state.host(hid)["ram_up"]) == 1, "RAM montata")
		await _click(_button("host.relocate"))
		await _frames(4)
		_check(str(_hud.get("panel_kind")) == "place", "si sceglie un altro posto")
		var old := int(sim.state.host(hid)["slot"])
		await _click(_button("place.move_here"))
		await _frames(4)
		_check(int(sim.state.host(hid)["slot"]) != old, "la macchina ha cambiato posto")
		n = sim.state.hosts.size()
		await _click(_text_button("panel", Loc_t("host.sell", {"p": "126 cr"})))
		await _frames(4)
		_check(sim.state.hosts.size() == n - 1 and str(_hud.get("panel_kind")) == "devices", "macchina venduta")
		t.add_contract(sim, "forum", "h1", t.sla())
		sim.state.hosts[0]["wear"] = 80.0
		_game.set("metrics", sim.compute())
		_hud.call("open_panel", "host", "h1")
		await _frames(4)
		await _click(_button("host.evacuate"))
		await _frames(4)
		_check(sim.state.contracts.any(func(c: Dictionary) -> bool: return c.has("mig")), "clienti in spostamento")
		sim.state.hosts[0]["broken"] = true
		_hud.call("refresh_panel", true)
		await _frames(4)
		var fix := _all(_hud.get("panel"), func(b: Node) -> bool: return b is Button and (b as Button).text.begins_with("Ripara"))
		_check(fix.size() == 1, "pulsante di riparazione")
		if fix.size() == 1:
			await _click(fix[0])
			await _frames(3)
			_check(not (sim.state.host("h1")["work"] as Dictionary).is_empty(), "riparazione iniziata")

		# Annuncio dalla bacheca.
		_hud.call("show_clients", "board")
		await _frames(4)
		var ids: Array = sim.state.board.map(func(o: Dictionary) -> String: return str(o["id"]))
		await _click(_text_button("panel", Loc_t("board.ad", {"p": "90 cr"})))
		await _frames(4)
		_check(not sim.state.board.any(func(o: Dictionary) -> bool: return ids.has(str(o["id"]))), "annuncio: offerte nuove")

		# Sala: rack, nodo, scheda del rack e pacchetto.
		sim = _begin(t.hall(content, 60000.0))
		_game.call("set_build_mode", true, "rack")
		await _frames(4)
		await _click(_button("place.confirm_best"))
		await _frames(4)
		_check(sim.state.racks.size() == 1 and str(_hud.get("panel_kind")) == "rack", "rack installato e aperto")
		_game.call("set_build_mode", true, "node_standard")
		await _frames(4)
		await _click(_button("place.confirm_best"))
		await _frames(4)
		_check(sim.state.hosts.any(func(h: Dictionary) -> bool: return str(h["rack"]) == "r1"), "nodo nel rack")
		sim.state.board = [{"id": "pack_2#71", "service": "forum", "tier": "standard", "count": 3, "pay": 32.0, "days": 1, "required": 0.9, "expires": 99999, "pinned": false}]
		_hud.call("show_clients", "board")
		await _frames(4)
		var had := sim.clients().size()
		var lines := _all(_hud.get("panel"), func(x: Node) -> bool: return x is SignLine)
		await _click(lines[0])
		await _tree.create_timer(1.0).timeout
		await _frames(4)
		_check(sim.clients().size() == had + 1 and sim.state.contracts.size() >= 3, "pacchetto firmato come un cliente solo")

		sim = _begin(t.datacenter(content))
		_hud.call("open_panel","devices")
		await _frames(5)
		await _click(_button("ops.title"))
		await _frames(4)
		_check(_hud.get("panel_kind") == "operations","gestione avanzata")
		await _click(_button("ops.hire"))
		await _frames(4)
		_check(sim.state.ops.tech,"assunzione tecnico")
		await _click(_button("auto.save"))
		await _frames(4)
		_check(sim.state.ops.rules.has("eco"),"regola Eco")
		sim = _begin(t.challenge(content))
		_hud.call("open_panel","operations")
		await _frames(5)
		await _click(_button("final.start"))
		await _frames(4)
		_check(not sim.state.ops.finale.is_empty(),"avvio prova")
		# Nessun riquadro esce dallo schermo.
		var screen := tree.root.get_visible_rect().grow(1.0)
		for k: Array in [["zone", "0"], ["rack", "r1"], ["shop", ""], ["outlet", ""], ["host", "h1"], ["devices", ""], ["balance", ""]]:
			_hud.call("open_panel", k[0], k[1])
			await _frames(4)
			for part: String in ["statement", "clock_card", "obj_card", "panel", "nav"]:
				_check(screen.encloses((_hud.get(part) as Control).get_global_rect()), "%s: %s dentro lo schermo" % [k[0], part])
		_hud.call("close_panel")

	# Cento clienti: il foglio si ricostruisce senza bloccare il gioco.
	var big := _begin(t.hall(content, 900000.0))
	for i in 4:
		big.execute({"type": "buy", "item": "power_level"})
		big.execute({"type": "buy", "item": "net_level"})
		big.execute({"type": "buy", "item": "rack"})
		for k in 5:
			big.execute({"type": "buy", "item": "node_standard"})
	for h in big.state.hosts.duplicate():
		if str(h["model"]) == "node_standard":
			for k in 5:
				t.add_contract(big, "archive", str(h["id"]), t.sla())
	_game.set("metrics", big.compute())
	var t0 := Time.get_ticks_usec()
	_hud.call("show_clients", "active")
	await _frames(1)
	var open_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	for i in 10:
		big.step()
		_game.set("metrics", big.compute())
		_hud.call("refresh_panel", false)
	var live_ms := float(Time.get_ticks_usec() - t0) / 10000.0
	print("  [interfaccia] %d clienti: apertura %.0f ms, aggiornamento %.1f ms" % [big.clients().size(), open_ms, live_ms])
	var cards := _all(_hud.get("panel"), func(n: Node) -> bool: return n is Button and _says(n, Loc_t("client.close"))).size()
	_check(cards == 12, "dodici schede per volta (%d)" % cards)
	await _frames(4)
	await _click(_text_button("panel", Loc_t("clients.more", {"n": big.clients().size() - 12})))
	await _frames(4)
	cards = _all(_hud.get("panel"), func(n: Node) -> bool: return n is Button and _says(n, Loc_t("client.close"))).size()
	_check(cards == 24, "il pulsante ne aggiunge altre (%d)" % cards)
	_check(open_ms < 300.0, "apertura con molti clienti (%.0f ms)" % open_ms)
	_check(live_ms < 40.0, "aggiornamento con molti clienti (%.1f ms)" % live_ms)
	_hud.call("close_panel")
	game.set("playing", false)
	completed = true


func _begin(source: Simulation) -> Simulation:
	_game.call("_start_with_state", source.state, false)
	var sim: Simulation = _game.get("sim")
	sim.execute({"type": "speed", "value": 0})
	return sim


func Loc_t(key: String, args: Dictionary = {}) -> String:
	return _tree.root.get_node("Loc").call("t", key, args)


func _text_button(part: String, text: String) -> Control:
	var found := _all(_hud.get(part), func(n: Node) -> bool: return n is Button and _says(n, text))
	_check(not found.is_empty(), "pulsante «%s»" % text)
	return found[0] if not found.is_empty() else null


func _spot_point(id: String) -> Vector2:
	var room: Node = _game.get("room")
	return (room.get("rig").camera as Camera3D).unproject_position((room.call("world_pos_of", id) as Vector3) + Vector3(0, 0.1, 0))


## Il primo posto evidenziato che non è coperto dai fogli.
func _visible_spot(n: int) -> int:
	for i in n:
		var id := "slot%s" % (str(i) if i > 0 else "")
		var at := _spot_point(id)
		var free := str(_game.get("room").call("pick", at)) == id
		for part: String in ["statement", "clock_card", "obj_card", "panel", "nav"]:
			free = free and not (_hud.get(part) as Control).get_global_rect().has_point(at)
		if free:
			return i
	return -1


func _click_room(id: String) -> void:
	var at := _spot_point(id)
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		_tree.root.push_input(ev, true)
		await _tree.process_frame


## I pulsanti con icona tengono il testo in un'etichetta interna.
func _says(n: Node, text: String) -> bool:
	return (n as Button).text == text or not _all(n, func(l: Node) -> bool: return l is Label and (l as Label).text == text).is_empty()


func _button(key: String, part: String = "panel") -> Control:
	return _text_button(part, Loc_t(key))
