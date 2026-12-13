extends Node
## Controller di gioco: collega simulazione, diorama, HUD, salvataggi, input e audio.

const AUTOSAVE_S := 30.0
const HISTORY_LEN := 40

var content: Content
var sim: Simulation
var save_service: SaveService
var room: RoomView3D
var hud: Hud
var metrics: Dictionary = {}
var playing := false
var load_history: Array = []

var build_item := ""
var build_host := ""
var build_spots: Array = []

var _autosave_t := 0.0
var _zero_margin_t := 0.0
var _menu_speed := -1
var _dialog_speed := -1
var _press_pos := Vector2.ZERO
var _press_button := 0
var _press_hit := ""
var _dragging := false
var _drag_moved := false
var _ui_scale := 0.0
var _capture_dir := ""
var _capture_prefix := ""
var _last_tick := -1


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	content = Content.load_default()
	if not content.is_valid():
		push_error("Contenuti non validi: %s" % ", ".join(content.errors))
	save_service = SaveService.new()
	room = RoomView3D.new()
	add_child(room)
	room.reduced_motion = Settings.reduced_motion()
	room.rig.reduced_motion = Settings.reduced_motion()
	sim = Simulation.new(content, GameState.create_new(content))
	metrics = sim.compute()
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	_apply_window_settings()
	_update_ui_scale(true)
	get_viewport().size_changed.connect(func() -> void: _update_ui_scale(false))
	Settings.changed.connect(_on_setting_changed)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			_capture_dir = a.substr(10)
		if a.begins_with("--prefix="):
			_capture_prefix = a.substr(9)
	if has_meta("smoke_test"):
		return
	if not _capture_dir.is_empty():
		_run_capture.call_deferred()
		return
	hud.show_main_menu()


## Verifica di avvio usata dai test headless.
func smoke_test() -> PackedStringArray:
	var errs := PackedStringArray()
	if room == null or room.rig == null or room.rig.camera == null:
		errs.append("diorama non creato")
	if hud == null or hud.root == null:
		errs.append("HUD non creato")
	if not content.is_valid():
		errs.append("contenuti non validi")
	if room != null and not room.towers.has("h1"):
		errs.append("tower iniziale assente")
	# Percorso completo con interfaccia: nessun errore di script nei pannelli.
	_start_with_state(GameState.create_new(content), false)
	for kind in ["devices", "clients", "shop", "balance", "events"]:
		hud.open_panel(kind)
		hud.refresh(sim.compute())
	select("h1")
	run({"type": "power", "host": "h1", "on": true})
	run({"type": "sign", "offer": "radio", "host": "h1"})
	for i in 90:
		sim.step()
	hud.refresh(sim.compute())
	set_build_mode(true)
	confirm_placement()
	if sim.state.hosts.size() != 2:
		errs.append("acquisto del secondo tower dall'interfaccia non riuscito")
	select("h2")
	hud.refresh(sim.compute())
	run({"type": "power", "host": "h2", "on": true})
	hud.refresh(sim.compute())
	if hud.pending_overload.is_empty():
		errs.append("conferma di sovraccarico non mostrata")
	confirm_overload()
	hud.refresh(sim.compute())
	if not sim.state.tripped:
		errs.append("blackout non avvenuto dopo Prova comunque")
	run({"type": "restore_safe"})
	for kind in ["modem", "outlet", "clients", "shop", "balance"]:
		if kind in ["modem", "outlet"]:
			select(kind)
		else:
			hud.open_panel(kind)
		hud.refresh(sim.compute())
	playing = false
	return errs


# ================================================================ ciclo

func _process(delta: float) -> void:
	if playing and not hud.is_menu_open():
		var n := sim.advance(delta)
		if n > 0:
			var now := _screen_load()
			for i in n:
				load_history.append(now)
			while load_history.size() > HISTORY_LEN:
				load_history.pop_front()
	var events := sim.drain_events()
	if not events.is_empty():
		_on_events(events)
	metrics = sim.compute()
	room.apply_snapshot(sim.state, metrics, load_history)
	_update_audio()
	if playing:
		_update_hint(delta)
		_autosave_t += delta
		if _autosave_t >= AUTOSAVE_S:
			save_now()
	hud.refresh(metrics)


## Carico mostrato sul monitor: il primo PC in camera, tutta la sede dopo il trasloco.
func _screen_load() -> float:
	var hosts_m: Dictionary = sim.compute()["hosts"]
	if sim.state.site == "camera":
		return float(hosts_m["h1"]["load"])
	var req := 0.0
	var cap := 0.0
	for id in hosts_m:
		req += float(hosts_m[id]["cpu_req"])
		cap += float(hosts_m[id]["cpu_cap"])
	return clampf(req / maxf(cap, 1.0), 0.0, 1.0)


func _update_hint(delta: float) -> void:
	var st := sim.state
	var counting: bool = not hud.is_menu_open() and not st.tripped and not st.insolvent and not st.victory and float(metrics["margin"]) <= 0.0
	if counting:
		_zero_margin_t += delta
	else:
		_zero_margin_t = 0.0
	hud.hint_active = _zero_margin_t >= float(content.economy["zero_margin_hint_s"])


func contextual_hint(m: Dictionary) -> String:
	var st := sim.state
	var any_on := false
	for h in st.hosts:
		any_on = any_on or bool(h["on"])
	if not any_on:
		return Loc.t("hint.power_on")
	if st.contracts.is_empty():
		return Loc.t("hint.sign")
	var active := 0
	var on_off_host := 0
	for c in st.contracts:
		if str(c["state"]) == "active":
			active += 1
			if not bool(st.host(str(c["host"]))["on"]):
				on_off_host += 1
	if active == 0:
		return Loc.t("hint.resume")
	if on_off_host > 0:
		return Loc.t("hint.host_off")
	if float(m["margin"]) <= 0.0:
		return Loc.t("hint.costs")
	return ""


func _update_audio() -> void:
	var on := 0
	var load_sum := 0.0
	var eco := true
	for h in sim.state.hosts:
		var hm: Dictionary = metrics["hosts"][str(h["id"])]
		if bool(hm["on"]):
			on += 1
			load_sum += float(hm["load"])
			eco = eco and str(h["profile"]) == "eco"
	if on == 0 or hud.menu_kind() == "main":
		Sfx.set_fans(0, 0.0, false)
	else:
		Sfx.set_fans(on, load_sum / float(on), eco)


func _on_events(events: Array) -> void:
	hud.on_events(events)
	for e in events:
		match str(e["kind"]):
			"power_on", "restored", "restart":
				Sfx.play("relay")
			"heat_halt", "broken", "shed", "heat_slow":
				Sfx.play("fault", -8.0)
			"serviced", "placed":
				Sfx.play("relay", -8.0)
			"relocated":
				Sfx.play("chime")
			"power_off":
				Sfx.play("relay", -4.0)
			"trip":
				Sfx.cut_fans()
				Sfx.play("fault")
			"victory":
				Sfx.play("chime")
			"bought":
				Sfx.play("relay", -6.0)


# ================================================================ comandi

## Esegue un comando dalla UI. Gestisce conferme, errori leggibili e salvataggi.
func run(cmd: Dictionary) -> Dictionary:
	var res := sim.execute(cmd)
	if not bool(res.get("ok", false)):
		var err: String = str(res.get("error", "err.invalid"))
		if err == "err.overload":
			_dialog_pause(true)
			hud.show_overload(cmd, res)
		elif err != "err.same_state":
			var extra := ""
			if err == "err.no_funds":
				extra = " " + Loc.t("err.no_funds_detail", {"v": Loc.cr(float(res.get("missing", 0.0)))})
			hud.show_toast(Loc.t(err) + extra, "error")
		return res
	var kind: String = str(cmd.get("type", ""))
	if kind in ["ops", "cool_move", "buy", "sign", "replace", "close", "restore_safe", "minimal_restart", "continue", "rename", "pin", "renew", "sell", "place", "service", "relocate", "protect", "keep", "move"] or bool(res.get("tripped", false)):
		save_now()
	if bool(res.get("tripped", false)):
		# L'avviso occupa il posto dei fogli; la presa resta evidenziata nella stanza.
		hud.close_panel()
		highlight_host("outlet")
	metrics = sim.compute()
	return res


func confirm_overload() -> void:
	var cmd: Dictionary = hud.pending_overload.get("cmd", {}).duplicate()
	hud.hide_critical()
	cmd["force"] = true
	_dialog_speed = -1
	run(cmd)


func cancel_overload() -> void:
	hud.hide_critical()
	_dialog_pause(false)


func _dialog_pause(on: bool) -> void:
	if on:
		if _dialog_speed < 0:
			_dialog_speed = sim.state.speed
			if sim.state.speed > 0:
				sim.execute({"type": "speed", "value": 0})
	else:
		if _dialog_speed > 0:
			sim.execute({"type": "speed", "value": _dialog_speed})
		_dialog_speed = -1


func set_speed(v: int) -> void:
	var r := sim.execute({"type": "speed", "value": v})
	if not bool(r.get("ok", false)):
		hud.show_toast(Loc.t(str(r.get("error", "err.invalid"))), "warn")


func toggle_pause() -> void:
	if not sim.state.clock_started:
		hud.show_toast(Loc.t("err.clock_not_started"), "warn")
		return
	set_speed(sim.state.resume_speed if sim.state.speed == 0 else 0)


func menu_opened() -> void:
	_menu_speed = sim.state.speed
	if sim.state.speed > 0:
		sim.execute({"type": "speed", "value": 0})


func menu_closed() -> void:
	if _menu_speed > 0:
		sim.execute({"type": "speed", "value": _menu_speed})
	_menu_speed = -1


# ================================================================ selezione

func select(id: String) -> void:
	if id.is_empty():
		room.set_selected("")
		if hud.panel_kind in ["host", "modem", "outlet", "zone", "rack"]:
			hud.close_panel()
		return
	if id.begins_with("slot"):
		if hud.build_mode:
			confirm_placement(id.trim_prefix("slot").to_int())
		return
	# Il diorama potrebbe non avere ancora istanziato una macchina appena acquistata.
	room.apply_snapshot(sim.state, sim.compute(), load_history)
	room.set_selected(id)
	if sim.state.host(id).size() > 0:
		hud.open_panel("host", id)
	elif sim.state.rack(id).size() > 0:
		hud.open_panel("rack", id)
	elif id.begins_with("zone"):
		hud.open_panel("zone", id.trim_prefix("zone"))
	else:
		hud.open_panel(id)
	room.rig.focus_on(room.world_pos_of(id))


func highlight_host(hid: String) -> void:
	room.set_selected(hid)
	room.rig.focus_on(room.world_pos_of(hid))


func on_panel_opened(kind: String, arg: String) -> void:
	if kind in ["host", "rack"]:
		room.set_selected(arg)
	elif kind in ["modem", "outlet"]:
		room.set_selected(kind)
	elif kind != "place":
		room.set_selected("")
	if hud.build_mode and kind != "place":
		_set_build(false)


func on_panel_closed(kind: String) -> void:
	room.set_selected("")
	if kind == "place" and hud.build_mode:
		_set_build(false)


func set_build_mode(on: bool, item: String = "tower_used") -> void:
	if not on:
		var back := "shop" if build_host.is_empty() else "host"
		var arg := build_host
		_set_build(false)
		if hud.panel_kind == "place":
			hud.open_panel(back, arg)
		return
	var why := sim.buy_block(item)
	if why.is_empty() and sim.state.balance + Simulation.EPS < sim.price_of(item):
		why = "err.no_funds"
	if not why.is_empty():
		hud.show_toast(Loc.t(why), "error")
		return
	build_item = item
	build_host = ""
	_show_spots(SiteRules.spots(content, sim.state, item))


## Sceglie un altro posto per una macchina spenta.
func set_move_mode(hid: String) -> void:
	var h := sim.state.host(hid)
	if h.is_empty() or bool(h["on"]):
		return
	var spots: Array = []
	var units := SiteRules.units_of(content, h)
	if units == 0:
		spots = SiteRules.spots(content, sim.state, str(h["model"]))
	else:
		for r in sim.state.racks:
			if str(r["id"]) != str(h["rack"]) and SiteRules.free_unit(content, sim.state, str(r["id"]), units, hid) >= 0:
				spots.append({"rack": str(r["id"])})
	if spots.is_empty():
		hud.show_toast(Loc.t("err.no_other_spot"), "warn")
		return
	build_item = str(h["model"])
	build_host = hid
	_show_spots(spots)


## Evidenzia i posti liberi: il primo è quello consigliato.
func _show_spots(spots: Array) -> void:
	var best := sim.best_spot(build_item)
	build_spots = []
	for x: Dictionary in spots:
		var spot := x.duplicate()
		if spot.has("rack"):
			spot["unit"] = SiteRules.free_unit(content, sim.state, str(spot["rack"]), int(content.machines[build_item]["units"]), build_host)
		if x == best:
			build_spots.push_front(spot)
		else:
			build_spots.append(spot)
	# Il diorama deve già contenere rack e macchine appena comprati.
	room.apply_snapshot(sim.state, sim.compute(), load_history)
	_set_build(true)
	hud.open_panel("place")
	room.set_selected("slot")
	room.rig.focus_on(room.world_pos_of("slot"))


func _set_build(on: bool) -> void:
	hud.build_mode = on
	if not on:
		build_spots = []
		build_host = ""
	room.set_build_mode(build_item if on else "", build_spots)


func confirm_placement(index: int = 0) -> void:
	if not hud.build_mode or index >= build_spots.size():
		return
	var cmd := {"type": "buy", "item": build_item}
	if not build_host.is_empty():
		cmd = {"type": "place", "host": build_host}
	for key: String in ["cell", "rack", "zone"]:
		if build_spots[index].has(key):
			cmd[key] = build_spots[index][key]
	var r := run(cmd)
	if not bool(r.get("ok", false)):
		return
	_set_build(false)
	if not str(r.get("host", "")).is_empty():
		select(str(r["host"]))
	elif cmd.has("zone"):
		select("zone%d" % int(cmd["zone"]))
	else:
		select(str(sim.state.racks.back()["id"]))


## Vende una macchina, un rack vuoto o un'unità di raffreddamento.
func sell(id: String) -> void:
	var was_host := not sim.state.host(id).is_empty() or not sim.state.rack(id).is_empty()
	if bool(run({"type": "sell", "id": id}).get("ok", false)) and was_host:
		hud.open_panel("devices")


## Sposta altrove tutti i clienti di una macchina, uno per uno e solo dove c'è posto.
func evacuate(hid: String) -> void:
	var left := 0
	for c in sim.state.contracts.duplicate():
		if str(c["host"]) != hid or c.has("mig"):
			continue
		var to := sim.best_host(str(c["service"]), hid)
		if to.is_empty() or not bool(sim.execute({"type": "move", "contract": c["id"], "host": to}).get("ok", false)):
			left += 1
	save_now()
	if left > 0:
		hud.show_toast(Loc.t("host.evacuate_left", {"n": left}), "warn")


func relocate() -> void:
	hud.hide_critical()
	hud.close_panel()
	var r := run({"type": "relocate"})
	_dialog_pause(false)
	if bool(r.get("ok", false)):
		load_history.clear()
		room.apply_snapshot(sim.state, sim.compute(), load_history)


# ================================================================ testi

func host_name(hid: String) -> String:
	var h := sim.state.host(hid)
	if h.is_empty():
		return hid
	if h.get("remote",false):
		return Loc.t("reg.node",{"n":int(h.slot)-23})
	var n: String = str(h.get("name", ""))
	if not n.is_empty():
		return n
	return Loc.t("host.default_node" if int(content.machines[str(h["model"])]["units"]) > 0 else "host.default", {"n": hid.substr(1)})


func offer_name(oid: String) -> String:
	# Le offerte della bacheca hanno un numero: "shop_2#17".
	return Loc.t("offer.%s.name" % oid.get_slice("#", 0))


func describe_command(cmd: Dictionary) -> String:
	match str(cmd.get("type", "")):
		"power":
			return Loc.t("do.power_on", {"h": host_name(str(cmd["host"]))})
		"profile":
			return Loc.t("do.profile", {"h": host_name(str(cmd["host"])), "p": Loc.t("profile.%s" % str(cmd["profile"]))})
		"sign":
			return Loc.t("do.sign", {"n": offer_name(str(cmd["offer"])), "h": host_name(str(cmd["host"]))})
		"resume":
			return Loc.t("do.resume", {"n": offer_name(str(sim.state.contract(str(cmd["contract"])).get("offer", "")))})
		"move":
			return Loc.t("do.move", {"n": offer_name(str(sim.state.contract(str(cmd["contract"])).get("offer", ""))), "h": host_name(str(cmd["host"]))})
		"replace":
			return Loc.t("do.replace", {"n": offer_name(str(cmd["offer"]))})
	return Loc.t("do.generic")


## Rimedi per un sovraccarico, provati su copie dello stato: ogni voce è un elenco di comandi reali.
func overload_remedies(cmd: Dictionary) -> Array:
	var out: Array = []
	var radio := sim.state.contract_for_offer("radio")
	if not radio.is_empty():
		for o in sim.visible_offers():
			if str(o["service"]) == "forum":
				_add_remedy(out, Loc.t("fixit.swap"), [{"type": "replace", "contract": radio["id"], "offer": o["id"]}, cmd])
				break
	var eco: Array = []
	for h in sim.state.hosts:
		var own: bool = str(cmd.get("type", "")) == "profile" and str(cmd.get("host", "")) == str(h["id"])
		if str(h["profile"]) != "eco" and not own:
			eco.append({"type": "profile", "host": h["id"], "profile": "eco"})
	if not eco.is_empty():
		_add_remedy(out, Loc.t("fixit.eco"), eco + [cmd])
	var line := "power_line" if sim.state.site == "camera" else "power_level"
	if sim.buy_block(line).is_empty():
		var price := sim.price_of(line)
		var label := Loc.t("item.power_line.name") if line == "power_line" else Loc.t("item.power_level.to", {"v": Loc.watts(sim.next_level_value(line))})
		var missing := price - sim.state.balance
		if missing > Simulation.EPS:
			out.append({"label": label, "detail": Loc.t("fixit.missing", {"p": Loc.cr(price, 0), "v": Loc.cr(missing)}), "enabled": false, "cmds": []})
		else:
			_add_remedy(out, label, [{"type": "buy", "item": line}, cmd], price)
	return out


func _add_remedy(out: Array, label: String, cmds: Array, price: float = 0.0) -> void:
	var copy := Simulation.new(content, sim.state.duplicate_state())
	for c: Dictionary in cmds:
		if not bool(copy.execute(c.duplicate()).get("ok", false)):
			return
	var m := copy.compute()
	var quality := Loc.t("fixit.quality_all")
	var low := 0.999
	for c in copy.state.contracts:
		var q: float = m["contracts"][str(c["id"])]["quality"]
		if str(c["state"]) == "active" and q < low:
			low = q
			quality = Loc.t("fixit.quality", {"n": offer_name(str(c["offer"])), "q": Loc.pct(q)})
	var detail := Loc.t("fixit.free", {"w": Loc.num(float(m["watts"]))}) if price <= 0.0 else Loc.t("fixit.paid", {"p": Loc.cr(price, 0), "w": Loc.num(float(m["watts"])), "l": Loc.num(float(m["limit"]))})
	out.append({"label": label, "detail": detail + ", " + quality, "enabled": true, "cmds": cmds})


func apply_remedy(cmds: Array) -> void:
	hud.hide_critical()
	_dialog_pause(false)
	for c: Dictionary in cmds:
		if not bool(run(c.duplicate()).get("ok", false)):
			return


func event_text(e: Dictionary) -> String:
	var kind: String = str(e["kind"])
	var a: Dictionary = (e.get("args", {}) as Dictionary).duplicate()
	var f := {}
	if a.has("host"):
		f["h"] = host_name(str(a["host"])) if not str(a["host"]).is_empty() else ""
	if a.has("offer"):
		f["n"] = offer_name(str(a["offer"]))
	if a.has("old"):
		f["o"] = offer_name(str(a["old"]))
	if a.has("item"):
		f["i"] = Loc.t("item.%s.name" % str(a["item"]))
	if a.has("price"):
		f["p"] = Loc.cr(float(a["price"]), 0)
	if a.has("watts"):
		f["w"] = Loc.watts(float(a["watts"]))
	if a.has("limit"):
		f["l"] = Loc.watts(float(a["limit"]))
	if a.has("profile"):
		f["p"] = Loc.t("profile.%s" % str(a["profile"]))
	if a.has("amount"):
		f["v"] = Loc.cr(float(a["amount"]))
	if a.has("quality"):
		f["q"] = Loc.num(floorf(float(a["quality"]) * 1000.0 + 0.0001) / 10.0, 1) + "%"
	if a.has("rep"):
		f["r"] = ("+" if float(a["rep"]) > 0.0 else "") + Loc.num(float(a["rep"]))
	if a.has("zone"):
		f["z"] = SitePanels.letter(int(a["zone"]))
	if a.has("site"):
		f["n"] = Loc.t("site.%s.name" % str(a["site"]))
	if a.has("kind"):
		f["k"] = Loc.t("incident.%s" % str(a["kind"]))
	if a.has("seconds"):
		f["s"] = Loc.duration(float(a["seconds"]))
	if kind == "goal":
		return ""
	return Loc.t("ev.%s" % kind, f)


# ================================================================ partita e salvataggi

func save_info() -> Dictionary:
	var l := save_service.load_game()
	if bool(l.get("ok", false)):
		var st: Dictionary = l["state"]
		var t := int(st.get("tick", 0))
		var summary := Loc.t("menu.save_summary", {"b": Loc.cr(float(st.get("balance", 0.0))), "d": t / 600 + 1, "m": str((t % 600) / 60).pad_zeros(2), "s": str(t % 60).pad_zeros(2)})
		var msg := ""
		if not str(l.get("message", "")).is_empty():
			msg = Loc.t(str(l["message"]))
		return {"can_continue": true, "summary": summary, "message": msg}
	match str(l.get("error", "")):
		"future":
			return {"can_continue": false, "message": Loc.t("save.future")}
		"corrupt":
			return {"can_continue": false, "message": Loc.t("save.corrupt")}
	return {"can_continue": false}


func new_game() -> void:
	var l := save_service.load_game()
	if str(l.get("error", "")) == "corrupt":
		save_service.set_aside_corrupt(int(Time.get_unix_time_from_system()))
	var seed_v := int(Time.get_unix_time_from_system()) % 1000000 + 1
	_start_with_state(GameState.create_new(content, seed_v), true)
	if save_service.future_locked:
		hud.show_toast(Loc.t("save.future_no_write"), "warn")


func continue_game() -> void:
	var l := save_service.load_game()
	if not bool(l.get("ok", false)):
		hud.show_main_menu(Loc.t("save.corrupt"))
		return
	var st := GameState.new()
	st.apply_dict(l["state"])
	_start_with_state(st, false)
	if not str(l.get("message", "")).is_empty():
		hud.show_toast(Loc.t(str(l["message"])), "warn")


func _start_with_state(st: GameState, save_immediately: bool) -> void:
	sim = Simulation.new(content, st)
	sim.drain_events()
	load_history.clear()
	room.reset()
	room.set_selected("")
	_set_build(false)
	hud.unread = 0
	hud._clients_tab = ""
	hud.hide_critical()
	hud.panel_kind = ""
	hud.hide_menu()
	hud.close_panel()
	room.rig.center_room()
	playing = true
	_autosave_t = 0.0
	_zero_margin_t = 0.0
	_dialog_speed = -1
	_menu_speed = -1
	metrics = sim.compute()
	if save_immediately:
		save_now()


func save_now() -> void:
	_autosave_t = 0.0
	if not playing or has_meta("smoke_test"):
		return
	var r := save_service.save(sim.state, int(Time.get_unix_time_from_system()))
	if not bool(r.get("ok", false)) and str(r.get("error", "")) != "future":
		hud.show_toast(Loc.t("save.failed"), "error")


func quit_to_menu() -> void:
	save_now()
	playing = false
	sim = Simulation.new(content, GameState.create_new(content))
	room.reset()
	hud.close_panel()
	hud.hide_critical()
	hud._menu_kind = ""
	hud.show_main_menu()
	room.rig.center_room()


func quit_game() -> void:
	save_now()
	get_tree().quit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_now()
			get_tree().quit()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			save_now()


# ================================================================ input

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		var focus := get_viewport().gui_get_focus_owner()
		if focus is LineEdit:
			if k.keycode == KEY_ESCAPE:
				focus.release_focus()
				get_viewport().set_input_as_handled()
			return
		match k.keycode:
			KEY_SPACE:
				if playing and not hud.is_menu_open():
					toggle_pause()
					get_viewport().set_input_as_handled()
			KEY_1, KEY_KP_1:
				if playing and not hud.is_menu_open():
					set_speed(1)
					get_viewport().set_input_as_handled()
			KEY_3, KEY_KP_3:
				if playing and not hud.is_menu_open():
					set_speed(3)
					get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if not hud.escape() and playing:
					hud.show_pause_menu()
				get_viewport().set_input_as_handled()


func _is_scroll_event(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
	return event is InputEventGesture


## Il trackpad manda molti eventi con una frazione di scatto; 0 = non indicato dal sistema.
func _wheel_amount(mb: InputEventMouseButton) -> float:
	return mb.factor if mb.factor > 0.0 else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if hud.is_menu_open():
		return
	# Godot lascia passare rotella e gesti attraverso i pannelli (es. a fine lista):
	# sopra l'interfaccia non devono mai muovere la camera.
	if _is_scroll_event(event) and hud.covers((event as InputEventMouse).position if event is InputEventMouse else (event as InputEventGesture).position):
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			room.rig.zoom_by(pow(0.9, _wheel_amount(mb)))
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			room.rig.zoom_by(pow(1.1, _wheel_amount(mb)))
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if mb.pressed:
				_press_pos = mb.position
				_press_button = mb.button_index
				_press_hit = room.pick(mb.position) if mb.button_index == MOUSE_BUTTON_LEFT else ""
				_dragging = true
				_drag_moved = false
			elif _dragging and mb.button_index == _press_button:
				_dragging = false
				if not _drag_moved and mb.button_index == MOUSE_BUTTON_LEFT and playing:
					var id := room.pick(mb.position)
					select(id)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		if not _drag_moved and mm.position.distance_to(_press_pos) > 6.0:
			_drag_moved = true
		# Trascinamento solo su spazio vuoto (o con tasto destro/centrale).
		if _drag_moved and (_press_hit.is_empty() or _press_hit.begins_with("zone") or _press_button != MOUSE_BUTTON_LEFT):
			room.rig.pan_pixels(mm.relative)
	elif event is InputEventMagnifyGesture:
		room.rig.zoom_by(1.0 / (event as InputEventMagnifyGesture).factor)
	elif event is InputEventPanGesture:
		room.rig.zoom_by(1.0 + (event as InputEventPanGesture).delta.y * 0.05)


# ================================================================ impostazioni e scala

func _update_ui_scale(force: bool) -> void:
	var vs := get_viewport().get_visible_rect().size
	var base := clampf(minf(vs.x / 1440.0, vs.y / 900.0), 0.85, 2.0)
	var sc := base * float(Settings.get_value("text_scale"))
	if force or absf(sc - _ui_scale) > 0.01:
		_ui_scale = sc
		hud.rebuild(sc)
	else:
		hud.layout()


func _on_setting_changed(key: String) -> void:
	match key:
		"text_scale":
			_update_ui_scale(true)
		"reduced_motion":
			room.reduced_motion = Settings.reduced_motion()
			room.rig.reduced_motion = Settings.reduced_motion()
		"quality":
			room.lighting.apply_quality(str(Settings.get_value("quality")))
		"fullscreen":
			_apply_window_settings()


func _apply_window_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var fs := bool(Settings.get_value("fullscreen"))
	var w := get_window()
	w.min_size = Vector2i(1024, 600)
	w.mode = Window.MODE_FULLSCREEN if fs else Window.MODE_WINDOWED


# ================================================================ schermate automatiche

func _shot(name: String) -> void:
	for i in 40:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var dir := _capture_dir
	if not dir.ends_with("/"):
		dir += "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("res://") else dir)
	var path := dir + _capture_prefix + name + ".png"
	img.save_png(path)
	print("schermata: ", path)


func _click_at(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().process_frame


func _wheel_at(at: Vector2) -> void:
	for i in 10:
		for pressed: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_WHEEL_UP
			ev.factor = 0.3
			ev.pressed = pressed
			ev.position = at
			ev.global_position = at
			Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().process_frame


func _click_menu(key: String) -> void:
	for b: Node in hud.menu_layer.find_children("*", "Button", true, false):
		if (b as Button).text == Loc.t(key) and not b.is_queued_for_deletion():
			await _click_at((b as Button).get_global_rect().get_center())
			break
	for i in 4:
		await get_tree().process_frame


## Percorso scriptato per le schermate (usa una cartella di salvataggio separata).
func _run_capture() -> void:
	save_service = SaveService.new("user://capture/")
	Settings.path = "user://capture/settings.cfg"
	var player_quality := str(Settings.get_value("quality"))
	hud.show_main_menu()
	await _shot("00_menu")
	# Verifica d'input reale: Opzioni, cambio di grafica, Indietro.
	Settings.set_value("quality", "quality")
	await _click_menu("menu.options")
	await _click_menu("opt.q_efficiency")
	await _shot("00_opzioni")
	var applied := str(Settings.get_value("quality")) == "efficiency"
	await _click_menu("ui.back")
	print("verifica Indietro dalle Opzioni: ", "OK" if applied and hud.menu_kind() == "main" else "FALLITO (%s)" % hud.menu_kind())
	Settings.set_value("quality", player_quality)
	new_game()
	await _shot("01_tramonto")
	# Verifica d'input reale: clic simulato sul tower attraverso HUD e raycast.
	var sp := room.rig.camera.unproject_position(room.world_pos_of("h1") + Vector3(0, 0.25, 0))
	await _click_at(sp)
	print("verifica clic sul tower: ", "OK" if hud.panel_kind == "host" and hud.panel_arg == "h1" else "FALLITO (%s)" % hud.panel_kind)
	select("h1")
	run({"type": "power", "host": "h1", "on": true})
	hud.open_panel("clients")
	await _shot("02_offerte")
	# Verifica d'input reale: la rotella sopra il pannello non deve zoomare la stanza.
	var zoom_before := room.rig.zoom
	await _wheel_at(hud.panel.get_global_rect().get_center())
	var still := is_equal_approx(room.rig.zoom, zoom_before)
	# Il centro dello schermo può essere coperto dalla bacheca.
	var room_point := Vector2(hud.panel.get_global_rect().position.x * 0.55, get_viewport().get_visible_rect().size.y * 0.52)
	await _wheel_at(room_point)
	print("verifica rotella su pannello e stanza: ", "OK" if still and room.rig.zoom < zoom_before else "FALLITO")
	room.rig.zoom = zoom_before
	run({"type": "sign", "offer": "radio", "host": "h1"})
	for i in 40:
		sim.step()
		load_history.append(float(sim.compute()["hosts"]["h1"]["load"]))
	select("h1")
	await _shot("03_tower_acceso")
	for i in 50:
		sim.step()
	set_build_mode(true)
	await _shot("04_costruzione")
	confirm_placement()
	run({"type": "power", "host": "h2", "on": true})
	await _shot("05_sovraccarico")
	confirm_overload()
	await _shot("06_blackout")
	run({"type": "restore_safe"})
	var radio := sim.state.contract_for_offer("radio")
	run({"type": "replace", "contract": radio["id"], "offer": "forum_a"})
	run({"type": "profile", "host": "h2", "profile": "eco"})
	run({"type": "power", "host": "h2", "on": true})
	run({"type": "sign", "offer": "forum_b", "host": "h2"})
	for i in 12:
		sim.step()
	hud.open_panel("balance")
	await _shot("07_bilancio")
	for i in 20:
		sim.step()
	await _shot("08_vittoria")
	# Fase 3: potenziamenti, bacheca, firma con un clic reale, scadenze.
	run({"type": "continue"})
	for i in 160:
		sim.step()
	run({"type": "buy", "item": "power_line"})
	run({"type": "buy", "item": "network_25"})
	run({"type": "close", "contract": sim.state.contract_for_offer("forum_b").get("id", "")})
	run({"type": "profile", "host": "h2", "profile": "normal"})
	set_speed(0)
	hud.show_clients("board")
	await _shot("09_bacheca")
	for card: Node in hud.panel.find_children("*", "Button", true, false):
		if card.has_meta("host_id") and not (card as Button).disabled:
			hud.panel_scroll.ensure_control_visible(card as Control)
			for i in 3:
				await get_tree().process_frame
			await _click_at((card as Control).get_global_rect().get_center())
			await _shot("09_destinazione")
			break
	var signed := false
	for line: Node in hud.panel.find_children("*", "Button", true, false):
		if line is SignLine and not line.is_queued_for_deletion():
			hud.panel_scroll.ensure_control_visible(line as Control)
			for i in 3:
				await get_tree().process_frame
			await _click_at((line as Control).get_global_rect().get_center())
			await get_tree().create_timer(1.0).timeout
			break
	for c in sim.state.contracts:
		signed = signed or c.has("tier")
	print("verifica firma dalla bacheca: ", "OK" if signed else "FALLITO")
	for i in 45:
		sim.step()
	hud.show_clients("active")
	await _shot("10_in_corso")
	hud.show_clients("deadlines")
	await _shot("11_scadenze")
	await _capture_sites()
	var saved := save_service.save(sim.state, 1)
	var again := GameState.new()
	again.apply_dict(save_service.load_game()["state"])
	print("verifica salvataggio e ripresa: ", "OK" if bool(saved["ok"]) and again.fingerprint() == sim.state.fingerprint() else "FALLITO")
	get_tree().quit()


## Fase 4 nella build: trasloco, posto scelto nella stanza, calore, sala e rack.
func _capture_sites() -> void:
	sim.state.balance = 3000.0
	hud.show_relocate()
	await _shot("12_trasloco")
	relocate()
	await _shot("13_garage")
	print("verifica trasloco in garage: ", "OK" if sim.state.site == "garage" else "FALLITO")
	run({"type": "buy", "item": "mini_pc"})
	set_build_mode(true, "fan")
	await _shot("14_posiziona")
	for i in build_spots.size():
		var at := room.rig.camera.unproject_position(room.world_pos_of("slot%s" % (str(i) if i > 0 else "")) + Vector3(0, 0.1, 0))
		if not hud.statement.get_global_rect().has_point(at) and not hud.obj_card.get_global_rect().has_point(at) and not hud.panel.get_global_rect().has_point(at) and room.pick(at).begins_with("slot"):
			await _click_at(at)
			break
	print("verifica ventola con un clic nella stanza: ", "OK" if sim.state.cooling.size() == 1 else "FALLITO")
	select("zone0")
	await _shot("15_zona")
	sim.state.balance = 60000.0
	sim.state.reputation = 40.0
	while sim.state.contracts.size() < 5:
		var c: Dictionary = sim.state.contracts[0].duplicate(true)
		c["id"] = "c9%d" % sim.state.contracts.size()
		sim.state.contracts.append(c)
	run({"type": "relocate"})
	print("verifica trasloco in sala: ", "OK" if sim.state.site == "hall" else "FALLITO")
	for i in 3:
		run({"type": "buy", "item": "rack"})
		run({"type": "buy", "item": "ac", "zone": i})
	for item: String in ["node_standard", "node_compute", "node_archive", "node_standard", "node_standard", "node_compute"]:
		run({"type": "buy", "item": item})
	for i in 60:
		sim.step()
	hud.close_panel()
	await _shot("16_sala")
	select(str(sim.state.racks[0]["id"]))
	await _shot("17_rack")
	hud.open_panel("shop")
	await _shot("18_acquisti_sala")


	hud.close_panel()
	sim.state.reputation = 80
	sim.state.balance = 80000
	for r in sim.state.racks.duplicate():
		if SiteRules.used_units(content,sim.state,r.id) == 0:
			run({"type":"buy","item":"node_standard","rack":r.id})
	run({"type":"relocate"})
	print("verifica datacenter: ", "OK" if sim.state.site == "dc" else "FALLITO")
	await _shot("19_datacenter")
	run({"type":"ops","action":"staff","role":"tech"})
	run({"type":"ops","action":"ups"})
	run({"type":"ops","action":"research","value":25})
	hud.open_panel("operations")
	await _shot("20_gestione")
	print("verifica gestione: ", "OK" if sim.state.ops.tech and sim.state.ops.ups and sim.state.ops.research == 25 else "FALLITO")
	sim.state.ops.completed = 2
	sim.state.ops.continuity = 2
	run({"type":"ops","action":"regional"})
	run({"type":"ops","action":"remote","item":"node_compute"})
	hud.close_panel()
	await _shot("21_regionale")
	print("verifica seconda sede: ", "OK" if sim.state.hosts.back().get("remote",false) else "FALLITO")
