class_name SitePanels
extends RefCounted
## Fogli che esistono dal garage in poi: zone termiche, rack, manutenzione, componenti e trasloco.

var hud: Hud


func _init(h: Hud) -> void:
	hud = h


func _sim() -> Simulation:
	return hud.game.sim


func _content() -> Content:
	return hud.game.content


static func letter(zone: int) -> String:
	return String.chr(65 + zone)


static func temp_color(t: float, c: Content) -> Color:
	if t >= float(c.heat["throttle"]):
		return UiTheme.FAULT
	return UiTheme.WARN if t >= float(c.heat["warn"]) else UiTheme.TEXT


func temp(v: float) -> String:
	return "%s °C" % Loc.num(v, 1)


## Descrive il posto di una macchina: zona e, per i nodi, rack e unità.
func place_text(h: Dictionary) -> String:
	var st := _sim().state
	if h.get("remote",false):
		return Loc.t("reg.fixed")
	var zone := SiteRules.zone_of(_content(), st, h)
	if zone < 0:
		return ""
	var rid := str(h["rack"])
	if rid.is_empty():
		return Loc.t("place.zone", {"z": letter(zone)})
	return Loc.t("place.rack", {"z": letter(zone), "r": rid.substr(1), "u": int(h["unit"]) + 1})


## Manutenzione, componenti, priorità, spostamento e vendita nella scheda della macchina.
func host_extras(body: VBoxContainer, hid: String) -> void:
	var sim := _sim()
	var c := _content()
	var h := sim.state.host(hid)
	var working := not (h["work"] as Dictionary).is_empty()
	var wear_row := hud._gauge_row(Loc.t("wear.title"), 8)
	body.add_child(hud._section(Loc.t("wear.section")))
	body.add_child(wear_row["node"])
	hud._live.append(func(_m: Dictionary) -> void:
		var hh := sim.state.host(hid)
		if hh.is_empty():
			return
		(wear_row["value"] as Label).text = "%s%%" % Loc.num(float(hh["wear"]), 0)
		(wear_row["bar"] as MeterBar).set_values(float(hh["wear"]), 100.0))
	if working:
		var left := hud._status_line("info", UiTheme.WARN, "")
		body.add_child(left)
		hud._live.append(func(_m: Dictionary) -> void:
			var w: Dictionary = sim.state.host(hid).get("work", {})
			if not w.is_empty():
				(left.get_child(1) as Label).text = Loc.t("wear.working", {"t": Loc.duration(float(w["left"]))}))
	else:
		var cost := sim.service_cost(h)
		var text := Loc.t("wear.repair" if bool(h["broken"]) else "wear.service", {"p": Loc.cr(cost, 0) if cost > 0.0 else Loc.t("wear.free"), "s": sim.service_time(h)})
		var b := hud._btn(text, "PrimaryButton" if bool(h["broken"]) else "", "", func() -> void: hud.game.run({"type": "service", "host": hid}))
		b.disabled = float(h["wear"]) < 1.0
		body.add_child(b)
		if sim.state.ops.tech and not sim.state.ops.leaving.has("tech") and float(h.wear) >= 1:
			action(body,Loc.t("ops.dequeue" if hid in sim.state.ops.queue else "ops.enqueue"),{"type":"ops","action":"queue","host":hid})
		body.add_child(hud._para(Loc.t("wear.note"), 14, UiTheme.MUTED))
	# Componenti: si montano a macchina spenta
	body.add_child(hud._section(Loc.t("parts.title")))
	var used := int(h["ram_up"]) + int(h["ssd_up"])
	body.add_child(hud._para(Loc.t("parts.count", {"n": used, "t": c.parts_max}), 15))
	if used < c.parts_max:
		if bool(h["on"]):
			body.add_child(hud._para(Loc.t("parts.off_first"), 15))
		else:
			for item: String in c.parts:
				var price := sim.price_of(item)
				var b := hud._btn(Loc.t("parts.buy", {"i": Loc.t("item.%s.name" % item), "p": Loc.cr(price, 0)}), "", "", func() -> void: hud.game.run({"type": "buy", "item": item, "host": hid}))
				b.disabled = sim.state.balance + Simulation.EPS < price
				body.add_child(b)
	# Posto, clienti e rivendita
	body.add_child(hud._section(Loc.t("host.manage")))
	if sim.state.protect:
		var ck := CheckButton.new()
		ck.text = Loc.t("host.keep")
		ck.add_theme_font_size_override("font_size", int(hud.px(16)))
		ck.custom_minimum_size.y = hud.px(44)
		ck.set_pressed_no_signal(bool(h["keep"]))
		ck.toggled.connect(func(on: bool) -> void: hud.game.run({"type": "keep", "host": hid, "value": on}))
		body.add_child(ck)
	var hosted := sim.state.contracts.filter(func(x: Dictionary) -> bool: return str(x["host"]) == hid and not x.has("mig"))
	if not hosted.is_empty() and sim.state.hosts.size() > 1:
		body.add_child(hud._btn(Loc.t("host.evacuate"), "", "", func() -> void: hud.game.evacuate(hid)))
	var move := hud._btn(Loc.t("host.relocate"), "", "", func() -> void: hud.game.set_move_mode(hid))
	move.disabled = bool(h["on"]) or working
	if not h.get("remote",false):
		body.add_child(move)
	else:
		move.free()
	if bool(h["on"]) and not h.get("remote",false):
		body.add_child(hud._para(Loc.t("host.relocate_off"), 14, UiTheme.MUTED))
	if not bool(h["starter"]):
		var sell := hud._btn(Loc.t("host.sell", {"p": Loc.cr(sim.resale_of(h), 0)}), "DangerButton", "", func() -> void: hud.game.sell(hid))
		sell.disabled = working or not hosted.is_empty() or sim.state.contracts.any(func(x: Dictionary) -> bool: return x.get("standby","") == hid or str(x["host"]) == hid or str((x.get("mig", {}) as Dictionary).get("to", "")) == hid)
		body.add_child(sell)
		if sell.disabled:
			body.add_child(hud._para(Loc.t("host.sell_busy"), 14, UiTheme.MUTED))


## Zona termica: temperatura, regime previsto, chi scalda e chi raffredda.
func zone(zone_i: int, m: Dictionary) -> void:
	var sim := _sim()
	var c := _content()
	var body := hud.panel_body
	hud._set_head("room", Loc.t("zone.title", {"z": letter(zone_i)}))
	if zone_i >= (m["zones"] as Array).size():
		return
	var gr := hud._gauge_row(Loc.t("zone.now"), 12)
	body.add_child(gr["node"])
	var steady := hud._kv(Loc.t("zone.target"), "")
	var net := hud._kv(Loc.t("zone.heat"), "")
	var rows := hud._vbox(0)
	body.add_child(rows)
	rows.add_child(steady)
	rows.add_child(net)
	var residual := hud._kv(Loc.t("zone.residual"), "")
	rows.add_child(residual)
	body.add_child(hud._para(Loc.t("zone.guide"), 15))
	var advice := hud._status_line("info", UiTheme.TEXT_2, "")
	body.add_child(advice)
	hud._live.append(func(mm: Dictionary) -> void:
		if zone_i >= (mm["zones"] as Array).size():
			return
		var z: Dictionary = mm["zones"][zone_i]
		var t := float(z["t"])
		var target := float(z["target"])
		(gr["value"] as Label).text = temp(t)
		(gr["value"] as Label).add_theme_color_override("font_color", temp_color(t, c))
		(gr["bar"] as MeterBar).set_values(t, float(c.heat["halt"]), target)
		hud._set_row(steady, temp(target), temp_color(target, c))
		hud._set_row(net, Loc.t("zone.heat_val", {"w": Loc.num(z["it"]), "c": Loc.num(z["cooling"])}))
		hud._set_row(residual, Loc.watts(maxf(0, float(z.it) - float(z.cooling))))
		var key := "zone.ok"
		if target >= float(c.heat["halt"]):
			key = "zone.halt"
		elif target >= float(c.heat["throttle"]) or (mm["hosts"] as Dictionary).values().any(func(x: Dictionary) -> bool: return int(x["zone"]) == zone_i and bool(x["throttled"])):
			key = "zone.slow"
		elif target >= float(c.heat["warn"]):
			key = "zone.warm"
		var col := temp_color(target, c)
		(advice.get_child(0) as VIcon).set_icon("ok" if key == "zone.ok" else "warn", col)
		(advice.get_child(1) as Label).text = Loc.t(key)
		(advice.get_child(1) as Label).add_theme_color_override("font_color", col))
	body.add_child(hud._section(Loc.t("zone.machines")))
	var list := hud._vbox(0)
	body.add_child(list)
	for h in sim.state.hosts:
		if SiteRules.zone_of(c, sim.state, h) == zone_i:
			var hid := str(h["id"])
			list.add_child(hud._device_button("tower", hud.game.host_name(hid), Loc.watts(m["hosts"][hid]["watts"]), "host", hid))
	if list.get_child_count() == 0:
		list.add_child(hud._para(Loc.t("zone.empty"), 15))
	body.add_child(hud._section(Loc.t("zone.cooling", {"n": SiteRules.cooling_in(sim.state, zone_i).size(), "t": int(c.heat["units_per_zone"])})))
	for u: Dictionary in SiteRules.cooling_in(sim.state, zone_i):
		var kind := str(u["kind"])
		var row := hud._hbox(10)
		var l := hud._para("%s: −%s" % [Loc.t("item.%s.name" % kind), Loc.watts(float(c.cooling[kind]["dissipates"]))], 16, UiTheme.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		var uid := str(u["id"])
		row.add_child(hud._btn(Loc.t("zone.sell", {"p": Loc.cr(sim.resale_of(u), 0)}), "", "", func() -> void: hud.game.sell(uid)))
		body.add_child(row)
		for dest in sim.state.zones.size():
			if dest == zone_i or SiteRules.cooling_in(sim.state, dest).size() >= int(c.heat.units_per_zone):
				continue
			var cmd := {"type": "cool_move", "id": uid, "zone": dest}
			var note := hud._para("", 14)
			body.add_child(note)
			hud._live.append(func(metrics: Dictionary) -> void:
				var a: Dictionary = metrics.zones[zone_i]
				var b: Dictionary = metrics.zones[dest]
				var factor := float(c.heat.per_watt)
				var delta := float(c.cooling[kind].dissipates)
				var ambient := float(a.target) - factor * maxf(0, float(a.it) - float(a.cooling))
				note.text = Loc.t("zone.compare", {"a": letter(zone_i), "b": letter(dest), "t": temp(ambient + factor * maxf(0, float(a.it) - float(a.cooling) + delta)), "u": temp(ambient + factor * maxf(0, float(b.it) - float(b.cooling) - delta))}))
			body.add_child(hud._btn(Loc.t("zone.move", {"z": letter(dest)}), "", "", func() -> void: hud.game.run(cmd)))
	if SiteRules.cooling_in(sim.state, zone_i).size() < int(c.heat["units_per_zone"]):
		for item: String in c.cooling:
			body.add_child(cooling_offer(item, zone_i, m))


## Raffreddamento per una zona precisa, con la temperatura che ne risulterebbe.
func cooling_offer(item: String, zone_i: int, m: Dictionary) -> Control:
	var sim := _sim()
	var c := _content()
	var price := sim.price_of(item)
	var copy := Simulation.new(c, sim.state.duplicate_state())
	copy.state.balance = maxf(price, copy.state.balance)
	copy.execute({"type": "buy", "item": item, "zone": zone_i})
	var after := copy.compute()
	var box := hud._card_box()
	var v := hud._vbox(6)
	box.add_child(v)
	v.add_child(hud._title(Loc.t("item.%s.name" % item), 18))
	v.add_child(hud._para(Loc.t("zone.effect", {"a": temp(float(m["zones"][zone_i]["target"])), "b": temp(float(after["zones"][zone_i]["target"])), "w": Loc.num(float(c.cooling[item]["watts"]))}), 15))
	var b := hud._btn(Loc.t("shop.buy", {"p": Loc.cr(price, 0)}), "PrimaryButton", "", func() -> void: hud.game.run({"type": "buy", "item": item, "zone": zone_i}))
	b.disabled = sim.state.balance + Simulation.EPS < price
	v.add_child(b)
	return box


## Rack aperto: unità occupate dall'alto in basso.
func rack(rid: String, m: Dictionary) -> void:
	var sim := _sim()
	var c := _content()
	var body := hud.panel_body
	var r := sim.state.rack(rid)
	if r.is_empty():
		hud.close_panel()
		return
	hud._set_head("room", Loc.t("rack.title", {"n": rid.substr(1)}))
	var used := SiteRules.used_units(c, sim.state, rid)
	var total := int(c.rack["units"])
	var gr := hud._gauge_row(Loc.t("rack.used"), 10)
	(gr["value"] as Label).text = "%d / %dU" % [used, total]
	(gr["bar"] as MeterBar).set_values(float(used), float(total))
	body.add_child(gr["node"])
	var zone_i := SiteRules.zone_of_cell(c, sim.state, int(r["cell"]))
	var zt := hud._kv(Loc.t("zone.title", {"z": letter(zone_i)}), "")
	body.add_child(zt)
	hud._live.append(func(mm: Dictionary) -> void:
		if zone_i < (mm["zones"] as Array).size():
			hud._set_row(zt, temp(float(mm["zones"][zone_i]["t"])), temp_color(float(mm["zones"][zone_i]["t"]), c)))
	var nodes := sim.state.hosts.filter(func(h: Dictionary) -> bool: return str(h["rack"]) == rid)
	nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["unit"]) > int(b["unit"]))
	var list := hud._vbox(0)
	body.add_child(list)
	for h: Dictionary in nodes:
		var hid := str(h["id"])
		list.add_child(hud._device_button("tower", hud.game.host_name(hid), Loc.t("rack.node", {"a": int(h["unit"]) + 1, "b": int(h["unit"]) + SiteRules.units_of(c, h), "w": Loc.watts(m["hosts"][hid]["watts"])}), "host", hid))
	if nodes.is_empty():
		list.add_child(hud._para(Loc.t("rack.empty"), 15))
	body.add_child(hud._btn(Loc.t("rack.add"), "PrimaryButton", "cart", func() -> void: hud.open_panel("shop")))
	if nodes.is_empty():
		body.add_child(hud._btn(Loc.t("host.sell", {"p": Loc.cr(sim.resale_of(r), 0)}), "DangerButton", "", func() -> void: hud.game.sell(rid)))


## Scheda della prossima sede in cima agli Acquisti, con i requisiti ancora aperti.
func relocation_card() -> Control:
	var sim := _sim()
	var c := _content()
	var r := sim.relocation()
	var site := str(r["site"])
	var d: Dictionary = c.sites[site]
	var price := float(r["price"])
	var box := hud._card_box()
	var v := hud._vbox(6)
	box.add_child(v)
	var top := hud._hbox(8)
	top.add_child(hud._title(Loc.t("site.%s.name" % site), 22))
	var pl := hud._lbl(Loc.cr(price, 0), 22, UiTheme.TEXT, 700, true)
	pl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(pl)
	v.add_child(top)
	v.add_child(hud._para(Loc.t("site.%s.desc" % site), 15))
	v.add_child(hud._para(Loc.t("site.specs", {"s": int(d["slots"]), "w": Loc.watts(float(d["power_limit_w"])), "n": int(d["bandwidth_mbps"]), "r": int(d["rent"])}), 15, UiTheme.TEXT))
	for key: String in ["clients", "racks", "reputation"]:
		var need := float(r[key]["need"])
		if need > 0.0:
			var ok := float(r[key]["have"]) + Simulation.EPS >= need
			v.add_child(hud._status_line("ok" if ok else "info", UiTheme.ACTIVE if ok else UiTheme.TEXT_2, Loc.t("site.need_%s" % key, {"a": Loc.num(float(r[key]["have"])), "b": Loc.num(need)})))
	var b := hud._btn(Loc.t("site.plan"), "PrimaryButton", "room", func() -> void: hud.show_relocate())
	v.add_child(b)
	var miss := hud._status_line("info", UiTheme.TEXT_2, "")
	v.add_child(miss)
	hud._live.append(func(mm: Dictionary) -> void:
		var short := price - sim.state.balance
		var ready := bool(sim.relocation().get("ready", false))
		b.disabled = not ready or short > Simulation.EPS
		miss.visible = short > Simulation.EPS
		var t := Loc.t("shop.missing", {"v": Loc.cr(maxf(short, 0.0))})
		var eta := sim.eta_to(price, mm)
		if eta > 0.0:
			t += " " + Loc.t("shop.missing_eta", {"t": Loc.duration(eta)})
		(miss.get_child(1) as Label).text = t)
	return box


## Conferma del trasloco: il tempo è fermo e annullare non cambia nulla.
func crit_relocate() -> void:
	var sim := _sim()
	var pv := sim.preview({"type": "relocate"})
	var site := str(sim.relocation().get("site", ""))
	if site.is_empty() or not pv.has("after"):
		hud.cancel_relocate.call_deferred()
		return
	var d: Dictionary = _content().sites[site]
	var m: Dictionary = hud.game.metrics
	var a: Dictionary = pv["after"]
	hud._crit_head(Loc.t("move.caption"), Loc.t("move.title", {"s": Loc.t("site.%s.name" % site)}), false)
	hud._crit_body.add_child(hud._para(Loc.t("move.desc"), 16, UiTheme.TEXT))
	var rows := hud._vbox(0)
	hud._crit_body.add_child(rows)
	rows.add_child(hud._kv(Loc.t("place.cost"), Loc.cr(float(d["price"]), 0)))
	rows.add_child(hud._kv(Loc.t("place.after"), Loc.cr(sim.state.balance - float(d["price"]))))
	rows.add_child(hud._kv(Loc.t("move.slots"), "%d → %d" % [int(SiteRules.site(_content(), sim.state)["slots"]), int(d["slots"])]))
	rows.add_child(hud._kv(Loc.t("hud.power"), "%s → %s" % [Loc.watts(m["limit"]), Loc.watts(a["limit"])]))
	rows.add_child(hud._kv(Loc.t("hud.network"), "%s → %s Mbps" % [Loc.num(m["net_cap"]), Loc.num(a["net_cap"])]))
	rows.add_child(hud._kv(Loc.t("balance.rent"), Loc.t("fmt.per_min", {"v": Loc.cr(float(d["rent"]))})))
	rows.add_child(hud._kv(Loc.t("hud.margin"), "%s → %s" % [Loc.signed_cr(m["margin"]), Loc.t("fmt.per_min", {"v": Loc.signed_cr(a["margin"])})]))
	hud._crit_body.add_child(hud._para(Loc.t("move.new_%s" % site), 15))
	var stay := hud._btn(Loc.t("move.stay"), "", "", hud.cancel_relocate)
	var go := hud._btn(Loc.t("move.go", {"p": Loc.cr(float(d["price"]), 0)}), "PrimaryButton", "", func() -> void: hud.game.relocate())
	hud._crit_row([go, stay])
	hud._focus_later(stay)


## Scelta della macchina con due frecce: regge bene anche venti nodi.
func host_picker(current: String, exclude: String, cb: Callable) -> Control:
	var sim := _sim()
	var ids: Array = []
	for h in sim.state.hosts:
		if str(h["id"]) != exclude:
			ids.append(str(h["id"]))
	var i := maxi(0, ids.find(current))
	var row := hud._hbox(6)
	for step: int in [-1, 1]:
		var b := hud._btn("‹" if step < 0 else "›", "", "", func() -> void: cb.call(ids[posmod(i + step, ids.size())]))
		b.custom_minimum_size = Vector2(hud.px(44), hud.px(44))
		b.tooltip_text = Loc.t("picker.prev" if step < 0 else "picker.next")
		b.disabled = ids.size() < 2
		row.add_child(b)
	var hm: Dictionary = hud.game.metrics["hosts"].get(current, {})
	var l := hud._lbl("%s, %s" % [hud.game.host_name(current), Loc.t("picker.free", {"n": Loc.num(maxf(0.0, float(hm.get("cpu_cap", 0.0)) - float(hm.get("cpu_req", 0.0))))}) if bool(hm.get("on", false)) else Loc.t("host.off_short")], 16, UiTheme.TEXT, 700, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = l.text
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	row.move_child(l, 1)
	return row


func action(body: VBoxContainer, title: String, cmd: Dictionary) -> Button:
	var b := hud._btn(title, "", "", func() -> void: hud.game.run(cmd))
	body.add_child(b)
	return b


func operations() -> void:
	var body := hud.panel_body
	var sim := _sim()
	var s := sim.state
	var a := s.ops
	hud._set_head("room", Loc.t("ops.title"))
	ups_panel(body)
	rules_panel(body)
	if s.site == "dc":
		research_panel(body)
	if s.site == "dc":
		region_panel(body)
	if s.ops.regional:
		final_panel(body)
	body.add_child(hud._section(Loc.t("ops.staff")))
	for role in _content().economy.staff:
		var title := Loc.t("ops.%s" % role, {"p":_content().economy.staff[role]})
		body.add_child(hud._para(title))
		if a.leaving.has(role):
			body.add_child(hud._para(Loc.t("ops.leaving")))
		else:
			action(body,Loc.t("ops.fire" if a[role] else "ops.hire"),{"type":"ops","action":"staff","role":role})
	if a.tech:
		body.add_child(hud._section(Loc.t("ops.queue")))
		for id in a.queue:
			var h := s.host(id)
			if not h.is_empty():
				action(body, Loc.t("ops.cancel",{"n":a.queue.find(id)+1,"h":hud.game.host_name(id),"p":Loc.cr(sim.service_cost(h))}),{"type":"ops","action":"queue","host":id})
		body.add_child(hud._para(Loc.t("ops.note")))


func ups_panel(body: VBoxContainer) -> void:
	var sim := _sim()
	var s := sim.state
	body.add_child(hud._section(Loc.t("ops.ups")))
	body.add_child(hud._para(Loc.t("ops.ups_note")))
	if not s.ops.ups:
		action(body,Loc.t("ops.buyups",{"p":sim.content.economy.ups.price}),{"type":"ops","action":"ups"})
		return
	var note := hud._para("")
	body.add_child(note)
	hud._live.append(func(_m: Dictionary) -> void:
		note.text = Loc.t("ops.battery",{"s":Loc.num(float(s.ops.charge)*float(sim.content.economy.ups.duration)),"w":Loc.num(sim._ups_load(s))}))
	for h in s.hosts:
		if not h.get("remote",false):
			action(body,Loc.t("ops.release" if h.id in s.ops.protected else "ops.assign",{"h":hud.game.host_name(h.id),"w":sim._max_draw(h)}),{"type":"ops","action":"assign","host":h.id})


func rules_panel(body: VBoxContainer) -> void:
	var a := _sim().state.ops
	body.add_child(hud._section(Loc.t("auto.title")))
	body.add_child(hud._para(Loc.t("auto.note")))
	for key in ["eco","wear","quality"]:
		var rule: Dictionary = a.rules.get(key,{})
		body.add_child(hud._para(Loc.t("auto.%s" % key)))
		var row := hud._hbox(4)
		body.add_child(row)
		var fields := []
		for field in ["threshold","priority","budget"]:
			var n := SpinBox.new()
			n.min_value = (76 if key == "eco" else 1) if field == "threshold" else (1 if field == "priority" else 0)
			n.max_value = 100 if field == "threshold" else (9 if field == "priority" else 99999)
			n.step = 0.01 if field == "budget" else 1.0
			n.value = float(rule.get(field,90 if field == "threshold" else 1))
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(n)
			fields.append(n)
		var cmd := {"type":"ops","action":"rule","key":key}
		body.add_child(hud._btn(Loc.t("auto.save"),"","",func() -> void:
			hud.game.run(cmd.merged({"threshold":fields[0].value,"priority":fields[1].value,"budget":fields[2].value}))))
		if not rule.is_empty():
			action(body,Loc.t("auto.stop"),cmd.merged({"remove":true}))
	if not a.decisions.is_empty():
		body.add_child(hud._section(Loc.t("auto.log")))
		for entry in a.decisions:
			body.add_child(hud._para(Loc.t("auto.row",{"s":entry.tick,"h":entry.host,"r":Loc.t("auto.%s" % entry.key),"p":Loc.cr(entry.cost)})))


func research_panel(body: VBoxContainer) -> void:
	var sim := _sim()
	var s := sim.state
	body.add_child(hud._section(Loc.t("lab.title")))
	if s.ops.efficiency + s.ops.operations + s.ops.continuity == 6:
		body.add_child(hud._para(Loc.t("lab.done")))
		return
	var note := hud._para("")
	body.add_child(note)
	hud._live.append(func(m: Dictionary) -> void:
		note.text = Loc.t("lab.points",{"n":s.ops.points,"p":Loc.num(s.ops.progress),"u":Loc.num(m.research,1)}))
	var title := hud._para(Loc.t("lab.cpu",{"n":s.ops.research}))
	body.add_child(title)
	var slider := HSlider.new()
	slider.value = s.ops.research
	slider.step = 5
	slider.custom_minimum_size.y = hud.px(36)
	slider.value_changed.connect(func(v: float) -> void: title.text = Loc.t("lab.cpu",{"n":int(v)}))
	slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			hud.game.run({"type":"ops","action":"research","value":int(slider.value)}))
	slider.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and e.is_pressed():
			hud.game.call_deferred("run",{"type":"ops","action":"research","value":int(slider.value)}))
	body.add_child(slider)
	for branch in ["efficiency","continuity","operations"]:
		var level := int(s.ops[branch])
		if level < 2:
			var title_text := Loc.t("lab.%s%d" % [branch,level+1])
			var cost := int(sim.content.economy.research.costs[level])
			action(body,Loc.t("lab.unlock",{"t":title_text,"p":cost}),{"type":"ops","action":"tech","branch":branch})


func region_panel(body: VBoxContainer) -> void:
	var sim := _sim()
	var s := sim.state
	body.add_child(hud._section(Loc.t("reg.title")))
	if not s.ops.regional:
		body.add_child(hud._para(Loc.t("reg.access",{"n":s.ops.completed})))
		var b := action(body,Loc.t("reg.open"),{"type":"ops","action":"regional"})
		b.disabled = s.ops.completed < 2
		return
	var note := hud._para("")
	body.add_child(note)
	hud._live.append(func(m: Dictionary) -> void:
		var n := s.hosts.filter(func(h: Dictionary) -> bool: return h.get("remote",false)).size()
		note.text = Loc.t("reg.local",{"p":Loc.cr(m.margin-m.remote_margin)})+"\n"+Loc.t("reg.used",{"n":n,"w":Loc.num(m.remote_w),"b":Loc.num(m.remote_net),"p":Loc.cr(m.remote_margin)}))
	for item in ["node_standard","node_archive","node_compute"]:
		action(body,Loc.t("reg.buy",{"i":Loc.t("item.%s.name" % item),"p":Loc.cr(sim.price_of(item),0)}),{"type":"ops","action":"remote","item":item})


func final_panel(body: VBoxContainer) -> void:
	var sim := _sim()
	var s := sim.state
	body.add_child(hud._section(Loc.t("final.title")))
	if s.ops.result != "":
		body.add_child(hud._para(Loc.t("final.%s" % s.ops.result)))
	if s.ops.won:
		return
	body.add_child(hud._para(Loc.t("final.note")))
	for c in s.contracts:
		if c.get("tier","") == "critical" and not sim.is_remote(s,c.host) and c.has("standby"):
			if sim.is_remote(s,c.standby):
				action(body,Loc.t("final.go",{"c":hud.game.offer_name(c.offer)}),{"type":"move","contract":c.id,"host":c.standby})
			elif s.ops.continuity >= 2:
				action(body,hud.game.offer_name(c.offer)+" · "+Loc.t("reg.send"),{"type":"ops","action":"geo","contract":c.id})
	var note := hud._para("")
	body.add_child(note)
	if s.ops.finale.is_empty():
		body.add_child(hud._btn(Loc.t("final.try"),"","",func() -> void: note.text = Loc.t("final.%s" % sim.trial())))
		action(body,Loc.t("final.start"),{"type":"ops","action":"finale"})
	else:
		hud._live.append(func(_m: Dictionary) -> void:
			if not s.ops.finale.is_empty():
				var elapsed := s.tick-int(s.ops.finale.start)
				var stage := "dark" if sim.external_outage(s) else ("soon" if elapsed < 60 else "back")
				note.text = Loc.t("final.running",{"t":elapsed,"stage":Loc.t("final.%s" % stage)}))
