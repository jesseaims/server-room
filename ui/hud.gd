class_name Hud
extends CanvasLayer
## HUD vettoriale in italiano, indipendente dal mondo 3D. Legge snapshot e invia comandi tramite il controller.

signal panel_changed(open: bool)

const NAV := ["devices", "clients", "shop", "balance"]
const NAV_ICON := {"devices": "room", "clients": "clients", "shop": "cart", "balance": "chart"}

var game: Node
var s := 1.0
var theme_res: Theme
var root: Control
var statement: PanelContainer
var clock_card: PanelContainer
var obj_card: PanelContainer
var panel: PanelContainer
var panel_body: VBoxContainer
var panel_title: Label
var panel_head: PanelContainer
var panel_scroll: ScrollContainer
var nav: PanelContainer
var nav_buttons: Dictionary = {}
var critical: PanelContainer
var toast: PanelContainer
var tags: Control
var menu_layer: Control
var hint_active := false

var panel_kind := ""
var panel_arg := ""
var critical_kind := ""
var pending_overload: Dictionary = {}
var unread := 0
var build_mode := false

var _live: Array[Callable] = []
var _top_live: Array[Callable] = []
var _obj_live: Array[Callable] = []
var _crit_live: Array[Callable] = []
var _panel_sig := ""
var _toast_t := 0.0
var _last_toast := ""
var _tag_nodes: Dictionary = {}
var _menu_kind := ""
var _menu_from := ""
var _menu_message := ""
var _menu_focus_slider := false
var _panel_tween: Tween
var _crit_scroll: ScrollContainer
var _crit_body: VBoxContainer
var _crit_sig := ""
var _crit_compact := false
var _close_cid := ""
var _offer_host: Dictionary = {}
var _board_pick := ""
var _host_page := 0
var _faces: Dictionary = {}
var _signing := false
## Schede cliente costruite per volta: con cento clienti il foglio resta pronto.
const CLIENTS_PAGE := 12
var _clients_shown := CLIENTS_PAGE
var _clients_tab := ""
var sites: SitePanels
var _move_to: Dictionary = {}


func _ready() -> void:
	sites = SitePanels.new(self)
	layer = 10


# ================================================================ costruzione


func rebuild(scale_factor: float) -> void:
	s = scale_factor
	theme_res = UiTheme.build(s)
	if root != null:
		root.queue_free()
	_tag_nodes.clear()
	root = Control.new()
	root.theme = theme_res
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	tags = Control.new()
	tags.set_anchors_preset(Control.PRESET_FULL_RECT)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tags)
	_build_statement()
	_build_clock()
	_build_objective()
	_build_panel()
	_build_nav()
	_build_critical()
	toast = PanelContainer.new()
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_theme_stylebox_override("panel", UiTheme.paper(s, UiTheme.PAPER, 14.0))
	root.add_child(toast)
	menu_layer = Control.new()
	menu_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(menu_layer)
	_panel_sig = ""
	_crit_sig = ""
	if not panel_kind.is_empty():
		var k := panel_kind
		panel_kind = ""
		open_panel(k, panel_arg, false)
	if not _menu_kind.is_empty():
		_show_menu(_menu_kind)
	layout()


func px(v: float) -> float:
	return round(v * s)


func _lbl(text: String, size_px: float = 16.0, color: Color = UiTheme.TEXT, weight: int = 400, tabular: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(px(maxf(size_px, 14.0))))
	l.add_theme_color_override("font_color", color)
	if weight != 400 or tabular:
		l.add_theme_font_override("font", UiTheme.font(weight, tabular))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if text.length() > 30:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = px(40)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Titolo di un foglio: grande, a capo se serve.
func _title(text: String, size_px: float = 28.0, color: Color = UiTheme.TEXT) -> Label:
	var l := _lbl(text, size_px, color, 700)
	l.add_theme_font_override("font", UiTheme.DISPLAY)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = px(40)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", int(-px(size_px * 0.06)))
	return l


func _center_icon(b: Control, icon_name: String, color: Color, size_px: float) -> VIcon:
	var ic := VIcon.make(icon_name, color, size_px)
	ic.anchor_left = 0.5
	ic.anchor_right = 0.5
	ic.anchor_top = 0.5
	ic.anchor_bottom = 0.5
	ic.offset_left = -size_px * 0.5
	ic.offset_right = size_px * 0.5
	ic.offset_top = -size_px * 0.5
	ic.offset_bottom = size_px * 0.5
	b.add_child(ic)
	return ic


func _para(text: String, size_px: float = 15.0, color: Color = UiTheme.TEXT_2) -> Label:
	var l := _lbl(text, size_px, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = px(40)
	return l


func _btn(text: String, variation: String = "", icon_name: String = "", cb: Callable = Callable()) -> Button:
	var b := Button.new()
	if not variation.is_empty():
		b.theme_type_variation = variation
	b.add_theme_font_size_override("font_size", int(px(16)))
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size.y = px(44)
	if icon_name.is_empty():
		b.text = text
	else:
		var strong := variation in ["PrimaryButton", "WineButton"]
		var fg: Color = UiTheme.PAPER if strong else (UiTheme.WINE if variation == "WineOutline" else UiTheme.INK)
		var hb := _hbox(8)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		var ic := VIcon.make(icon_name, fg, px(18))
		hb.add_child(ic)
		var tl := _lbl(text, 16, fg, 700 if strong else 400)
		tl.autowrap_mode = TextServer.AUTOWRAP_OFF
		tl.custom_minimum_size.x = 0
		tl.size_flags_horizontal = Control.SIZE_FILL
		hb.add_child(tl)
		b.add_child(hb)
		b.custom_minimum_size.x = tl.get_minimum_size().x + px(18) + px(40)
		# Le scritte dentro il pulsante seguono lo stato disabilitato.
		b.draw.connect(func() -> void:
			var c := Color("#6B7499") if b.disabled else fg
			tl.add_theme_color_override("font_color", c)
			ic.set_icon(icon_name, c))
	_press_feedback(b)
	if cb.is_valid():
		b.pressed.connect(func() -> void:
			Sfx.play("click", -8.0)
			cb.call())
	return b


func _press_feedback(b: Button) -> void:
	b.button_down.connect(func() -> void:
		if Settings.reduced_motion():
			return
		b.pivot_offset = b.size * 0.5
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.08))
	b.button_up.connect(func() -> void:
		if b.is_inside_tree():
			b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT))


func _hbox(sep: float = 8.0) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(px(sep)))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _vbox(sep: float = 8.0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(px(sep)))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _kv(key: String, value: String, value_color: Color = UiTheme.TEXT) -> HBoxContainer:
	var h := LedgerRow.new()
	h.line_width = maxf(1.0, round(s))
	h.custom_minimum_size.y = px(36)
	h.add_theme_constant_override("separation", int(px(8)))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_lbl(key, 16, UiTheme.TEXT))
	h.add_child(_spacer())
	var v := _lbl(value, 16, value_color, 700, true)
	v.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.custom_minimum_size.x = 0
	v.size_flags_horizontal = Control.SIZE_FILL
	h.add_child(v)
	return h


func _section(text: String) -> Label:
	var l := _lbl(text, 19, UiTheme.TEXT, 700)
	l.custom_minimum_size.y = px(40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


## Voce con misura: testo, valore e barra sottile al posto del filo.
func _gauge_row(key: String, h: float = 4.0) -> Dictionary:
	var v := _vbox(5)
	var top := _hbox(8)
	top.add_child(_lbl(key, 16, UiTheme.TEXT))
	top.add_child(_spacer())
	var val := _lbl("", 16, UiTheme.TEXT, 700, true)
	top.add_child(val)
	v.add_child(top)
	var bar := _meter(h)
	v.add_child(bar)
	return {"node": v, "value": val, "bar": bar}


func _meter(h: float = 8.0) -> MeterBar:
	var m := MeterBar.new()
	m.setup(s, h)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return m


func _status_line(icon_name: String, color: Color, text: String) -> HBoxContainer:
	var h := _hbox(8)
	h.add_child(VIcon.make(icon_name, color, px(18)))
	var l := _para(text, 15, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


func _card_box() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = UiTheme.RULE
	sb.border_width_bottom = int(maxf(1.0, round(s)))
	sb.content_margin_top = px(8)
	sb.content_margin_bottom = px(16)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Biglietto rosa attaccato al foglio, per ciò che richiede attenzione.
func _note_box() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiTheme.paper(s, UiTheme.PINK, 16.0)
	sb.shadow_size = 0
	p.add_theme_stylebox_override("panel", sb)
	return p


# ---------------------------------------------------------------- estratto conto


func _build_statement() -> void:
	_top_live.clear()
	statement = PanelContainer.new()
	var sb := UiTheme.paper(s, UiTheme.PAPER, 22.0)
	sb.content_margin_bottom = px(20)
	statement.add_theme_stylebox_override("panel", sb)
	root.add_child(statement)
	var v := _vbox(4)
	statement.add_child(v)
	v.add_child(_lbl(Loc.t("hud.balance"), 16, UiTheme.TEXT_2))
	var bal_l := _lbl("", 38, UiTheme.TEXT, 700, true)
	bal_l.add_theme_constant_override("line_spacing", 0)
	v.add_child(bal_l)
	var mar := _kv(Loc.t("hud.margin"), "")
	v.add_child(mar)
	var mar_l: Label = mar.get_child(2)
	var gap := Control.new()
	gap.custom_minimum_size.y = px(2)
	v.add_child(gap)
	var pw := _gauge_row(Loc.t("hud.power"))
	v.add_child(pw["node"])
	var gap2 := gap.duplicate()
	v.add_child(gap2)
	var nt := _gauge_row(Loc.t("hud.network"))
	v.add_child(nt["node"])
	var rep_gap := gap.duplicate()
	v.add_child(rep_gap)
	var rp := _gauge_row(Loc.t("hud.reputation"))
	v.add_child(rp["node"])
	_top_live.append(func(_m: Dictionary) -> void:
		var st: GameState = game.sim.state
		(rp["node"] as Control).visible = st.board_next >= 0
		rep_gap.visible = st.board_next >= 0
		(rp["value"] as Label).text = "%s / 100" % Loc.num(st.reputation)
		(rp["bar"] as MeterBar).set_values(st.reputation, 100.0))
	_top_live.append(func(m: Dictionary) -> void:
		var st: GameState = game.sim.state
		bal_l.text = Loc.cr(st.balance)
		var mv: float = m["margin"]
		mar_l.text = Loc.t("fmt.per_min", {"v": Loc.signed_cr(mv)})
		mar_l.add_theme_color_override("font_color", UiTheme.FAULT if mv < -0.001 else UiTheme.TEXT)
		var proj := -1.0
		if not pending_overload.is_empty():
			proj = float(pending_overload["watts"])
		var pl: Label = pw["value"]
		var pb: MeterBar = pw["bar"]
		if st.tripped:
			pl.text = Loc.t("hud.power_trip", {"w": Loc.num(st.trip_reading_w), "l": Loc.watts(m["limit"])})
			pl.add_theme_color_override("font_color", UiTheme.FAULT)
			pb.set_values(st.trip_reading_w, m["limit"])
		else:
			pl.text = "%s / %s" % [Loc.num(m["watts"]), Loc.watts(m["limit"])]
			pl.add_theme_color_override("font_color", UiTheme.TEXT)
			pb.set_values(m["watts"], m["limit"], proj)
		(nt["value"] as Label).text = "%s / %s Mbps" % [Loc.num(m["net_used"]), Loc.num(m["net_cap"])]
		(nt["bar"] as MeterBar).set_values(m["net_used"], m["net_cap"]))


# ---------------------------------------------------------------- tempo, avvisi e menu


func _build_clock() -> void:
	clock_card = PanelContainer.new()
	var sb := UiTheme.paper(s, UiTheme.PAPER, 6.0)
	sb.content_margin_left = px(20)
	sb.content_margin_right = px(8)
	clock_card.add_theme_stylebox_override("panel", sb)
	root.add_child(clock_card)
	var row := _hbox(4)
	clock_card.add_child(row)
	var tm_l := _lbl("", 16, UiTheme.TEXT, 700, true)
	row.add_child(tm_l)
	var gap := Control.new()
	gap.custom_minimum_size.x = px(4)
	row.add_child(gap)
	var speeds := _hbox(2)
	row.add_child(speeds)
	var sp_btns: Dictionary = {}
	var pause_icon: VIcon
	for v: int in [0, 1, 3]:
		var b := Button.new()
		b.theme_type_variation = "SegmentButton"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(px(44), px(44))
		b.add_theme_font_size_override("font_size", int(px(16)))
		for st_name: String in ["normal"]:
			b.add_theme_stylebox_override(st_name, UiTheme.button_box(s, Color.TRANSPARENT))
		if v == 0:
			pause_icon = _center_icon(b, "pause", UiTheme.TEXT, px(18))
			b.tooltip_text = Loc.t("hud.pause_key")
		else:
			b.text = "%d×" % v
			b.add_theme_stylebox_override("disabled", UiTheme.button_box(s, Color.TRANSPARENT))
			b.tooltip_text = Loc.t("hud.speed_key", {"k": v})
		var vv := v
		b.pressed.connect(func() -> void: game.set_speed(vv))
		speeds.add_child(b)
		sp_btns[v] = b
	_top_live.append(func(_m: Dictionary) -> void:
		var st: GameState = game.sim.state
		speeds.visible = st.clock_started
		if not st.clock_started:
			tm_l.text = Loc.t("hud.time_waiting")
		else:
			var per_day := int(game.content.economy["ticks_per_day"])
			var sec := st.tick % per_day
			tm_l.text = Loc.t("hud.day_time", {"d": st.tick / per_day + 1, "m": str(sec / 60).pad_zeros(2), "s": str(sec % 60).pad_zeros(2)})
			for k in sp_btns:
				(sp_btns[k] as Button).set_pressed_no_signal(st.speed == int(k))
				(sp_btns[k] as Button).disabled = int(k) > 0 and (st.tripped or st.insolvent or (st.victory and not st.victory_ack))
			pause_icon.set_icon("pause", UiTheme.PAPER if st.speed == 0 else UiTheme.TEXT)
		_place_clock())
	var ev := Button.new()
	ev.theme_type_variation = "FlatButton"
	ev.custom_minimum_size = Vector2(px(60), px(44))
	ev.focus_mode = Control.FOCUS_ALL
	ev.tooltip_text = Loc.t("hud.events")
	var ev_row := _hbox(4)
	ev_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	ev_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ev_row.add_child(VIcon.make("bell", UiTheme.TEXT, px(20)))
	var ev_count := _lbl("0", 15, UiTheme.TEXT, 700, true)
	ev_row.add_child(ev_count)
	ev.add_child(ev_row)
	ev.pressed.connect(func() -> void: toggle_panel("events"))
	row.add_child(ev)
	_top_live.append(func(_m: Dictionary) -> void:
		ev_count.text = str(unread)
		ev_count.visible = unread > 0)
	var mb := Button.new()
	mb.theme_type_variation = "FlatButton"
	mb.custom_minimum_size = Vector2(px(44), px(44))
	mb.tooltip_text = Loc.t("hud.menu")
	_center_icon(mb, "menu", UiTheme.TEXT, px(22))
	mb.pressed.connect(func() -> void: show_pause_menu())
	row.add_child(mb)


func _place_clock() -> void:
	clock_card.size = clock_card.get_combined_minimum_size()
	clock_card.position = Vector2(root.get_viewport_rect().size.x - px(40) - clock_card.size.x, 0)


# ---------------------------------------------------------------- obiettivo


func _build_objective() -> void:
	_obj_live.clear()
	obj_card = PanelContainer.new()
	obj_card.mouse_filter = Control.MOUSE_FILTER_STOP
	obj_card.add_theme_stylebox_override("panel", UiTheme.paper(s, UiTheme.PAPER, 20.0))
	root.add_child(obj_card)
	var v := _vbox(8)
	obj_card.add_child(v)
	v.add_child(_lbl(Loc.t("obj.caption"), 15, UiTheme.TEXT_2))
	var title := _title("", 21)
	v.add_child(title)
	var bar := _meter(10)
	v.add_child(bar)
	var sub := _para("", 15)
	v.add_child(sub)
	var news := _status_line("bell", UiTheme.WARN, "")
	v.add_child(news)
	var hint := _status_line("warn", UiTheme.WARN, "")
	v.add_child(hint)
	_obj_live.append(func(m: Dictionary) -> void:
		var st: GameState = game.sim.state
		var goal := float(game.content.economy["goal_balance"])
		bar.visible = false
		match st.objective_stage:
			Simulation.STAGE_POWER_ON:
				title.text = Loc.t("obj.power_on")
				sub.text = Loc.t("obj.power_on_sub")
			Simulation.STAGE_SIGN:
				title.text = Loc.t("obj.sign")
				sub.text = Loc.t("obj.sign_sub")
			Simulation.STAGE_GOAL:
				title.text = Loc.t("obj.goal", {"v": Loc.cr(goal, 0)})
				bar.visible = true
				bar.set_values(minf(st.balance, goal), goal)
				var eta: float = game.sim.eta_to(goal, m)
				if eta > 0.0:
					sub.text = Loc.t("obj.goal_eta", {"t": Loc.duration(eta)})
				else:
					sub.text = Loc.t("obj.goal_stalled")
			Simulation.STAGE_BUY_TOWER:
				title.text = Loc.t("obj.buy", {"v": Loc.cr(float(game.content.item_price("tower_used")), 0)})
				sub.text = Loc.t("obj.buy_sub")
			Simulation.STAGE_TWO_CLIENTS:
				var need := int(game.content.economy["victory_streak_ticks"])
				title.text = Loc.t("obj.two", {"s": need})
				bar.visible = true
				bar.set_values(float(st.streak), float(need))
				sub.text = Loc.t("obj.two_sub", {"n": int(m["full_quality"]), "s": st.streak, "t": need})
			_:
				if not st.victory_ack:
					title.text = Loc.t("obj.done")
					sub.text = Loc.t("obj.done_sub")
				else:
					var g: Dictionary = game.sim.next_goal()
					var gk := str(g["key"])
					var full := float(g["have"]) + Simulation.EPS >= float(g["need"]) and gk.begins_with("site_")
					title.text = Loc.t("goal.%s" % gk, {"v": Loc.cr(float(g["need"]), 0) if gk.begins_with("site_") else Loc.num(float(g["need"]))})
					sub.text = Loc.t("goal.%s_sub" % (gk if not full else "ready"))
					bar.visible = float(g["need"]) > 0.0
					bar.set_values(float(g["have"]), maxf(float(g["need"]), 1.0))
		var inc: Dictionary = st.incident
		news.visible = not inc.is_empty()
		if news.visible:
			var kind := str(inc["kind"])
			var wait := int(inc["start"]) - st.tick
			var left := wait + int(game.content.incidents["duration"])
			(news.get_child(1) as Label).text = Loc.t("incident.%s_soon" % kind, {"t": Loc.duration(float(wait))}) if wait > 0 else Loc.t("incident.%s_now" % kind, {"t": Loc.duration(float(maxi(left, 0)))})
		sub.visible = not panel.visible
		hint.visible = hint_active
		if hint_active:
			(hint.get_child(1) as Label).text = game.contextual_hint(m))


# ---------------------------------------------------------------- pannello contestuale


func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel)
	var v := _vbox(12)
	panel.add_child(v)
	panel_head = PanelContainer.new()
	panel_head.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(panel_head)
	var head := _hbox(8)
	panel_head.add_child(head)
	panel_title = _lbl("", 28, UiTheme.TEXT, 700)
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_title.clip_text = true
	head.add_child(panel_title)
	var close := Button.new()
	close.theme_type_variation = "FlatButton"
	close.custom_minimum_size = Vector2(px(44), px(44))
	close.tooltip_text = Loc.t("ui.close_esc")
	_center_icon(close, "close", UiTheme.TEXT, px(20))
	close.pressed.connect(close_panel)
	head.add_child(close)
	panel_scroll = ScrollContainer.new()
	panel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(panel_scroll)
	panel_body = _vbox(12)
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.mouse_filter = Control.MOUSE_FILTER_PASS
	panel_scroll.add_child(_padded(panel_body))
	panel_body.minimum_size_changed.connect(_fit_panel)


func _build_nav() -> void:
	nav = PanelContainer.new()
	nav.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	root.add_child(nav)
	var h := _hbox(4)
	nav.add_child(h)
	nav_buttons.clear()
	for k: String in NAV:
		var b := Button.new()
		b.theme_type_variation = "TabButton"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		var row := _hbox(8)
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(VIcon.make(NAV_ICON[k], UiTheme.TEXT, px(20)))
		var l := _lbl(Loc.t("nav.%s" % k), 16, UiTheme.TEXT, 700)
		row.add_child(l)
		b.add_child(row)
		b.custom_minimum_size = Vector2(l.get_minimum_size().x + px(28 + 40), px(54))
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		var kk := k
		b.pressed.connect(func() -> void: toggle_panel(kk))
		h.add_child(b)
		nav_buttons[k] = b
	_mark_tab("")


func _mark_tab(kind: String) -> void:
	if kind in ["host", "modem", "outlet"]:
		kind = "devices"
	elif kind == "place":
		kind = "shop"
	for k in nav_buttons:
		var b: Button = nav_buttons[k]
		b.set_pressed_no_signal(k == kind)
		var fg := UiTheme.PAPER if k == kind else UiTheme.INK
		var icon := b.get_child(0).get_child(0) as VIcon
		icon.set_icon(icon.icon, fg)
		(b.get_child(0).get_child(1) as Label).add_theme_color_override("font_color", fg)
		b.custom_minimum_size.y = px(64 if k == kind else 54)


func layout() -> void:
	if root == null:
		return
	var vs := root.get_viewport_rect().size
	var m := px(40)
	statement.position = Vector2(m, 0)
	statement.custom_minimum_size = Vector2(px(270), 0)
	statement.size = Vector2.ZERO
	_place_clock()
	nav.size = nav.get_combined_minimum_size()
	nav.position = Vector2(m, vs.y - px(64))
	nav.size.y = px(64)
	_fit_panel()
	_place_objective()
	_layout_critical()
	_layout_toast()
	_update_camera_occlusion()


func _sheets() -> bool:
	return panel_kind == "clients"


func _panel_width() -> float:
	var vs := root.get_viewport_rect().size
	if _sheets():
		return minf(px(780), maxf(vs.x * 0.56, vs.x - px(392)))
	return minf(px(400), vs.x * 0.5)


## Il foglio è alto quanto il suo contenuto; scorre solo se non ci sta.
func _fit_panel() -> void:
	if panel == null or not panel.visible or root == null:
		return
	var vs := root.get_viewport_rect().size
	var w := _panel_width()
	var x := vs.x - px(40) - w
	var top := px(80)
	var bottom := vs.y - px(32)
	if nav.position.x + nav.size.x > x - px(8):
		bottom = nav.position.y - px(12)
	var chrome := panel.get_combined_minimum_size().y
	var want := chrome + (panel_body.get_parent() as Control).get_combined_minimum_size().y
	var h := minf(want, bottom - top)
	panel_scroll.clip_contents = want > bottom - top + 0.5
	panel.size = Vector2(w, h)
	panel.position = Vector2(x, top)


func _place_objective() -> void:
	var vs := root.get_viewport_rect().size
	var modal := critical.visible
	obj_card.visible = _menu_kind.is_empty() and not modal
	if not obj_card.visible:
		return
	var w := px(300)
	obj_card.custom_minimum_size = Vector2(w, 0)
	obj_card.size = Vector2(w, 0)
	var h := obj_card.get_combined_minimum_size().y
	if panel.visible:
		obj_card.position = Vector2(px(40), vs.y - px(64) - px(16) - h)
	else:
		obj_card.position = Vector2(vs.x - px(40) - w, vs.y - px(32) - h)


func _layout_critical() -> void:
	if critical == null or not critical.visible:
		return
	var vs := root.get_viewport_rect().size
	var compact := _crit_compact
	var w := minf(px(420 if compact else 548), vs.x * (0.42 if compact else 0.58))
	critical.custom_minimum_size = Vector2(w, 0)
	var body: Control = _crit_scroll.get_child(0)
	_crit_scroll.custom_minimum_size.y = 0
	var chrome := critical.get_combined_minimum_size().y
	var h := minf(chrome + body.get_combined_minimum_size().y, vs.y - px(32))
	_crit_scroll.custom_minimum_size.y = h - chrome
	critical.size = Vector2(w, h)
	if compact:
		critical.position = Vector2(px(40), nav.position.y - px(16) - h)
	else:
		critical.position = Vector2(vs.x - px(40) - w, maxf(px(16), minf(px(92), vs.y - px(16) - h)))
	_update_camera_occlusion()


func _layout_toast() -> void:
	if toast == null or not toast.visible:
		return
	var vs := root.get_viewport_rect().size
	# Al centro dello spazio libero fra estratto conto e orologio.
	var left := statement.position.x + statement.size.x + px(16)
	var right := clock_card.position.x - px(16)
	var lb: Label = toast.get_child(toast.get_child_count() - 1).get_child(1)
	var want := lb.get_theme_font("font").get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lb.get_theme_font_size("font_size")).x + px(4)
	lb.custom_minimum_size.x = minf(want, maxf(px(160), minf(px(460), right - left - px(60))))
	toast.size = Vector2.ZERO
	toast.size = toast.get_combined_minimum_size()
	toast.position = Vector2(clampf((left + right - toast.size.x) * 0.5, px(8), vs.x - toast.size.x - px(8)), px(20))


func _update_camera_occlusion() -> void:
	if game == null or game.room == null:
		return
	var vs := root.get_viewport_rect().size
	var occ := 0.0
	if _menu_kind.is_empty():
		if panel.visible:
			occ = _panel_width() + px(40)
		elif critical.visible and not _crit_compact:
			occ = critical.size.x + px(40)
	game.room.rig.occluded_right = minf(occ, vs.x * 0.7)
	game.room.rig.occluded_bottom = 0.0


func toggle_panel(kind: String, arg: String = "") -> void:
	if panel_kind == kind and panel_arg == arg and panel.visible:
		close_panel()
	else:
		open_panel(kind, arg)


func open_panel(kind: String, arg: String = "", animate: bool = true) -> void:
	if kind == "events":
		unread = 0
	var was_open := panel.visible
	panel_kind = kind
	panel_arg = arg
	_panel_sig = ""
	panel.visible = true
	_mark_tab(kind)
	if game != null:
		game.on_panel_opened(kind, arg)
	_style_panel()
	# Prima del ridisegno: refresh_panel ripristina lo scorrimento che trova.
	panel_scroll.scroll_vertical = 0
	refresh_panel(true)
	layout()
	if animate and not was_open and not Settings.reduced_motion():
		if _panel_tween != null:
			_panel_tween.kill()
		panel.modulate.a = 0.0
		_panel_tween = create_tween()
		_panel_tween.tween_property(panel, "modulate:a", 1.0, 0.18).set_ease(Tween.EASE_OUT)
	panel_changed.emit(true)


## Clienti mostra contratti separati sul tavolo; gli altri pannelli sono un foglio unico.
func _style_panel() -> void:
	var edge := 0 if _sheets() else int(px(5))
	for side: String in ["left", "right", "top", "bottom"]:
		(panel_body.get_parent() as Control).add_theme_constant_override("margin_" + side, edge)
	if _sheets():
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var sb := UiTheme.paper(s, UiTheme.PAPER, 6.0)
		sb.content_margin_left = px(24)
		sb.content_margin_right = px(8)
		panel_head.add_theme_stylebox_override("panel", sb)
		panel_title.add_theme_font_size_override("font_size", int(px(21)))
	else:
		var sb := UiTheme.paper(s, UiTheme.PAPER, 24.0)
		sb.content_margin_top = px(18)
		panel.add_theme_stylebox_override("panel", sb)
		var hb := StyleBoxEmpty.new()
		hb.content_margin_left = px(5)
		panel_head.add_theme_stylebox_override("panel", hb)
		panel_title.add_theme_font_size_override("font_size", int(px(28)))


func close_panel() -> void:
	_clients_shown = CLIENTS_PAGE
	# Il foglio può essere solo nascosto da un avviso: va chiuso comunque.
	if not panel.visible and panel_kind.is_empty():
		return
	var kind := panel_kind
	panel_kind = ""
	panel_arg = ""
	_mark_tab("")
	if _panel_tween != null:
		_panel_tween.kill()
	panel.visible = false
	panel.modulate.a = 1.0
	if game != null:
		game.on_panel_closed(kind)
	layout()
	panel_changed.emit(false)


## Esc: chiude il pannello superiore. Restituisce false se non c'era nulla da chiudere.
func escape() -> bool:
	if not _menu_kind.is_empty():
		if _menu_kind == "options" and not _menu_from.is_empty():
			_show_menu(_menu_from)
			return true
		if _menu_kind == "pause":
			hide_menu()
			return true
		return _menu_kind != "main"
	if critical_kind == "overload":
		game.cancel_overload()
		return true
	if critical_kind == "close_confirm":
		hide_critical()
		return true
	if critical_kind == "relocate":
		cancel_relocate()
		return true
	if build_mode:
		game.set_build_mode(false)
		return true
	if panel.visible:
		close_panel()
		return true
	return false


# ---------------------------------------------------------------- aggiornamento


func refresh(m: Dictionary) -> void:
	if root == null or game == null:
		return
	for f in _top_live:
		f.call(m)
	statement.size = Vector2.ZERO
	for f in _obj_live:
		f.call(m)
	refresh_panel(false, m)
	_refresh_critical(m)
	_place_objective()
	_layout_toast()
	_refresh_tags()
	if toast.visible:
		_toast_t -= get_process_delta_time()
		if _toast_t <= 0.0:
			toast.visible = false
			_last_toast = ""


func refresh_panel(force: bool, m: Dictionary = {}) -> void:
	if not panel.visible or game == null:
		return
	if m.is_empty():
		m = game.metrics
	var sig := _signature()
	if force or (sig != _panel_sig and not _signing):
		_panel_sig = sig
		var scroll := panel_scroll.scroll_vertical
		for c in panel_body.get_children():
			c.queue_free()
		_live.clear()
		_build_panel_content(m)
		panel_scroll.set_deferred("scroll_vertical", scroll)
	for f in _live:
		f.call(m)


func _signature() -> String:
	var st: GameState = game.sim.state
	var aff := ""
	for item: String in game.sim.shop_items() + game.content.parts.keys():
		aff += "1" if st.balance + 0.000001 >= game.sim.price_of(item) else "0"
	return "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%d" % [panel_kind, panel_arg, _hosts_signature(), _contracts_signature(), str(st.upgrades), str(st.tripped), str(st.insolvent), str(build_mode), aff, str(st.clock_started), st.event_seq if panel_kind == "events" else 0]


## Usura e conti alla rovescia si aggiornano da soli: qui entra solo ciò che cambia i pulsanti.
func _hosts_signature() -> String:
	var st: GameState = game.sim.state
	var out := "%s|%s|%s|%s|%s" % [st.site, str(st.racks), str(st.cooling), str(st.levels), str(st.protect) + str(game.sim.ads_today(st)) + "/" + str(st.ops.revision)]
	for h in st.hosts:
		out += ";%s,%s,%s,%s,%s,%s,%s,%s,%s,%s" % [h["id"], h["model"], h["name"], h["on"], h["profile"], str([h["rack"], h["unit"], h["slot"]]), str([h["ram_up"], h["ssd_up"]]), h["broken"], (h["work"] as Dictionary).is_empty(), float(h["wear"]) >= 1.0]
	return out


## Solo ciò che cambia la forma del foglio: i valori che scorrono si aggiornano da soli.
func _contracts_signature() -> String:
	var st: GameState = game.sim.state
	var out := "%s|%d|%d|" % [_clients_tab, st.board_next, st.ledger.size()]
	for c in st.contracts:
		out += "%s,%s,%s,%s,%s,%s;" % [c["id"], c["offer"], c["host"], c["state"], str(c.get("fails", "")), c.has("mig")]
	for o in st.board:
		out += "%s,%s;" % [o["id"], str(o["pinned"])]
	if panel_kind == "clients" and not game.metrics.is_empty():
		out += "%s|%s|%s" % [str(game.metrics["net_used"]), str(game.metrics["watts"]), str(st.reputation)]
	return out


func _build_panel_content(m: Dictionary) -> void:
	match panel_kind:
		"host":
			_panel_host(panel_arg, m)
		"modem":
			_panel_modem(m)
		"outlet":
			_panel_outlet(m)
		"operations":
			sites.operations()
		"devices":
			_panel_devices(m)
		"clients":
			_panel_clients(m)
		"shop":
			_panel_shop(m)
		"balance":
			_panel_balance(m)
		"events":
			_panel_events()
		"place":
			_panel_place(m)
		"zone":
			sites.zone(panel_arg.to_int(), m)
		"rack":
			sites.rack(panel_arg, m)


func _set_head(_icon_name: String, title: String) -> void:
	panel_title.text = title


# ---------------------------------------------------------------- scheda tower


func _panel_host(hid: String, m: Dictionary) -> void:
	var st: GameState = game.sim.state
	var h := st.host(hid)
	if h.is_empty():
		close_panel()
		return
	var model: Dictionary = game.content.machines[str(h["model"])]
	_set_head("tower", Loc.t("host.title"))
	var body := panel_body
	# Nome modificabile
	var name_edit := LineEdit.new()
	name_edit.text = game.host_name(hid)
	name_edit.max_length = 24
	name_edit.placeholder_text = Loc.t("host.rename_hint")
	name_edit.tooltip_text = Loc.t("host.rename_hint")
	name_edit.text_submitted.connect(func(t: String) -> void:
		game.run({"type": "rename", "host": hid, "name": t})
		name_edit.release_focus())
	name_edit.focus_exited.connect(func() -> void:
		if name_edit.text != game.host_name(hid):
			game.run({"type": "rename", "host": hid, "name": name_edit.text}))
	body.add_child(name_edit)
	body.add_child(_para(Loc.t("host.spec", {"m": Loc.t("item.%s.name" % str(h["model"])), "cpu": int(model["cpu"]), "ram": int(SiteRules.ram_of(game.content, h)), "disk": int(SiteRules.disk_of(game.content, h))}), 15))
	var where := sites.place_text(h)
	if not where.is_empty():
		body.add_child(_para(where, 15))
	var status := _status_line("dot", UiTheme.TEXT_2, "")
	body.add_child(status)
	_live.append(func(mm: Dictionary) -> void:
		var hm: Dictionary = mm["hosts"][hid]
		var ic: VIcon = status.get_child(0)
		var lb: Label = status.get_child(1)
		var col := UiTheme.TEXT_2
		if st.tripped:
			col = UiTheme.FAULT
			ic.set_icon("fault", col)
			lb.text = Loc.t("host.status_tripped")
		elif not (st.host(hid).get("work", {}) as Dictionary).is_empty():
			col = UiTheme.WARN
			ic.set_icon("info", col)
			lb.text = Loc.t("host.status_work")
		elif bool(st.host(hid).get("broken", false)):
			col = UiTheme.FAULT
			ic.set_icon("fault", col)
			lb.text = Loc.t("host.status_broken")
		elif bool(hm["on"]):
			col = UiTheme.WARN if bool(hm["throttled"]) else UiTheme.TEXT
			ic.set_icon("warn" if bool(hm["throttled"]) else "ok", col)
			lb.text = Loc.t("host.status_hot" if bool(hm["throttled"]) else "host.status_on", {"load": Loc.pct(hm["load"]), "w": Loc.watts(hm["watts"])})
		elif bool(st.host(hid).get("halt", false)):
			col = UiTheme.FAULT
			ic.set_icon("fault", col)
			lb.text = Loc.t("host.status_halt")
		else:
			ic.set_icon("info", col)
			lb.text = Loc.t("host.status_off")
		lb.add_theme_color_override("font_color", col))
	# Interruttore, con previsione quando la macchina è spenta
	var on := bool(h["on"])
	if not on:
		var fc: Dictionary = game.sim.preview({"type": "power", "host": hid, "on": true})
		if fc.has("after"):
			var after_w: float = fc["after"]["watts"]
			var fv := _vbox(8)
			var gr := _gauge_row(Loc.t("host.forecast_title"), 12)
			(gr["value"] as Label).text = Loc.t("host.forecast_line", {"from": Loc.num(m["watts"]), "to": Loc.num(after_w), "l": Loc.watts(m["limit"])})
			(gr["bar"] as MeterBar).set_values(float(m["watts"]), float(m["limit"]), after_w)
			fv.add_child(gr["node"])
			if bool(fc["after"]["overload"]):
				fv.add_child(_status_line("warn", UiTheme.FAULT, Loc.t("host.forecast_over", {"w": Loc.num(float(fc["after"]["excess"]))})))
			else:
				fv.add_child(_para(Loc.t("host.forecast_ok", {"w": Loc.num(float(m["limit"]) - after_w)}), 15))
			body.add_child(fv)
	var sw := _btn(Loc.t("host.turn_off") if on else Loc.t("host.turn_on"), "" if on else "PrimaryButton", "plug", func() -> void:
		game.run({"type": "power", "host": hid, "on": not on}))
	sw.disabled = st.tripped or (not on and bool(h["broken"]))
	body.add_child(sw)
	# Clienti ospitati
	body.add_child(_section(Loc.t("host.clients")))
	var any := false
	for c in st.contracts:
		if str(c["host"]) != hid:
			continue
		any = true
		body.add_child(_contract_summary(c, m))
		_bottleneck_block(body, c, m)
	if not any:
		body.add_child(_para(Loc.t("host.no_clients"), 15))
		body.add_child(_btn(Loc.t("host.open_clients"), "", "clients", func() -> void: open_panel("clients")))
	# Profilo energetico
	body.add_child(_section(Loc.t("host.profile")))
	var seg := _hbox(4)
	body.add_child(seg)
	for p: String in ["normal", "eco"]:
		var b := Button.new()
		b.theme_type_variation = "SegmentButton"
		b.toggle_mode = true
		b.text = Loc.t("profile.%s" % p)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = px(44)
		b.add_theme_font_size_override("font_size", int(px(16)))
		b.set_pressed_no_signal(str(h["profile"]) == p)
		b.disabled = st.tripped
		var pp := p
		b.pressed.connect(func() -> void:
			if str(game.sim.state.host(hid)["profile"]) != pp:
				game.run({"type": "profile", "host": hid, "profile": pp})
			# La scelta mostrata è sempre quella reale, anche se il comando è stato rifiutato.
			b.set_pressed_no_signal(str(game.sim.state.host(hid)["profile"]) == pp))
		seg.add_child(b)
	var other := "eco" if str(h["profile"]) == "normal" else "normal"
	var pp2 := _profile_preview(hid, other)
	var dw: float = float(pp2["after"]["watts"]) - float(pp2["before"]["watts"])
	var cap_now: float = pp2["before"]["hosts"][hid]["cpu_cap"]
	var cap_after: float = pp2["after"]["hosts"][hid]["cpu_cap"]
	var q_text := _quality_change_text(pp2["before"], pp2["after"], hid)
	var key := "host.eco_preview" if other == "eco" else "host.normal_preview"
	var txt := Loc.t(key, {"w": Loc.num(absf(dw)), "c0": Loc.num(cap_now), "c1": Loc.num(cap_after), "q": q_text})
	if not on:
		txt += " " + Loc.t("host.preview_when_on")
	body.add_child(_para(txt, 15))
	var pv: Dictionary = game.sim.preview({"type": "profile", "host": hid, "profile": other})
	if str(pv.get("error", "")) == "err.overload":
		body.add_child(_status_line("warn", UiTheme.WARN, Loc.t("host.normal_over", {"w": Loc.num(float(pv["result"]["excess"]))})))
	# Risorse
	body.add_child(_section(Loc.t("host.resources")))
	for res: String in ["cpu", "ram", "disk"]:
		var gr := _gauge_row(Loc.t("res.%s" % res))
		body.add_child(gr["node"])
		var rr := res
		_live.append(func(mm: Dictionary) -> void:
			var hm: Dictionary = mm["hosts"][hid]
			var val: Label = gr["value"]
			var bar: MeterBar = gr["bar"]
			if rr == "cpu":
				val.text = Loc.t("res.cpu_val", {"u": Loc.num(hm["cpu_req"]), "c": Loc.num(hm["cpu_cap"])})
				bar.set_values(hm["cpu_req"], hm["cpu_cap"])
			elif rr == "ram":
				val.text = "%s / %s GB" % [Loc.num(hm["ram_used"]), Loc.num(hm["ram_total"])]
				bar.set_values(hm["ram_used"], hm["ram_total"])
			else:
				val.text = "%s / %s GB" % [Loc.num(hm["disk_used"]), Loc.num(hm["disk_total"])]
				bar.set_values(hm["disk_used"], hm["disk_total"]))
	# Guadagno della macchina
	body.add_child(_section(Loc.t("host.earnings")))
	var earn := _vbox(0)
	body.add_child(earn)
	var rev_l := _kv(Loc.t("host.revenue"), "")
	var en_l := _kv(Loc.t("host.energy"), "")
	earn.add_child(rev_l)
	earn.add_child(en_l)
	_live.append(func(mm: Dictionary) -> void:
		var rev := 0.0
		for c in game.sim.state.contracts:
			if str(c["host"]) == hid:
				rev += float(mm["contracts"][str(c["id"])]["revenue"])
		var en: float = float(mm["hosts"][hid]["watts"]) * game.sim.energy_rate()
		(rev_l.get_child(2) as Label).text = Loc.t("fmt.per_min", {"v": Loc.cr(rev)})
		(en_l.get_child(2) as Label).text = Loc.t("fmt.per_min", {"v": "−" + Loc.cr(en)}))
	if st.site != "camera":
		sites.host_extras(body, hid)
	if bool(h.get("starter", false)):
		body.add_child(_para(Loc.t("host.starter_note"), 14, UiTheme.MUTED))


## Anteprima del profilo calcolata su una copia con la macchina accesa (valori comparabili anche a PC spento).
func _profile_preview(hid: String, other: String) -> Dictionary:
	var copy := Simulation.new(game.content, game.sim.state.duplicate_state())
	copy.state.tripped = false
	copy.state.host(hid)["on"] = true
	var before := copy.compute()
	copy.state.host(hid)["profile"] = other
	var after := copy.compute()
	return {"before": before, "after": after}


func _quality_change_text(before: Dictionary, after: Dictionary, hid: String) -> String:
	var parts: PackedStringArray = []
	for c in game.sim.state.contracts:
		if str(c["host"]) != hid or str(c["state"]) != "active":
			continue
		var cid: String = str(c["id"])
		var q0: float = before["contracts"][cid]["quality"]
		var q1: float = after["contracts"][cid]["quality"]
		parts.append(Loc.t("host.q_change", {"n": game.offer_name(str(c["offer"])), "a": Loc.pct(q0), "b": Loc.pct(q1)}))
	if parts.is_empty():
		return Loc.t("host.q_none")
	return ", ".join(parts)


func _contract_summary(c: Dictionary, _m: Dictionary) -> Control:
	var cid: String = str(c["id"])
	var v := _vbox(0)
	var top := _kv(game.offer_name(str(c["offer"])), "")
	v.add_child(top)
	var info := _para("", 15)
	info.custom_minimum_size.y = px(30)
	info.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.add_child(info)
	_live.append(func(mm: Dictionary) -> void:
		if not mm["contracts"].has(cid):
			return
		var cm: Dictionary = mm["contracts"][cid]
		var q: float = cm["quality"]
		var q_l: Label = top.get_child(2)
		q_l.text = Loc.t("client.quality", {"q": Loc.pct(q)})
		q_l.add_theme_color_override("font_color", _quality_color(q))
		var bn: String = cm["bottleneck"]
		var bn_text := Loc.t("bottleneck.%s" % (bn if not bn.is_empty() else "none"))
		if game.sim.is_job(c):
			info.text = _job_progress(cid)
			return
		var cc: Dictionary = game.sim.state.contract(cid)
		if cc.has("mig"):
			info.text = Loc.t("client.moving", {"h": game.host_name(str(cc["mig"]["to"])), "s": int(cc["mig"]["left"])})
			return
		info.text = Loc.t("client.line", {"r": Loc.cr(float(cm["revenue"])), "b": bn_text}))
	return v


func _quality_color(q: float) -> Color:
	return UiTheme.TEXT if q >= 0.999 else (UiTheme.WARN if q > 0.0 else UiTheme.FAULT)


## Collo di bottiglia: confronta due soluzioni con anteprima su copia dello stato.
func _bottleneck_block(body: VBoxContainer, c: Dictionary, m: Dictionary) -> void:
	var cid: String = str(c["id"])
	var cm: Dictionary = m["contracts"][cid]
	var bn: String = cm["bottleneck"]
	if bn == "heat":
		var hot := int(m["hosts"][str(c["host"])]["zone"])
		var warn_box := _note_box()
		var wv := _vbox(8)
		warn_box.add_child(wv)
		wv.add_child(_title(Loc.t("fix.heat"), 17, UiTheme.WINE))
		wv.add_child(_btn(Loc.t("fix.heat_open", {"z": SitePanels.letter(hot)}), "WineOutline", "", func() -> void: game.select("zone%d" % hot)))
		body.add_child(warn_box)
		return
	if bn != "cpu" and bn != "net":
		return
	var st: GameState = game.sim.state
	var options: Array = []
	if bn == "net":
		if st.site != "camera":
			if game.sim.buy_block("net_level").is_empty():
				options.append({"cmd": {"type": "buy", "item": "net_level"}, "label": Loc.t("fix.net_level", {"n": Loc.num(game.sim.next_level_value("net_level")), "p": Loc.cr(game.sim.price_of("net_level"), 0)})})
		elif not st.upgrades.has("network_25"):
			options.append({"cmd": {"type": "buy", "item": "network_25"}, "label": Loc.t("fix.net_upgrade", {"p": Loc.cr(game.content.item_price("network_25"), 0)})})
		for o in st.contracts:
			if str(o["id"]) != cid and str(o["state"]) == "active" and not o.has("tier"):
				options.append({"cmd": {"type": "suspend", "contract": o["id"]}, "label": Loc.t("fix.suspend_other", {"n": game.offer_name(str(o["offer"]))})})
				break
	else:
		for h in ([st.host(game.sim.best_host(str(c["service"]), str(c["host"])))] if st.site != "camera" else st.hosts):
			if h.is_empty():
				continue
			if str(h["id"]) != str(c["host"]) and game.sim.fit_error(str(h["id"]), str(c["service"])).is_empty():
				options.append({"cmd": {"type": "move", "contract": cid, "host": h["id"]}, "label": Loc.t("fix.move", {"h": game.host_name(str(h["id"]))})})
				break
		for o in st.contracts:
			if str(o["id"]) != cid and str(o["host"]) == str(c["host"]) and str(o["state"]) == "active" and not o.has("tier"):
				options.append({"cmd": {"type": "suspend", "contract": o["id"]}, "label": Loc.t("fix.suspend_other", {"n": game.offer_name(str(o["offer"]))})})
				break
	if options.is_empty():
		return
	var box := _note_box()
	var v := _vbox(4)
	box.add_child(v)
	v.add_child(_title(Loc.t("fix.title", {"b": Loc.t("bottleneck.%s" % bn)}), 17, UiTheme.WINE))
	for opt in options.slice(0, 2):
		var pv: Dictionary = game.sim.preview(opt["cmd"])
		if pv.has("after"):
			var a: Dictionary = pv["after"]
			var dq: float = float(a["contracts"][cid]["quality"]) if a["contracts"].has(cid) else 0.0
			var cmd: Dictionary = opt["cmd"]
			v.add_child(_tick(str(opt["label"]), Loc.t("fix.diff", {"w0": Loc.num(m["watts"]), "w1": Loc.num(a["watts"]), "q0": Loc.pct(cm["quality"]), "q1": Loc.pct(dq), "m0": Loc.signed_cr(m["margin"]), "m1": Loc.signed_cr(a["margin"])}), true, func() -> void: game.run(cmd)))
		else:
			v.add_child(_tick(str(opt["label"]), Loc.t(str(pv.get("error", "err.invalid"))), false, Callable()))
	body.add_child(box)


## Rimedio da spuntare su un avviso rosa: si applica subito.
func _tick(title: String, detail: String, enabled: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = "TickButton"
	b.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	b.disabled = not enabled
	var fg := UiTheme.WINE if enabled else UiTheme.WINE_2
	var h := _hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_top = px(10)
	h.offset_bottom = -px(10)
	var ic := VIcon.make("tick_off", fg, px(24))
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(ic)
	var v := _vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := _title(title, 16, fg)
	t.add_theme_constant_override("line_spacing", 0)
	v.add_child(t)
	v.add_child(_para(detail, 15, UiTheme.WINE_2))
	h.add_child(v)
	b.add_child(h)
	# Il pulsante cresce con il testo quando va a capo.
	var fit := func() -> void: b.custom_minimum_size.y = maxf(px(44), v.get_combined_minimum_size().y + px(20))
	v.minimum_size_changed.connect(fit)
	v.resized.connect(fit)
	fit.call()
	if enabled:
		for sig: Signal in [b.mouse_entered, b.focus_entered]:
			sig.connect(func() -> void: ic.set_icon("tick_on", fg))
		for sig: Signal in [b.mouse_exited, b.focus_exited]:
			sig.connect(func() -> void: ic.set_icon("tick_on" if b.has_focus() else "tick_off", fg))
		b.pressed.connect(func() -> void:
			Sfx.play("click", -8.0)
			cb.call())
	return b


# ---------------------------------------------------------------- modem e presa


func _panel_modem(_m: Dictionary) -> void:
	_set_head("modem", Loc.t("modem.title"))
	var st: GameState = game.sim.state
	var body := panel_body
	body.add_child(_para(Loc.t("modem.desc"), 15))
	var gr := _gauge_row(Loc.t("modem.usage"), 12)
	body.add_child(gr["node"])
	var state_l := _para("", 15)
	body.add_child(state_l)
	_live.append(func(mm: Dictionary) -> void:
		(gr["value"] as Label).text = "%s / %s Mbps" % [Loc.num(mm["net_used"]), Loc.num(mm["net_cap"])]
		(gr["bar"] as MeterBar).set_values(mm["net_used"], mm["net_cap"])
		var sat := float(mm["fnet"]) < 0.999
		state_l.text = Loc.t("modem.saturated", {"q": Loc.pct(mm["fnet"])}) if sat else Loc.t("modem.ok")
		state_l.add_theme_color_override("font_color", UiTheme.WARN if sat else UiTheme.TEXT_2))
	var rows := _vbox(0)
	body.add_child(rows)
	for c in st.contracts:
		var svc: Dictionary = game.content.services[str(c["service"])]
		rows.add_child(_kv(game.offer_name(str(c["offer"])), "%s Mbps" % Loc.num(float(svc["net"])) if str(c["state"]) == "active" else Loc.t("client.suspended")))
	rows.add_child(_kv(Loc.t("modem.fee"), Loc.t("fmt.per_min", {"v": Loc.cr(float(game.content.economy["network_fee_cr_min"]) + float(game.content.site_rules["level_fee"]) * float(st.levels["net"]))})))
	_upgrade_offer(body, "network_25" if st.site == "camera" else "net_level", _m)


func _panel_outlet(m: Dictionary) -> void:
	var st: GameState = game.sim.state
	_set_head("plug", Loc.t("outlet.title" if st.site == "camera" else "outlet.title_panel"))
	var body := panel_body
	if st.tripped:
		body.add_child(_status_line("fault", UiTheme.FAULT, Loc.t("outlet.tripped", {"w": Loc.watts(st.trip_reading_w), "l": Loc.watts(st.power_limit_w)})))
	body.add_child(_para(Loc.t("outlet.desc" if st.site == "camera" else "outlet.desc_panel", {"l": Loc.watts(st.power_limit_w)}), 15))
	var gr := _gauge_row(Loc.t("outlet.reading"), 12)
	body.add_child(gr["node"])
	var spare := _para("", 15)
	body.add_child(spare)
	_live.append(func(mm: Dictionary) -> void:
		(gr["value"] as Label).text = "%s / %s" % [Loc.num(mm["watts"]), Loc.watts(mm["limit"])]
		(gr["bar"] as MeterBar).set_values(mm["watts"], mm["limit"])
		spare.text = Loc.t("outlet.spare", {"w": Loc.num(float(mm["limit"]) - float(mm["watts"]))}))
	body.add_child(_section(Loc.t("outlet.breakdown")))
	var rows := _vbox(0)
	body.add_child(rows)
	rows.add_child(_kv(Loc.t("outlet.base"), Loc.watts(float(SiteRules.site(game.content, st)["base_load_w"]))))
	if not st.cooling.is_empty():
		rows.add_child(_kv(Loc.t("outlet.cooling"), Loc.watts(float(m["cooling_watts"]))))
	for h in st.hosts:
		var hid: String = str(h["id"])
		var hm: Dictionary = m["hosts"][hid]
		rows.add_child(_kv("%s, %s" % [game.host_name(hid), Loc.t("profile.%s" % str(h["profile"]))], Loc.watts(hm["watts"]) if bool(hm["on"]) else Loc.t("host.off_short")))
	rows.add_child(_kv(Loc.t("outlet.cost"), Loc.t("fmt.per_min", {"v": Loc.cr(float(m["watts"]) * game.sim.energy_rate())})))
	if st.site != "camera":
		var ck := CheckButton.new()
		ck.text = Loc.t("outlet.protect")
		ck.add_theme_font_size_override("font_size", int(px(16)))
		ck.custom_minimum_size.y = px(44)
		ck.set_pressed_no_signal(st.protect)
		ck.toggled.connect(func(on: bool) -> void: game.run({"type": "protect", "value": on}))
		body.add_child(ck)
		body.add_child(_para(Loc.t("outlet.protect_note"), 14, UiTheme.MUTED))
	_upgrade_offer(body, "power_line" if st.site == "camera" else "power_level", m)


func _upgrade_offer(body: VBoxContainer, item: String, m: Dictionary) -> void:
	var st: GameState = game.sim.state
	if st.upgrades.has(item):
		body.add_child(_status_line("ok", UiTheme.ACTIVE, Loc.t("item.%s.owned" % item)))
		return
	body.add_child(_shop_item(item, m))


# ---------------------------------------------------------------- dispositivi


func _panel_devices(m: Dictionary) -> void:
	_set_head("room", Loc.t("nav.devices"))
	var st: GameState = game.sim.state
	var body := panel_body
	if st.site in ["hall","dc"]:
		body.add_child(_btn(Loc.t("ops.title"),"PrimaryButton","",func() -> void: open_panel("operations")))
	var list := _vbox(0)
	body.add_child(list)
	for i in (m["zones"] as Array).size():
		var zt: Dictionary = m["zones"][i]
		list.add_child(_device_button("room", Loc.t("zone.title", {"z": SitePanels.letter(i)}), Loc.t("devices.zone", {"t": sites.temp(float(zt["t"])), "e": sites.temp(float(zt["target"]))}), "zone%d" % i, ""))
	for r in st.racks:
		var rid := str(r["id"])
		list.add_child(_device_button("modem", Loc.t("rack.title", {"n": rid.substr(1)}), Loc.t("devices.rack", {"u": SiteRules.used_units(game.content, st, rid), "w": Loc.watts(st.hosts.reduce(func(a: float, h: Dictionary) -> float: return a + (float(m["hosts"][str(h["id"])]["watts"]) if str(h["rack"]) == rid else 0.0), 0.0))}), rid, ""))
	for h in st.hosts:
		if not str(h["rack"]).is_empty():
			continue
		var hid: String = str(h["id"])
		var hm: Dictionary = m["hosts"][hid]
		var txt := Loc.t("devices.host_on", {"w": Loc.watts(hm["watts"]), "load": Loc.pct(hm["load"])}) if bool(hm["on"]) else Loc.t("host.status_off")
		if not (h["work"] as Dictionary).is_empty():
			txt = Loc.t("host.status_work")
		elif bool(h["broken"]):
			txt = Loc.t("host.status_broken")
		elif bool(h["halt"]):
			txt = Loc.t("host.status_halt")
		elif bool(hm["throttled"]):
			txt = Loc.t("devices.hot", {"w": Loc.watts(hm["watts"])})
		list.add_child(_device_button("tower", game.host_name(hid), txt, "host", hid))
	list.add_child(_device_button("modem", Loc.t("modem.title"), "%s / %s Mbps" % [Loc.num(m["net_used"]), Loc.num(m["net_cap"])], "modem", ""))
	list.add_child(_device_button("plug", Loc.t("outlet.title" if st.site == "camera" else "outlet.title_panel"), "%s / %s" % [Loc.num(m["watts"]), Loc.watts(m["limit"])], "outlet", ""))
	var free := SiteRules.free_cells(game.content, st).size()
	if free > 0:
		body.add_child(_para(Loc.t("devices.free_slot") if st.site == "camera" else Loc.t("devices.free_many", {"n": free}), 15))
	body.add_child(_btn(Loc.t("devices.center"), "", "center", func() -> void: game.room.rig.center_room()))
	body.add_child(_para(Loc.t("devices.controls"), 14, UiTheme.MUTED))


func _device_button(icon_name: String, title: String, sub: String, kind: String, arg: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = "FlatButton"
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size.y = px(68)
	var normal := UiTheme.button_box(s, Color.TRANSPARENT)
	normal.set_corner_radius_all(0)
	normal.border_color = UiTheme.RULE
	normal.border_width_bottom = int(maxf(1.0, round(s)))
	b.add_theme_stylebox_override("normal", normal)
	var h := _hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = px(4)
	h.offset_right = -px(8)
	h.add_child(VIcon.make(icon_name, UiTheme.TEXT, px(26)))
	var v := _vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_lbl(title, 17, UiTheme.TEXT, 700))
	v.add_child(_lbl(sub, 15, UiTheme.TEXT_2, 400, true))
	h.add_child(v)
	b.add_child(h)
	_press_feedback(b)
	b.pressed.connect(func() -> void: game.select(arg if kind == "host" else kind))
	return b


# ---------------------------------------------------------------- clienti


func _panel_clients(m: Dictionary) -> void:
	_set_head("clients", Loc.t("nav.clients"))
	var st: GameState = game.sim.state
	var grid := GridContainer.new()
	grid.columns = 2 if _panel_width() >= px(560) else 1
	grid.add_theme_constant_override("h_separation", int(px(16)))
	grid.add_theme_constant_override("v_separation", int(px(16)))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.add_child(grid)
	if st.board_next < 0:
		for c in st.contracts:
			grid.add_child(_contract_card(c, m))
		for o in game.sim.visible_offers():
			grid.add_child(_offer_card(o, m))
		return
	if _clients_tab.is_empty():
		_clients_tab = "active" if not st.contracts.is_empty() else "board"
	var head := _clients_head()
	panel_body.add_child(head)
	panel_body.move_child(head, grid.get_index())
	match _clients_tab:
		"active":
			var all: Array = game.sim.clients()
			if all.size() > CLIENTS_PAGE:
				# Con molti clienti si parte da chi ha bisogno di te.
				var bad := func(c: Dictionary) -> bool: return game.sim.members(c).any(func(x: Dictionary) -> bool: return float(m["contracts"][str(x["id"])]["quality"]) < 0.999)
				all = all.filter(bad) + all.filter(func(c: Dictionary) -> bool: return not bad.call(c))
			for c: Dictionary in all.slice(0, _clients_shown):
				grid.add_child(_contract_card(c, m))
			if all.size() > _clients_shown:
				var more := _btn(Loc.t("clients.more", {"n": all.size() - _clients_shown}), "PrimaryButton", "", func() -> void:
					_clients_shown += CLIENTS_PAGE
					refresh_panel.call_deferred(true))
				panel_body.add_child(more)
			if st.contracts.is_empty():
				panel_body.add_child(_note_sheet(Loc.t("clients.none_active")))
		"board":
			var offers: Array = []
			offers.append_array(st.board)
			offers.append_array(game.sim.visible_offers())
			_offer_tabs(offers, m)
			_board_footer(st)
		"deadlines":
			_deadlines(panel_body)
	grid.visible = grid.get_child_count() > 0


func _note_sheet(text: String) -> Control:
	var sh := _sheet()
	(sh[1] as VBoxContainer).add_child(_para(text, 16, UiTheme.TEXT))
	return sh[0]


## Le tre viste di Clienti, con la reputazione che decide quali contratti arrivano.
func _clients_head() -> Control:
	var st: GameState = game.sim.state
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.paper(s, UiTheme.PAPER, 12.0))
	var v := _vbox(10)
	p.add_child(v)
	var seg := _hbox(4)
	v.add_child(seg)
	var counts := {"active": game.sim.clients().size(), "board": st.board.size() + game.sim.visible_offers().size(), "deadlines": -1}
	for k: String in ["active", "board", "deadlines"]:
		var b := Button.new()
		b.theme_type_variation = "SegmentButton"
		b.toggle_mode = true
		b.set_meta("view", k)
		b.text = Loc.t("clients.tab_%s" % k) + ("" if int(counts[k]) < 0 else " (%d)" % int(counts[k]))
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = px(44)
		b.set_pressed_no_signal(k == _clients_tab)
		b.pressed.connect(func() -> void: show_clients.call_deferred(k))
		seg.add_child(b)
	return p


func _board_footer(st: GameState) -> void:
	var sh := _sheet()
	panel_body.add_child(sh[0])
	var v: VBoxContainer = sh[1]
	var gate := float(game.content.board["tiers"]["premium"]["reputation"])
	v.add_child(_para(Loc.t("board.rep_low", {"r": Loc.num(st.reputation), "g": Loc.num(gate)}) if st.reputation < gate else Loc.t("board.rep_high", {"r": Loc.num(st.reputation)}), 15))
	var price: float = game.sim.price_of("ad")
	var ad := _btn(Loc.t("board.ad", {"p": Loc.cr(price, 0)}), "", "", func() -> void: game.run({"type": "buy", "item": "ad"}))
	ad.tooltip_text = Loc.t("item.ad.desc")
	ad.disabled = st.balance + Simulation.EPS < price
	v.add_child(ad)
	if ad.disabled:
		v.add_child(_para(Loc.t("pick.funds")))


func show_clients(tab: String) -> void:
	_clients_tab = tab
	open_panel("clients")


## Tutte le scadenze sulla stessa riga del tempo.
func _deadlines(body: VBoxContainer) -> void:
	var sh := _sheet()
	var v: VBoxContainer = sh[1]
	body.add_child(sh[0])
	var sim: Simulation = game.sim
	if not sim.state.contracts.any(func(c: Dictionary) -> bool: return c.has("tier")):
		v.add_child(_para(Loc.t("time.empty"), 16, UiTheme.TEXT))
		return
	var tl := ContractTimeline.new()
	tl.ui_scale = s
	v.add_child(tl)
	v.add_child(_gap(8))
	v.add_child(_para(Loc.t("time.legend"), 15))
	_live.append(func(_m: Dictionary) -> void: _fill_timeline(tl))


func _fill_timeline(tl: ContractTimeline) -> void:
	var sim: Simulation = game.sim
	var now := sim.state.tick
	var day := sim.day_len()
	var rows: Array = []
	var span := float(day)
	for c in sim.clients():
		if not c.has("tier"):
			continue
		var row := {"name": game.offer_name(str(c["offer"])), "renew": false, "warn": false, "checks": [], "peaks": []}
		if sim.is_job(c):
			row["end"] = float(_job_left(c))
			row["note"] = Loc.t("time.deliver", {"t": Loc.duration(float(row["end"]))})
			row["warn"] = float(row["end"]) <= 60.0
		else:
			var ss := sim.sla_status(c)
			var ends := int(ss["ends_in"])
			var renew := bool(c["renew"])
			row["end"] = float(ends)
			row["renew"] = renew
			row["note"] = Loc.t("time.renews" if renew else "time.ends", {"t": Loc.duration(float(ends))})
			row["warn"] = not renew and ends <= 120
			var at := int(ss["block_left"])
			while at <= ends:
				(row["checks"] as Array).append(float(at))
				at += day
			var pk := sim.next_peak(c, now)
			if not pk.is_empty():
				var start := int(pk["start"]) - now
				while start < ends or (renew and start < day * 2):
					(row["peaks"] as Array).append({"start": start, "duration": pk["duration"]})
					start += day
		span = maxf(span, float(row["end"]))
		rows.append(row)
	for row: Dictionary in rows:
		row["peaks"] = (row["peaks"] as Array).filter(func(p: Dictionary) -> bool: return float(p["start"]) < span)
	var days: Array = []
	var next := day - now % day
	while float(next) < span:
		days.append({"at": next, "label": Loc.t("time.day", {"d": (now + next) / day + 1})})
		next += day
	tl.set_data(rows, days, span)


func _job_left(c: Dictionary) -> int:
	return int(c["signed_tick"]) + int(game.content.services[str(c["service"])]["job"]["deadline"]) - int(game.sim.state.tick)


func _job_progress(cid: String) -> String:
	var c: Dictionary = game.sim.state.contract(cid)
	if c.is_empty():
		return ""
	return Loc.t("job.units_val", {"u": Loc.num(float(c["units"])), "t": Loc.num(float(game.content.services[str(c["service"])]["job"]["units"]))})


func _peak_text(service: String, start_in: int, running: bool) -> String:
	return Loc.t("peak.%s" % (service + ("_now" if running else "")), {"t": Loc.duration(float(start_in))})


func _required_text(v: float) -> String:
	return Loc.num(v * 100.0, 1 if v > 0.99 else 0) + "%"


func _set_row(row: HBoxContainer, value: String, color: Color = UiTheme.TEXT) -> void:
	var l: Label = row.get_child(2)
	l.text = value
	l.add_theme_color_override("font_color", color)


## Contratto della bacheca in corso: qualità richiesta, maturata, fermo concesso e scadenza.
func _sla_card(c: Dictionary) -> Control:
	var cid: String = str(c["id"])
	var hid: String = str(c["host"])
	var active := str(c["state"]) == "active"
	var sim: Simulation = game.sim
	var job := sim.is_job(c)
	var sh := _sheet()
	var v: VBoxContainer = sh[1]
	var pack := sim.count_of(c)
	v.add_child(_lbl((Loc.t("tier.%s" % str(c["tier"])) if pack == 1 else Loc.t("pack.caption", {"n": pack})) if active else Loc.t("client.paused"), 15, UiTheme.TEXT_2 if active else UiTheme.WARN))
	v.add_child(_title(game.offer_name(str(c["offer"])), 24))
	v.add_child(_gap(10))
	var m_row := _kv(Loc.t("client.machine"), game.host_name(hid))
	v.add_child(m_row)
	if pack > 1:
		var used := {}
		for x in sim.members(c):
			used[str(x["host"])] = true
		_set_row(m_row, Loc.t("pack.machines", {"n": used.size()}) if used.size() > 1 else game.host_name(hid))
	var q_row := _kv(Loc.t("job.speed") if job else Loc.t("sla.now"), "")
	v.add_child(q_row)
	if not job:
		v.add_child(_kv(Loc.t("sla.required"), _required_text(float(c["required"]))))
	var r1 := _kv(Loc.t("job.units") if job else Loc.t("sla.earned"), "")
	var r2 := _kv(Loc.t("job.eta") if job else Loc.t("sla.downtime"), "")
	var r3 := _kv(Loc.t("job.deadline") if job else Loc.t("sla.ends"), "")
	for r: Control in [r1, r2, r3]:
		v.add_child(r)
	var am := _amount("", Loc.t("job.unit") if job else Loc.t("client.revenue_unit"))
	v.add_child(am["node"])
	var warn := _status_line("warn", UiTheme.WARN, "")
	v.add_child(_gap(6))
	v.add_child(warn)
	_live.append(func(mm: Dictionary) -> void:
		var cc: Dictionary = game.sim.state.contract(cid)
		if cc.is_empty() or not mm["contracts"].has(cid):
			return
		var cm: Dictionary = mm["contracts"][cid]
		var q: float = cm["quality"]
		var bn: String = cm["bottleneck"]
		var revenue := float(cm["revenue"])
		if pack > 1:
			# Un pacchetto mostra la media delle sue istanze e il vincolo della peggiore.
			var worst := 2.0
			q = 0.0
			revenue = 0.0
			for x in game.sim.members(cc):
				var xm: Dictionary = mm["contracts"][str(x["id"])]
				q += float(xm["quality"]) / float(pack)
				revenue += float(xm["revenue"])
				if float(xm["quality"]) < worst:
					worst = float(xm["quality"])
					bn = str(xm["bottleneck"])
		_set_row(q_row, Loc.pct(q) if bn.is_empty() or bn == "suspended" else "%s (%s)" % [Loc.pct(q), Loc.t("limit.%s" % bn)], _quality_color(q))
		var note := ""
		if job:
			var left := _job_left(cc)
			var eta: int = game.sim.job_eta(cc, q)
			var late := eta < 0 or eta > left
			_set_row(r1, _job_progress(cid))
			_set_row(r2, Loc.duration(float(eta)) if eta >= 0 else "—", UiTheme.FAULT if late else UiTheme.TEXT)
			_set_row(r3, Loc.duration(float(left)))
			(am["value"] as Label).text = Loc.num(float(cc["pay"]), 0)
			if late:
				note = Loc.t("job.late")
		else:
			var ss: Dictionary = game.sim.sla_status(cc)
			var lost := bool(ss["lost"])
			_set_row(r1, Loc.num(floorf(float(ss["quality"]) * 1000.0 + 0.0001) / 10.0, 1) + "%", UiTheme.FAULT if lost else UiTheme.TEXT)
			_set_row(r2, Loc.t("sla.lost") if lost else Loc.duration(float(ss["downtime"])), UiTheme.FAULT if lost else UiTheme.TEXT)
			_set_row(r3, Loc.duration(float(ss["ends_in"])))
			(am["value"] as Label).text = Loc.num(revenue, 2)
			var pk: Dictionary = game.sim.next_peak(cc, game.sim.state.tick)
			if lost:
				note = Loc.t("sla.lost_note", {"p": Loc.cr(float(ss["penalty"]))})
			elif int(cc["fails"]) > 0:
				note = Loc.t("sla.last_chance")
			elif not pk.is_empty():
				var in_s := int(pk["start"]) - int(game.sim.state.tick)
				if in_s < int(ss["ends_in"]):
					note = _peak_text(str(cc["service"]), maxi(in_s, 0), in_s <= 0)
		if cc.has("mig"):
			note = Loc.t("client.moving", {"h": game.host_name(str(cc["mig"]["to"])), "s": int(cc["mig"]["left"])})
		warn.visible = not note.is_empty()
		(warn.get_child(1) as Label).text = note)
	v.add_child(SignLine.new().setup(s, Loc.t("offer.signature"), Loc.t("sign.hand"), true))
	v.add_child(_gap(14))
	var row := _vbox(8)
	v.add_child(row)
	if not job:
		var ck := CheckButton.new()
		ck.text = Loc.t("sla.renew")
		ck.add_theme_font_size_override("font_size", int(px(16)))
		ck.set_pressed_no_signal(bool(c["renew"]))
		ck.custom_minimum_size.y = px(44)
		ck.toggled.connect(func(on: bool) -> void:
			Sfx.play("click", -8.0)
			game.run({"type": "renew", "contract": cid, "value": on}))
		row.add_child(ck)
	if active:
		row.add_child(_btn(Loc.t("client.suspend"), "", "", func() -> void: game.run({"type": "suspend", "contract": cid})))
	else:
		row.add_child(_btn(Loc.t("client.resume"), "PrimaryButton", "", func() -> void: game.run({"type": "resume", "contract": cid})))
	if pack == 1:
		_move_controls(row, c)
	row.add_child(_btn(Loc.t("client.close"), "DangerButton", "", func() -> void: show_close_confirm(cid)))
	return sh[0]


func _sheet() -> Array:
	var p := PanelContainer.new()
	var sb := UiTheme.paper(s, UiTheme.PAPER, 22.0)
	sb.shadow_size = int(px(8))
	sb.shadow_offset = Vector2(0, px(3))
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_FILL
	var v := _vbox(0)
	p.add_child(v)
	return [p, v]


func _amount(value: String, unit: String) -> Dictionary:
	var h := _hbox(6)
	h.custom_minimum_size.y = px(58)
	var big := _lbl(value, 34, UiTheme.TEXT, 700, true)
	big.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(big)
	var u := _para(unit, 15)
	u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(u)
	return {"node": h, "value": big}


## Margine minimo dentro le aree a scorrimento, così il bordo di focus non viene tagliato.
func _padded(c: Control) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.mouse_filter = Control.MOUSE_FILTER_PASS
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, int(px(5)))
	mc.add_child(c)
	return mc


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = px(h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _contract_card(c: Dictionary, _m: Dictionary) -> Control:
	if c.has("tier"):
		return _sla_card(c)
	var cid: String = str(c["id"])
	var hid: String = str(c["host"])
	var active := str(c["state"]) == "active"
	var sh := _sheet()
	var v: VBoxContainer = sh[1]
	v.add_child(_lbl(Loc.t("client.running") if active else Loc.t("client.paused"), 15, UiTheme.TEXT_2 if active else UiTheme.WARN))
	v.add_child(_title(game.offer_name(str(c["offer"])), 24))
	v.add_child(_gap(10))
	v.add_child(_kv(Loc.t("client.machine"), game.host_name(hid)))
	var q_row := _kv(Loc.t("client.quality_row"), "")
	var b_row := _kv(Loc.t("client.limit_row"), "")
	v.add_child(q_row)
	v.add_child(b_row)
	var am := _amount("", Loc.t("client.revenue_unit"))
	v.add_child(am["node"])
	_live.append(func(mm: Dictionary) -> void:
		if not mm["contracts"].has(cid):
			return
		var cm: Dictionary = mm["contracts"][cid]
		var q: float = cm["quality"]
		(q_row.get_child(2) as Label).text = Loc.pct(q)
		(q_row.get_child(2) as Label).add_theme_color_override("font_color", _quality_color(q))
		var bn: String = cm["bottleneck"]
		(b_row.get_child(2) as Label).text = Loc.t("limit.%s" % (bn if not bn.is_empty() else "none"))
		(am["value"] as Label).text = Loc.num(float(cm["revenue"]), 2))
	v.add_child(SignLine.new().setup(s, Loc.t("offer.signature"), Loc.t("sign.hand"), true))
	v.add_child(_gap(14))
	var row := _vbox(8)
	v.add_child(row)
	if active:
		row.add_child(_btn(Loc.t("client.suspend"), "", "", func() -> void: game.run({"type": "suspend", "contract": cid})))
	else:
		row.add_child(_btn(Loc.t("client.resume"), "PrimaryButton", "", func() -> void: game.run({"type": "resume", "contract": cid})))
	_move_controls(row, c)
	if str(c["service"]) == "radio":
		for o in game.sim.visible_offers():
			if str(o["service"]) == "forum":
				var oid: String = str(o["id"])
				row.add_child(_btn(Loc.t("client.replace_forum"), "", "", func() -> void: game.run({"type": "replace", "contract": cid, "offer": oid})))
				break
	row.add_child(_btn(Loc.t("client.close"), "DangerButton", "", func() -> void: show_close_confirm(cid)))
	return sh[0]


## Spostamento: un pulsante con due PC, due frecce e un pulsante quando le macchine sono molte.
func _move_controls(row: VBoxContainer, c: Dictionary) -> void:
	if game.sim.state.ops.continuity > 0 and not c.has("mig") and not game.sim.is_job(c):
		var cmd := {"type":"ops","action":"replica","contract":c.id}
		if game.sim.state.ops.regional and game.sim.state.ops.continuity >= 2 and not game.sim.is_remote(game.sim.state,c.host):
			sites.action(row,Loc.t("reg.send"),{"type":"ops","action":"geo","contract":c.id})
		if c.has("standby"):
			row.add_child(_para(Loc.t("rep.backup",{"h":game.host_name(c.standby)})))
			sites.action(row,Loc.t("rep.swap"),{"type":"move","contract":c.id,"host":c.standby})
			if c.get("tier","") != "critical":
				sites.action(row,Loc.t("rep.remove"),cmd.merged({"remove":true}))
		else:
			sites.action(row,Loc.t("rep.reserve"),cmd)
	var sim: Simulation = game.sim
	var cid := str(c["id"])
	var hid := str(c["host"])
	if c.has("mig") or sim.state.hosts.size() < 2:
		return
	var to := str(_move_to.get(cid, ""))
	if to.is_empty() or to == hid or sim.state.host(to).is_empty():
		to = sim.best_host(str(c["service"]), hid)
	if to.is_empty():
		for h in sim.state.hosts:
			if str(h["id"]) != hid:
				to = str(h["id"])
				break
	if sim.state.hosts.size() > 2:
		row.add_child(sites.host_picker(to, hid, func(id: String) -> void:
			_move_to[cid] = id
			refresh_panel.call_deferred(true)))
	row.add_child(_btn(Loc.t("client.move", {"h": game.host_name(to)}), "", "", func() -> void: game.run({"type": "move", "contract": cid, "host": to})))


## La macchina proposta per prima: quella che rende di più senza far scattare il contatore.
func _suggested_host(oid: String) -> String:
	var best := ""
	if game.sim.state.site != "camera":
		best = game.sim.best_host(str(game.sim.find_offer(oid)["service"]))
		return best if not best.is_empty() else str(game.sim.state.hosts[0]["id"])
	var best_score := -INF
	for h in game.sim.state.hosts:
		var hid: String = str(h["id"])
		var pv: Dictionary = game.sim.preview({"type": "sign", "offer": oid, "host": hid})
		var score := -1.0e6
		if pv.has("after"):
			score = float(pv["after"]["margin"]) - (1.0e5 if float(pv["after"]["peak_watts"]) > float(pv["after"]["limit"]) + 0.001 else 0.0) - (0.0 if bool(h["on"]) else 1.0e3)
		if score > best_score:
			best_score = score
			best = hid
	return best


func _offer_tabs(offers: Array, m: Dictionary) -> void:
	if offers.is_empty():
		panel_body.add_child(_note_sheet(Loc.t("pick.empty")))
		return
	var current: Dictionary = offers[0]
	for o in offers:
		if o.id == _board_pick:
			current = o
	if current.id != _board_pick:
		_board_pick = current.id
		_host_page = 0
	var tabs := HFlowContainer.new()
	panel_body.add_child(tabs)
	for o in offers:
		var oid := str(o.id)
		var tab := _btn(game.offer_name(oid), "PrimaryButton" if oid == _board_pick else "SegmentButton")
		tab.set_meta("offer_id", oid)
		tab.pressed.connect(func() -> void:
			if not _signing:
				_board_pick = oid
				_host_page = 0
				refresh_panel.call_deferred(true))
		tabs.add_child(tab)
	panel_body.add_child(_offer_card(current, m))


func _face(color: String) -> Texture2D:
	var key := color + str(s)
	if not _faces.has(key):
		_faces[key] = UiTheme._svg(s, """<g stroke="#322255" stroke-width="2" stroke-linejoin="round">
		<path fill="%s" d="M5 10L32 4L49 10V42L22 50L5 43Z"/>
		<path fill="#fffaf0" d="M5 10L22 15V50L5 43Z"/>
		<path fill="#322255" d="M26 19L45 14V30L26 35Z"/>
		<path stroke="#fffaf0" stroke-linecap="round" fill="none" d="M30 24v2M41 21v2M34 28q2 2 4-1"/>
		<path d="M27 41l10-3M10 19l7 2M10 24l7 2"/><circle fill="#acf1c8" cx="43" cy="37" r="2.6"/></g>""" % color, 54)
	return _faces[key]


func _machine_cards(v: VBoxContainer, o: Dictionary, m: Dictionary, hid: String, best: String) -> void:
	var oid := str(o.id)
	var hosts: Array = []
	var blocked: Array = []
	for host in game.sim.state.hosts:
		if game.sim.fit_error(host.id, o.service).is_empty() and m.hosts[host.id].on:
			hosts.append(host)
		else:
			blocked.append(host)
	hosts.append_array(blocked)
	for i in hosts.size():
		if hosts[i].id == best:
			hosts.push_front(hosts.pop_at(i))
			break
	var cols := 3 if _panel_width() >= px(630) else 2
	if game.sim.state.board_next < 0 and _panel_width() >= px(560):
		cols = 2 if _panel_width() >= px(720) else 1
	var pages := ceili(float(hosts.size()) / cols)
	_host_page = clampi(_host_page, 0, pages - 1)
	if pages > 1:
		v.add_child(_para(Loc.t("pick.pages", {"n":hosts.size(), "h":game.host_name(hid)})))
		var nav_row := HFlowContainer.new()
		v.add_child(nav_row)
		for p in pages:
			var page := _btn(str(p + 1), "PrimaryButton" if p == _host_page else "SegmentButton")
			page.set_meta("host_page", p)
			page.pressed.connect(func() -> void:
				_host_page = p
				refresh_panel.call_deferred(true))
			nav_row.add_child(page)
		v.add_child(_gap(6))
	var row := _hbox(8)
	v.add_child(row)
	for i in range(cols * _host_page, mini(hosts.size(), cols * (_host_page + 1))):
		var h: Dictionary = hosts[i]
		var id := str(h.id)
		var hm: Dictionary = m.hosts[id]
		var err: String = game.sim.fit_error(id, str(o.service))
		var chosen := hid == id
		var b := _btn("")
		b.set_meta("host_id", id)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon = _face(["#b79afa", "#8ce1c3", "#ffcb81"][i % 3] if err.is_empty() else "#efabb9")
		var title: String = game.host_name(id)
		var status := Loc.t("pick.selected" if chosen else "pick.ready")
		if not err.is_empty():
			status = Loc.t("pick.ram" if err == "err.ram" else "pick.disk")
		elif not hm.on:
			status = Loc.t("pick.off")
		elif id == best and float(hm.cpu_cap) - float(hm.cpu_peak) >= float(game.content.services[o.service].cpu):
			status = Loc.t("pick.best")
		b.text = title + "\n" + status + "\n" + Loc.t("pick.free", {"c":Loc.num(maxf(0, hm.cpu_cap - hm.cpu_req)), "r":Loc.num(maxf(0, hm.ram_total - hm.ram_used))})
		var place := sites.place_text(h)
		if not place.is_empty():
			b.text += "\n" + place
		b.disabled = not err.is_empty()
		b.add_theme_font_size_override("font_size", int(px(15)))
		b.add_theme_font_override("font", UiTheme.font(700))
		b.add_theme_color_override("font_color", UiTheme.ACCENT if chosen else Color("#146547"))
		b.add_theme_color_override("font_disabled_color", UiTheme.FAULT)
		for state_name in ["normal", "hover", "pressed", "disabled"]:
			var bg := UiTheme.PINK if b.disabled else (UiTheme.TAB if state_name != "normal" else (UiTheme.WASH if chosen else UiTheme.PAPER))
			var box := UiTheme.button_box(s, bg, UiTheme.ACCENT if chosen else UiTheme.RULE, 3 if chosen else 1)
			box.set_content_margin_all(px(6))
			b.add_theme_stylebox_override(state_name, box)
		b.pressed.connect(func() -> void:
			if not _signing:
				_offer_host[oid] = id
				refresh_panel.call_deferred(true))
		row.add_child(b)
	v.add_child(_gap(8))


func _offer_card(o: Dictionary, m: Dictionary) -> Control:
	var oid: String = str(o["id"])
	var st: GameState = game.sim.state
	var svc: Dictionary = game.content.services[str(o["service"])]
	var best := _suggested_host(oid)
	var hid: String = str(_offer_host.get(oid, ""))
	if st.host(hid).is_empty():
		hid = best
	var model: Dictionary = game.content.machines[str(st.host(hid)["model"])]
	var sh := _sheet()
	var v: VBoxContainer = sh[1]
	var posted := o.has("tier")
	var job := posted and str(o["tier"]) == "job"
	var pack: int = game.sim.count_of(o)
	var cap := Loc.t("tier.%s" % str(o["tier"])) if posted else Loc.t("offer.caption")
	if pack > 1:
		cap = Loc.t("pack.caption", {"n": pack})
	elif bool(o.get("rush", false)):
		cap = Loc.t("job.rush")
	v.add_child(_lbl(cap, 15, UiTheme.TEXT_2))
	v.add_child(_title(Loc.t("pick.who", {"n":game.offer_name(oid)}) if pack == 1 else game.offer_name(oid), 24))
	v.add_child(_gap(4))
	v.add_child(_para(Loc.t("svc.%s.desc" % str(o["service"])) if posted else Loc.t("offer.%s.desc" % oid), 15))
	v.add_child(_gap(10))
	if pack > 1:
		v.add_child(_para(Loc.t("pack.spread", {"s": Loc.t("pack.%s" % str(o["service"]))}), 15))
	else:
		_machine_cards(v, o, m, hid, best)
	v.add_child(_kv(Loc.t("offer.cpu"), Loc.t("offer.cpu_val", {"n": Loc.num(svc["cpu"]), "t": int(model["cpu"])}) if pack == 1 else Loc.t("pack.cpu", {"n": Loc.num(float(svc["cpu"]) * pack)})))
	v.add_child(_kv(Loc.t("offer.memory"), Loc.t("offer.memory_val", {"r": Loc.num(float(svc["ram"]) * pack), "d": Loc.num(float(svc["disk"]) * pack)})))
	var pv: Dictionary = game.sim.preview({"type": "sign", "offer": oid, "host": hid})
	if not pv.has("after"):
		v.add_child(_gap(10))
		v.add_child(_status_line("fault", UiTheme.FAULT, Loc.t(str(pv.get("error", "err.invalid")))))
		if posted:
			_offer_expiry(v, o)
		return sh[0]
	var a: Dictionary = pv["after"]
	if o.get("tier","") == "critical" and pv.has("state_after"):
		var signed: Dictionary = pv.state_after.contracts.back()
		v.add_child(_para(Loc.t("rep.backup",{"h":game.host_name(signed.standby)})))
	var over := bool(a["overload"])
	if pack == 1:
		var after: Dictionary = a.hosts[hid]
		var note := PanelContainer.new()
		var box := UiTheme.button_box(s, Color("#FFE5A7"))
		note.add_theme_stylebox_override("panel", box)
		note.add_child(_para(Loc.t("pick.after", {"h":game.host_name(hid), "c":Loc.num(maxf(0, after.cpu_cap - after.cpu_req)), "r":Loc.num(after.ram_total - after.ram_used), "d":Loc.signed_cr(a.margin - m.margin)}), 16, UiTheme.INK))
		v.add_child(note)
	v.add_child(_kv(Loc.t("hud.power"), "%s / %s" % [Loc.num(a["watts"]), Loc.watts(a["limit"])], UiTheme.FAULT if over else UiTheme.TEXT))
	v.add_child(_kv(Loc.t("hud.network"), "%s / %s Mbps" % [Loc.num(a["net_used"]), Loc.num(a["net_cap"])], UiTheme.WARN if float(a["net_used"]) > float(a["net_cap"]) + 0.001 else UiTheme.TEXT))
	var goal := float(game.content.economy["goal_balance"])
	if st.objective_stage <= Simulation.STAGE_GOAL and st.balance < goal:
		var eta: float = game.sim.eta_to(goal, a)
		if eta > 0.0:
			v.add_child(_kv(Loc.t("offer.eta", {"v": Loc.cr(goal, 0)}), Loc.duration(eta)))
	var cid := "c%d" % st.next_id
	if job:
		var q_new := float(a["contracts"][cid]["quality"]) if a["contracts"].has(cid) else 0.0
		var deadline := int(svc["job"]["deadline"])
		var eta_job: int = game.sim.job_eta({"service": o["service"], "units": 0.0}, q_new)
		v.add_child(_kv(Loc.t("job.eta"), Loc.duration(float(eta_job)) if eta_job >= 0 else "—", UiTheme.TEXT if eta_job >= 0 and eta_job <= deadline else UiTheme.FAULT))
		v.add_child(_kv(Loc.t("job.limit"), Loc.duration(float(deadline))))
	elif posted:
		v.add_child(_kv(Loc.t("sla.required"), _required_text(float(o["required"]))))
		v.add_child(_kv(Loc.t("sla.penalty"), Loc.cr(game.sim.penalty_of(o))))
	if posted:
		var daily: bool = st.ops.operations >= 1
		var f: Dictionary = game.sim.forecast({"type": "sign", "offer": oid, "host": hid},game.sim.day_len() if daily else 60)
		if bool(f["ok"]):
			v.add_child(_kv(Loc.t("offer.in_day" if daily else "offer.in_60"), Loc.signed_cr(float(f["delta"]))))
	if job:
		v.add_child(_amount(Loc.num(float(o["pay"]), 0), Loc.t("job.unit"))["node"])
	else:
		v.add_child(_amount(Loc.num(float(a["margin"]), 2), Loc.t("offer.unit_total" if not st.contracts.is_empty() else "offer.unit"))["node"])
	if posted and svc.has("peak"):
		var pk: Dictionary = game.sim.next_peak({"tier": o["tier"], "service": o["service"], "signed_tick": st.tick}, st.tick)
		if not pk.is_empty():
			var pl := _status_line("info", UiTheme.TEXT_2, "")
			v.add_child(_gap(6))
			v.add_child(pl)
			_live.append(func(_mm: Dictionary) -> void:
				(pl.get_child(1) as Label).text = _peak_text(str(o["service"]), maxi(0, int(pk["start"]) - int(game.sim.state.tick)), false))
	if over:
		v.add_child(_gap(6))
		v.add_child(_status_line("warn", UiTheme.FAULT, Loc.t("offer.over", {"w": Loc.num(float(a["excess"]))})))
	elif float(a["peak_watts"]) > float(a["limit"]) + 0.001:
		v.add_child(_gap(6))
		v.add_child(_status_line("warn", UiTheme.FAULT, Loc.t("offer.over_peak", {"w": Loc.num(float(a["peak_watts"]) - float(a["limit"]))})))
	elif not bool(a["hosts"][hid]["on"]):
		v.add_child(_gap(6))
		v.add_child(_status_line("info", UiTheme.WARN, Loc.t("offer.host_off")))
	elif a["contracts"].has(cid) and str(a["contracts"][cid]["bottleneck"]) == "heat":
		v.add_child(_gap(6))
		v.add_child(_status_line("warn", UiTheme.WARN, Loc.t("offer.hot")))
	elif a["contracts"].has(cid) and float(a["contracts"][cid]["quality"]) < 0.999:
		v.add_child(_gap(6))
		v.add_child(_status_line("warn", UiTheme.WARN, Loc.t("offer.limited", {"q": Loc.pct(float(a["contracts"][cid]["quality"])), "b": Loc.t("bottleneck.%s" % str(a["contracts"][cid]["bottleneck"]))})))
	var push := _gap(0)
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(push)
	var line := SignLine.new().setup(s, Loc.t("offer.signature"), Loc.t("sign.hand"), false)
	line.text = Loc.t("offer.sign_on", {"h": game.host_name(hid)}) if pack == 1 else Loc.t("pick.pack")
	line.theme_type_variation = "PrimaryButton"
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.y = px(48)
	line.pressed.connect(func() -> void: _sign(line, {"type": "sign", "offer": oid, "host": hid}))
	v.add_child(line)
	v.add_child(_gap(8))
	var terms := Loc.t("clients.terms")
	if job:
		terms = Loc.t("job.terms")
	elif posted:
		terms = Loc.t("sla.terms", {"v": Loc.cr(game.sim.exit_cost(o))})
	v.add_child(_para(terms, 14, UiTheme.MUTED))
	if posted:
		_offer_expiry(v, o)
	return sh[0]


## Quanto resta in bacheca, e il comando per tenere da parte l'offerta.
func _offer_expiry(v: VBoxContainer, o: Dictionary) -> void:
	var pinned := bool(o["pinned"])
	var expires := int(o["expires"])
	v.add_child(_gap(8))
	var l := _para("", 15, UiTheme.TEXT)
	v.add_child(l)
	_live.append(func(_m: Dictionary) -> void:
		l.text = Loc.t("board.pinned" if pinned else "board.expires", {"t": Loc.duration(float(maxi(0, expires - int(game.sim.state.tick))))}))
	if not pinned:
		v.add_child(_gap(8))
		v.add_child(_btn(Loc.t("board.pin"), "", "", func() -> void: game.run({"type": "pin", "offer": o["id"]})))


## La firma si scrive a mano, poi il contratto parte.
func _sign(line: SignLine, cmd: Dictionary) -> void:
	if _signing:
		return
	Sfx.play("click", -8.0)
	if Settings.reduced_motion():
		game.run(cmd)
		return
	_signing = true
	var sim: Simulation = game.sim
	var tw := create_tween()
	tw.tween_method(func(p: float) -> void:
		if is_instance_valid(line):
			line.ink = p, 0.0, 1.0, 0.5)
	tw.tween_interval(0.12)
	tw.tween_callback(func() -> void:
		_signing = false
		if game.sim == sim and _menu_kind.is_empty():
			if not bool((game.run(cmd) as Dictionary).get("ok", false)) and is_instance_valid(line):
				line.ink = 0.0
		elif is_instance_valid(line):
			line.ink = 0.0)


# ---------------------------------------------------------------- acquisti


func _panel_shop(m: Dictionary) -> void:
	_set_head("cart", Loc.t("nav.shop"))
	var body := panel_body
	body.add_child(_para(Loc.t("shop.intro"), 15))
	if not game.sim.relocation().is_empty():
		body.add_child(sites.relocation_card())
	for item in game.sim.shop_items():
		var it: String = str(item)
		if game.sim.state.upgrades.has(it):
			var b := _card_box()
			b.add_child(_status_line("ok", UiTheme.ACTIVE, Loc.t("item.%s.owned" % it)))
			body.add_child(b)
			continue
		body.add_child(_shop_item(it, m))


func _shop_item(item: String, m: Dictionary) -> Control:
	var st: GameState = game.sim.state
	var price: float = game.sim.price_of(item)
	var why: String = game.sim.buy_block(item)
	var placed: bool = game.content.machines.has(item) or game.content.cooling.has(item) or item == "rack"
	var level := item in ["power_level", "net_level"]
	var box := _card_box()
	var v := _vbox(6)
	box.add_child(v)
	var top := _hbox(8)
	var unit := "W" if item == "power_level" else "Mbps"
	top.add_child(_title(Loc.t("item.%s.name" % item) if not level or why == "err.level_max" else Loc.t("item.%s.to" % item, {"v": "%s %s" % [Loc.num(game.sim.next_level_value(item)), unit]}), 19))
	var pl := _lbl(Loc.cr(price, 0), 19, UiTheme.TEXT, 700, true)
	pl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(pl)
	v.add_child(top)
	v.add_child(_para(Loc.t("item.%s.desc" % item), 15))
	# Effetto simulato senza spendere
	if item != "ad" and not placed and why.is_empty():
		var pv: Dictionary = game.sim.preview({"type": "buy", "item": item})
		var after: Dictionary = pv.get("after", {})
		if after.is_empty():
			var copy := Simulation.new(game.content, st.duplicate_state())
			copy.state.balance = price
			copy.execute({"type": "buy", "item": item})
			after = copy.compute()
		if _avg_quality(m) == _avg_quality(after) and absf(float(m["margin"]) - float(after["margin"])) < 0.005:
			v.add_child(_para(Loc.t("shop.no_effect"), 15, UiTheme.TEXT))
		else:
			v.add_child(_lbl(Loc.t("shop.effect", {"q0": _avg_quality(m), "q1": _avg_quality(after), "m0": Loc.signed_cr(m["margin"]), "m1": Loc.signed_cr(after["margin"])}), 15, UiTheme.TEXT, 400, true))
	var can := st.balance + 0.000001 >= price
	if not why.is_empty():
		v.add_child(_status_line("info", UiTheme.TEXT_2, Loc.t("shop.no_slot") if st.site == "camera" and why == "err.no_slot" else Loc.t(why)))
		return box
	v.add_child(_gap(2))
	if can:
		if placed:
			v.add_child(_btn(Loc.t("shop.place"), "PrimaryButton", "tower", func() -> void: game.set_build_mode(true, item)))
		else:
			v.add_child(_btn(Loc.t("shop.buy", {"p": Loc.cr(price, 0)}), "PrimaryButton", "cart", func() -> void:
				if bool(game.run({"type": "buy", "item": item}).get("ok", false)) and item == "ad":
					show_clients.call_deferred("board")))
	else:
		var miss := _status_line("info", UiTheme.TEXT_2, "")
		v.add_child(miss)
		_live.append(func(mm: Dictionary) -> void:
			var eta: float = game.sim.eta_to(price, mm)
			var t := Loc.t("shop.missing", {"v": Loc.cr(price - game.sim.state.balance)})
			if eta > 0.0:
				t += " " + Loc.t("shop.missing_eta", {"t": Loc.duration(eta)})
			(miss.get_child(1) as Label).text = t)
	return box


func _avg_quality(m: Dictionary) -> String:
	var cs: Dictionary = m["contracts"]
	if cs.is_empty():
		return "—"
	var tot := 0.0
	for k in cs:
		tot += float(cs[k]["quality"])
	return Loc.pct(tot / float(cs.size()))


func _panel_place(_m: Dictionary) -> void:
	var item: String = game.build_item
	var moving: bool = not str(game.build_host).is_empty()
	var many: bool = game.sim.state.site != "camera"
	_set_head("tower", Loc.t("place.title") if not many else Loc.t("place.move_title" if moving else "place.title_item"))
	var body := panel_body
	if many:
		body.add_child(_title(game.host_name(game.build_host) if moving else Loc.t("item.%s.name" % item), 19))
	body.add_child(_para(Loc.t("place.desc_many" if many else "place.desc"), 16, UiTheme.TEXT))
	if not moving:
		var price: float = game.sim.price_of(item)
		var rows := _vbox(0)
		body.add_child(rows)
		rows.add_child(_kv(Loc.t("place.cost"), Loc.cr(price, 0)))
		rows.add_child(_kv(Loc.t("place.after"), Loc.cr(game.sim.state.balance - price)))
		if game.content.machines.has(item):
			body.add_child(_para(Loc.t("place.on_note" if many else "place.off_note"), 15))
	body.add_child(_btn(Loc.t("place.move_here" if moving else ("place.confirm_best" if many else "place.confirm")), "PrimaryButton", "", func() -> void: game.confirm_placement()))
	body.add_child(_btn(Loc.t("ui.cancel"), "", "", func() -> void: game.set_build_mode(false)))


# ---------------------------------------------------------------- bilancio ed eventi


func _panel_balance(_m: Dictionary) -> void:
	_set_head("chart", Loc.t("nav.balance"))
	var st: GameState = game.sim.state
	var body := panel_body
	body.add_theme_constant_override("separation", int(px(12)))
	var am := _amount("", Loc.t("balance.margin"))
	body.add_child(am["node"])
	var rows := _vbox(0)
	body.add_child(rows)
	var r1 := _kv(Loc.t("balance.revenue"), "")
	var r2 := _kv(Loc.t("balance.energy"), "")
	var r3 := _kv(Loc.t("balance.fee"), "")
	var r4 := _kv(Loc.t("balance.rent"), "")
	for r in [r1, r2, r3, r4]:
		rows.add_child(r)
	r4.visible = st.site != "camera"
	body.add_child(_section(Loc.t("balance.chart")))
	var chart := LineChart.new()
	chart.ui_scale = s
	chart.custom_minimum_size = Vector2(0, px(140))
	chart.capacity = GameState.HISTORY_LEN
	body.add_child(chart)
	_ledger_table(body)
	body.add_child(_section(Loc.t("balance.stats")))
	var stats := _vbox(0)
	body.add_child(stats)
	var s1 := _kv(Loc.t("balance.best"), "")
	var s2 := _kv(Loc.t("balance.uptime"), "")
	var s3 := _kv(Loc.t("balance.total"), "")
	var s5 := _kv(Loc.t("balance.costs"), "")
	var s4 := _kv(Loc.t("balance.goal_eta"), "")
	for x in [s1, s2, s3, s5, s4]:
		stats.add_child(x)
	s4.visible = st.objective_stage <= Simulation.STAGE_GOAL
	_live.append(func(mm: Dictionary) -> void:
		var mv := float(mm["margin"])
		(am["value"] as Label).text = ("+" if mv >= 0.0 else "") + Loc.num(mv, 2)
		(am["value"] as Label).add_theme_color_override("font_color", UiTheme.FAULT if mv < -0.001 else UiTheme.TEXT)
		(r1.get_child(2) as Label).text = Loc.t("fmt.per_min", {"v": "+" + Loc.cr(mm["revenue"])})
		(r2.get_child(2) as Label).text = Loc.t("fmt.per_min", {"v": "−" + Loc.cr(mm["energy"])})
		(r3.get_child(2) as Label).text = Loc.t("fmt.per_min", {"v": "−" + Loc.cr(mm["fee"])})
		(r4.get_child(2) as Label).text = Loc.t("balance.rent_off") if st.rent_relief else Loc.t("fmt.per_min", {"v": "−" + Loc.cr(mm["rent"])})
		chart.samples = st.history
		chart.queue_redraw()
		(s1.get_child(2) as Label).text = Loc.t("fmt.per_min", {"v": Loc.cr(float(st.stats["best_margin"]))})
		(s2.get_child(2) as Label).text = Loc.duration(float(st.stats["uptime_ticks"]))
		(s3.get_child(2) as Label).text = Loc.cr(float(st.stats["revenue"]))
		(s5.get_child(2) as Label).text = Loc.cr(float(st.stats["energy"]) + float(st.stats["fees"]) + float(st.stats["penalties"]) + float(st.stats["rent"]))
		var goal := float(game.content.economy["goal_balance"])
		var eta: float = game.sim.eta_to(goal, mm)
		(s4.get_child(2) as Label).text = Loc.t("balance.reached") if eta == 0.0 else (Loc.duration(eta) if eta > 0.0 else "—"))


## Entrate, costi e acquisti giorno per giorno.
func _ledger_table(body: VBoxContainer) -> void:
	var st: GameState = game.sim.state
	if st.ledger.is_empty():
		return
	body.add_child(_section(Loc.t("ledger.title")))
	var v := _vbox(0)
	body.add_child(v)
	v.add_child(_ledger_row([Loc.t("ledger.day"), Loc.t("ledger.in"), Loc.t("ledger.out"), Loc.t("ledger.buy")], UiTheme.TEXT_2, 400))
	for i in range(st.ledger.size() - 1, maxi(-1, st.ledger.size() - 8), -1):
		var day := int(st.ledger[i]["day"])
		var row := _ledger_row([str(day + 1), "", "", ""], UiTheme.TEXT, 700)
		v.add_child(row)
		_live.append(func(_m: Dictionary) -> void:
			for e in game.sim.state.ledger:
				if int(e["day"]) == day:
					(row.get_child(1) as Label).text = Loc.num(float(e["revenue"]) + float(e["jobs"]), 2)
					(row.get_child(2) as Label).text = Loc.num(float(e["energy"]) + float(e["fees"]) + float(e["penalties"]) + float(e["rent"]) + float(e["upkeep"]), 2)
					(row.get_child(3) as Label).text = Loc.num(float(e["purchases"])))
	var note := _para("", 15)
	v.add_child(note)
	_live.append(func(_m: Dictionary) -> void:
		var lost := 0.0
		for e in game.sim.state.ledger:
			lost += float(e["penalties"])
		note.visible = lost > 0.0
		note.text = Loc.t("ledger.penalties", {"v": Loc.cr(lost)}))


func _ledger_row(cells: Array, color: Color, weight: int) -> HBoxContainer:
	var h := LedgerRow.new()
	h.line_width = maxf(1.0, round(s))
	h.custom_minimum_size.y = px(36)
	h.add_theme_constant_override("separation", int(px(8)))
	for i in cells.size():
		var l := _lbl(str(cells[i]), 15, color, weight, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = 0.7 if i == 0 else 1.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l)
	return h


# ================================================================ avvisi


func _build_critical() -> void:
	critical = PanelContainer.new()
	critical.visible = false
	root.add_child(critical)
	_crit_scroll = ScrollContainer.new()
	_crit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_crit_scroll.follow_focus = true
	critical.add_child(_crit_scroll)
	_crit_body = _vbox(12)
	_crit_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crit_scroll.add_child(_padded(_crit_body))


func _panel_events() -> void:
	_set_head("bell", Loc.t("hud.events"))
	var st: GameState = game.sim.state
	var body := panel_body
	if st.events.is_empty():
		body.add_child(_para(Loc.t("events.empty"), 14))
		return
	var list: Array = st.events.duplicate()
	list.reverse()
	var last_text := ""
	for e in list:
		var text: String = game.event_text(e)
		if text.is_empty() or text == last_text:
			continue
		last_text = text
		var row := _hbox(8)
		var t: int = int(e["tick"])
		row.add_child(_lbl("%02d:%02d" % [t / 60, t % 60], 13, UiTheme.MUTED, 400, true))
		var l := _para(text, 14, UiTheme.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		body.add_child(row)


# ================================================================ carte critiche


func _clear_critical() -> void:
	_crit_live.clear()
	for c in _crit_body.get_children():
		_crit_body.remove_child(c)
		c.queue_free()


func _refresh_critical(m: Dictionary) -> void:
	var st: GameState = game.sim.state
	var want := ""
	if not pending_overload.is_empty():
		want = "overload"
	elif critical_kind == "close_confirm":
		want = "close_confirm"
	elif critical_kind == "relocate":
		want = "relocate"
	elif st.tripped:
		want = "blackout"
	elif st.insolvent:
		want = "insolvent"
	elif st.victory and not st.victory_ack:
		want = "victory"
	# Contatore scattato e saldo esaurito non bloccano: con un foglio aperto si riducono.
	var modal := want in ["overload", "close_confirm", "victory", "relocate"]
	var show_panel := not panel_kind.is_empty() and not modal
	if panel.visible != show_panel:
		panel.visible = show_panel
		refresh_panel(true, m)
		layout()
	_crit_compact = show_panel and not want.is_empty()
	var sig := "%s|%s|%s" % [want, _crit_compact, _close_cid]
	if sig != _crit_sig:
		_crit_sig = sig
		critical_kind = want
		_clear_critical()
		critical.visible = not want.is_empty()
		match want:
			"overload":
				_crit_overload(m)
			"blackout":
				_crit_blackout(m)
			"insolvent":
				_crit_insolvent(m)
			"victory":
				_crit_victory(m)
			"close_confirm":
				_crit_close()
			"relocate":
				sites.crit_relocate()
		if critical.visible:
			# L'avviso dice già tutto: niente notifica sopra.
			toast.visible = false
			var sb := UiTheme.paper(s, UiTheme.PINK if want in ["overload", "blackout", "insolvent"] else UiTheme.PAPER, 16.0 if _crit_compact else 28.0)
			critical.add_theme_stylebox_override("panel", sb)
			if not Settings.reduced_motion():
				critical.modulate.a = 0.0
				critical.create_tween().tween_property(critical, "modulate:a", 1.0, 0.18)
			_layout_critical()
		_update_camera_occlusion()
	for f in _crit_live:
		f.call(m)
	_layout_critical()


func show_overload(cmd: Dictionary, res: Dictionary) -> void:
	pending_overload = res.duplicate()
	pending_overload["cmd"] = cmd
	_crit_sig = ""


func hide_critical() -> void:
	pending_overload = {}
	critical_kind = ""
	_close_cid = ""


func show_relocate() -> void:
	game._dialog_pause(true)
	critical_kind = "relocate"


func cancel_relocate() -> void:
	hide_critical()
	game._dialog_pause(false)


func _crit_head(caption: String, title: String, pink: bool) -> void:
	_crit_body.add_child(_lbl(caption, 16, UiTheme.WINE_2 if pink else UiTheme.TEXT_2))
	_crit_body.add_child(_title(title, 22 if _crit_compact else 32, UiTheme.WINE if pink else UiTheme.TEXT))


func _focus_later(c: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(c) and c.is_visible_in_tree():
		c.grab_focus()


func _crit_row(buttons: Array) -> void:
	_crit_body.add_child(_gap(4))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", int(px(12)))
	row.add_theme_constant_override("v_separation", int(px(8)))
	_crit_body.add_child(row)
	for b in buttons:
		row.add_child(b)


func _crit_meter(now: float, limit: float, after: float = -1.0) -> void:
	var bar := _meter(28)
	bar.fill_color = UiTheme.WINE
	bar.over_color = UiTheme.WINE
	bar.track_color = Color(1, 1, 1, 0.6)
	bar.tick_color = Color("#141414")
	bar.set_values(now, limit, after)
	_crit_body.add_child(_gap(2))
	_crit_body.add_child(bar)


func _crit_overload(_m: Dictionary) -> void:
	var r := pending_overload
	var cmd: Dictionary = r["cmd"]
	var peak := bool(r.get("peak", false))
	var power := str(cmd.get("type", "")) == "power" and not peak
	var host_id: String = str(r.get("host", ""))
	var hn: String = game.host_name(host_id)
	_crit_head(Loc.t("over.caption"), Loc.t("over.title_peak" if peak else ("over.title_power" if power else "over.title"), {"w": Loc.num(float(r["excess"])), "h": hn}), true)
	if not power:
		_crit_body.add_child(_para(Loc.t("over.what_peak" if peak else "over.what", {"action": game.describe_command(cmd)}), 16, UiTheme.WINE))
	_crit_meter(float(r["before"]["watts"]), float(r["limit"]), float(r["watts"]))
	var nums := _hbox()
	for t: String in [Loc.t("over.now", {"w": Loc.num(float(r["before"]["watts"]))}), Loc.t("over.limit", {"l": Loc.num(float(r["limit"]))}), Loc.t("over.after", {"w": Loc.num(float(r["watts"]))})]:
		if nums.get_child_count() > 0:
			nums.add_child(_spacer())
		nums.add_child(_lbl(t, 16, UiTheme.WINE, 700 if nums.get_child_count() > 2 else 400, true))
	_crit_body.add_child(nums)
	var fixes: Array = game.overload_remedies(cmd)
	if not fixes.is_empty():
		_crit_body.add_child(_gap(2))
		_crit_body.add_child(_title(Loc.t("over.remedies"), 19, UiTheme.WINE))
		var list := _vbox(0)
		_crit_body.add_child(list)
		for f in fixes:
			var cmds: Array = f["cmds"]
			list.add_child(_tick(str(f["label"]), str(f["detail"]), bool(f["enabled"]), func() -> void: game.apply_remedy(cmds)))
	var cancel := _btn(Loc.t("over.leave_off", {"h": hn}) if power else Loc.t("ui.cancel"), "WineButton", "", func() -> void: game.cancel_overload())
	_crit_row([cancel, _btn(Loc.t("over.try_power" if power else "over.try"), "WineOutline", "", func() -> void: game.confirm_overload())])
	_crit_body.add_child(_para(Loc.t("over.consequence_peak" if peak else ("over.consequence" if game.sim.state.site == "camera" else "over.consequence_site")), 15, UiTheme.WINE_2))
	_focus_later(cancel)


func _crit_blackout(_m: Dictionary) -> void:
	var st: GameState = game.sim.state
	_crit_head(Loc.t("over.caption"), Loc.t("trip.title"), true)
	var b := _btn(Loc.t("trip.restore"), "WineButton", "", func() -> void: game.run({"type": "restore_safe"}))
	if _crit_compact:
		_crit_row([b])
		return
	_crit_meter(st.trip_reading_w, st.power_limit_w)
	_crit_body.add_child(_lbl(Loc.t("trip.reading", {"w": Loc.num(st.trip_reading_w), "l": Loc.watts(st.power_limit_w), "x": Loc.num(st.trip_reading_w - st.power_limit_w)}), 16, UiTheme.WINE, 700, true))
	var later: bool = st.site != "camera"
	_crit_body.add_child(_para(Loc.t("trip.desc_site" if later else "trip.desc"), 16, UiTheme.WINE))
	_crit_body.add_child(_para(Loc.t("trip.solutions_site" if later else "trip.solutions"), 15, UiTheme.WINE_2))
	_crit_row([b, _btn(Loc.t("trip.outlet" if st.site == "camera" else "trip.panel"), "WineOutline", "", func() -> void: game.select("outlet"))])
	_focus_later(b)


func _crit_insolvent(_m: Dictionary) -> void:
	_crit_head(Loc.t("insolvent.caption"), Loc.t("insolvent.title"), true)
	var b := _btn(Loc.t("insolvent.restart"), "WineButton", "", func() -> void: game.run({"type": "minimal_restart"}))
	if _crit_compact:
		_crit_row([b])
		return
	var plan: Dictionary = game.sim.minimal_restart_plan()
	_crit_body.add_child(_para(Loc.t("insolvent.desc"), 16, UiTheme.WINE))
	_crit_body.add_child(_title(Loc.t("insolvent.plan"), 19, UiTheme.WINE))
	var list := _vbox(4)
	_crit_body.add_child(list)
	for hid in plan["hosts_off"]:
		list.add_child(_para("• " + Loc.t("insolvent.off", {"h": game.host_name(str(hid))}), 16, UiTheme.WINE))
	for oid in plan["closed"]:
		list.add_child(_para("• " + Loc.t("insolvent.closed", {"n": game.offer_name(str(oid))}), 16, UiTheme.WINE))
	list.add_child(_para("• " + Loc.t("insolvent.forum", {"n": game.offer_name(str(plan["forum"]))}), 16, UiTheme.WINE))
	_crit_body.add_child(_para(Loc.t("insolvent.no_gift"), 15, UiTheme.WINE_2))
	_crit_row([b, _btn(Loc.t("insolvent.manual"), "WineOutline", "", func() -> void: open_panel("clients"))])


func _crit_victory(_m: Dictionary) -> void:
	var st: GameState = game.sim.state
	_crit_head(Loc.t("victory.caption"), Loc.t("victory.title"), false)
	_crit_body.add_child(_para(Loc.t("victory.desc"), 16, UiTheme.TEXT))
	var rows := _vbox(0)
	_crit_body.add_child(rows)
	rows.add_child(_kv(Loc.t("victory.balance"), Loc.cr(st.balance)))
	rows.add_child(_kv(Loc.t("victory.best"), Loc.t("fmt.per_min", {"v": Loc.cr(float(st.stats["best_margin"]))})))
	rows.add_child(_kv(Loc.t("victory.uptime"), Loc.duration(float(st.stats["uptime_ticks"]))))
	rows.add_child(_kv(Loc.t("victory.trips"), str(int(st.stats["trips"]))))
	var line := SignLine.new().setup(s, Loc.t("offer.signature"), Loc.t("sign.hand"), true)
	_crit_body.add_child(line)
	if not Settings.reduced_motion():
		line.ink = 0.0
		line.create_tween().tween_property(line, "ink", 1.0, 0.7).set_delay(0.3)
	_crit_body.add_child(_para(Loc.t("victory.next"), 15))
	var b := _btn(Loc.t("victory.continue"), "PrimaryButton", "", func() -> void: game.run({"type": "continue"}))
	_crit_row([b, _btn(Loc.t("victory.menu"), "", "", func() -> void: game.quit_to_menu())])
	_focus_later(b)


func show_close_confirm(cid: String) -> void:
	if game.sim.state.contract(cid).is_empty():
		return
	_close_cid = cid
	critical_kind = "close_confirm"


func _crit_close() -> void:
	var cid := _close_cid
	_crit_head(Loc.t("close.caption"), Loc.t("close.title", {"n": game.offer_name(str(game.sim.state.contract(cid).get("offer", "")))}), false)
	var c: Dictionary = game.sim.state.contract(cid)
	var text := Loc.t("close.desc")
	if game.sim.is_sla(c):
		text = Loc.t("close.desc_sla", {"v": Loc.cr(minf(game.sim.exit_cost(c), game.sim.state.balance))})
	elif game.sim.is_job(c):
		text = Loc.t("close.desc_job")
	_crit_body.add_child(_para(text, 16, UiTheme.TEXT))
	var keep := _btn(Loc.t("close.keep"), "PrimaryButton", "", hide_critical)
	_crit_row([keep, _btn(Loc.t("close.confirm"), "DangerButton", "", func() -> void:
		hide_critical()
		game.run({"type": "close", "contract": cid}))])
	_focus_later(keep)


# ================================================================ etichette nella stanza e messaggi


func _is_alarm(id: String) -> bool:
	return id == "outlet" or id.begins_with("zone") or (id.begins_with("h") and game.sim.state.site != "camera")


func _refresh_tags() -> void:
	var st: GameState = game.sim.state
	var want: Dictionary = {}
	if _menu_kind.is_empty():
		if st.objective_stage == Simulation.STAGE_POWER_ON and not (panel_kind == "host" and panel_arg == "h1"):
			want["h1"] = Loc.t("tag.power_on")
		if build_mode:
			want["slot"] = Loc.t("tag.place")
		if st.tripped:
			want["outlet"] = Loc.t("tag.tripped")
		else:
			for i in (game.metrics.get("zones", []) as Array).size():
				var zt := float(game.metrics["zones"][i]["t"])
				if zt >= float(game.content.heat["warn"]):
					want["zone%d" % i] = Loc.t("tag.zone", {"z": SitePanels.letter(i), "t": Loc.num(zt)})
		for h in st.hosts:
			if (bool(h["broken"]) or bool(h["halt"])) and (h["work"] as Dictionary).is_empty():
				want[str(h["id"])] = Loc.t("tag.broken" if bool(h["broken"]) else "tag.halt")
	for id in _tag_nodes.keys():
		if not want.has(id):
			(_tag_nodes[id] as Control).queue_free()
			_tag_nodes.erase(id)
	var cam: Camera3D = game.room.rig.camera
	for id in want:
		var tag: PanelContainer
		if not _tag_nodes.has(id):
			tag = PanelContainer.new()
			var sb := UiTheme.paper(s, UiTheme.PINK if _is_alarm(id) else UiTheme.PAPER, 10.0)
			sb.content_margin_left = px(12)
			sb.content_margin_right = px(12)
			tag.add_theme_stylebox_override("panel", sb)
			tag.mouse_filter = Control.MOUSE_FILTER_STOP
			var h := _hbox(8)
			h.add_child(VIcon.make("fault" if _is_alarm(id) else "target", UiTheme.WINE if _is_alarm(id) else UiTheme.INK, px(18)))
			h.add_child(_lbl(str(want[id]), 16, UiTheme.WINE if _is_alarm(id) else UiTheme.TEXT, 700))
			tag.add_child(h)
			var tid: String = str(id)
			tag.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					if tid == "slot":
						game.confirm_placement()
					else:
						game.select(tid))
			tags.add_child(tag)
			_tag_nodes[id] = tag
		tag = _tag_nodes[id]
		(tag.get_child(0).get_child(1) as Label).text = str(want[id])
		var wp: Vector3 = game.room.label_anchor(str(id))
		if cam.is_position_behind(wp):
			tag.visible = false
			continue
		tag.visible = true
		var sp := cam.unproject_position(wp)
		tag.size = tag.get_combined_minimum_size()
		tag.position = (sp - Vector2(tag.size.x * 0.5, tag.size.y + px(6))).round()


func show_toast(text: String, kind: String = "info") -> void:
	if text == _last_toast and toast.visible:
		_toast_t = 3.0
		return
	_last_toast = text
	for c in toast.get_children():
		toast.remove_child(c)
		c.queue_free()
	var color := UiTheme.FAULT if kind == "error" else (UiTheme.WARN if kind == "warn" else UiTheme.INK)
	var line := _status_line("warn" if kind != "info" else "info", color, text)
	(line.get_child(1) as Label).add_theme_color_override("font_color", UiTheme.TEXT)
	toast.add_child(line)
	toast.visible = true
	_toast_t = 3.2
	_layout_toast()


const TOASTS := {
	"first_credit": "info", "bought": "info", "restored": "info", "solvent": "info", "restart": "info",
	"block_ok": "info", "renewed": "info", "expired": "info", "board_open": "info", "job_done": "info", "withdrawn": "info",
	"relocated": "info", "incident_soon": "warn", "incident_end": "info", "rush": "info", "peak_ok": "info", "serviced": "info", "sold": "info", "placed": "info",
	"heat_warn": "warn", "heat_slow": "error", "heat_ok": "info", "heat_halt": "error", "wear_warn": "warn", "broken": "error", "shed": "error",
	"moving": "info", "move_failed": "error", "rent_back": "info",
	"peak_soon": "warn", "ending_soon": "warn", "block_failed": "error", "job_failed": "error", "terminated": "error",
}


## Se arrivano più notizie insieme, il messaggio mostra la più grave; le altre restano nel registro.
func on_events(events: Array) -> void:
	var rank := {"info": 0, "warn": 1, "error": 2}
	var text := ""
	var level := "info"
	for e in events:
		var kind: String = str(e["kind"])
		if kind in ["goal"]:
			continue
		unread += 1
		if TOASTS.has(kind) and (text.is_empty() or int(rank[TOASTS[kind]]) >= int(rank[level])):
			text = game.event_text(e)
			level = TOASTS[kind]
	if not text.is_empty():
		show_toast(text, level)


# ================================================================ menu


func hide_menu() -> void:
	var was := _menu_kind
	_menu_kind = ""
	_menu_from = ""
	for c in menu_layer.get_children():
		c.queue_free()
	menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_game_ui_visible(true)
	if was == "pause" or was == "options":
		game.menu_closed()


func show_main_menu(message: String = "") -> void:
	_menu_message = message
	_show_menu("main")


func show_pause_menu() -> void:
	if not _menu_kind.is_empty():
		return
	game.menu_opened()
	_show_menu("pause")


func is_menu_open() -> bool:
	return not _menu_kind.is_empty()


## Vero se il punto dello schermo è coperto da un riquadro dell'interfaccia.
func covers(at: Vector2) -> bool:
	for c: Control in [statement, clock_card, obj_card, panel, nav, critical]:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(at):
			return true
	return false


func menu_kind() -> String:
	return _menu_kind


func _set_game_ui_visible(on: bool) -> void:
	statement.visible = on
	clock_card.visible = on
	obj_card.visible = on
	nav.visible = on
	tags.visible = on
	if not on:
		panel.visible = false
		critical.visible = false
		toast.visible = false
	else:
		panel.visible = not panel_kind.is_empty()
	_crit_sig = ""
	_update_camera_occlusion()


func _show_menu(kind: String) -> void:
	# Ricostruire le Opzioni (es. nuova scala del testo) non deve cambiare la provenienza.
	if kind != "options":
		_menu_from = ""
	elif _menu_kind != "options":
		_menu_from = _menu_kind
	_menu_kind = kind
	for c in menu_layer.get_children():
		c.queue_free()
	menu_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_game_ui_visible(false)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.05, 0.09, 0.55 if kind == "main" else 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_layer.add_child(shade)
	# La posizione è affidata ai contenitori: resta giusta anche quando i testi vanno
	# a capo o la finestra cambia dimensione.
	var holder := MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		holder.add_theme_constant_override("margin_" + side, int(px(72 if kind == "main" else 24)))
	for side: String in ["top", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, int(px(24)))
	menu_layer.add_child(holder)
	var card := PanelContainer.new()
	var sb := UiTheme.paper(s, UiTheme.PAPER, 36.0 if kind == "main" else 24.0)
	card.add_theme_stylebox_override("panel", sb)
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if kind == "main" else Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size.x = minf(px(440), root.get_viewport_rect().size.x - px(48))
	holder.add_child(card)
	var column := _vbox(12)
	card.add_child(column)
	# Contenuto scorrevole solo se non ci sta; il piede (Indietro) resta sempre visibile.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	var v := _vbox(12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := _padded(v)
	scroll.add_child(pad)
	match kind:
		"main":
			_menu_main(v)
		"pause":
			_menu_pause(v)
		"options":
			_menu_options(v, column)
	var fit := func() -> void:
		var others := card.get_combined_minimum_size().y - scroll.custom_minimum_size.y
		var room_y := root.get_viewport_rect().size.y - px(48) - others
		scroll.custom_minimum_size.y = maxf(px(80), minf(pad.get_combined_minimum_size().y, room_y))
	v.minimum_size_changed.connect(fit)
	holder.resized.connect(fit)
	fit.call()
	await get_tree().process_frame
	if not is_instance_valid(card) or card.is_queued_for_deletion():
		return
	var first := _menu_focus_target(card)
	if first == null:
		first = _first_button(card)
	if first != null:
		first.grab_focus()


func _menu_focus_target(n: Node) -> Control:
	for c in n.get_children():
		if c.has_meta("menu_focus"):
			return c as Control
		var r := _menu_focus_target(c)
		if r != null:
			return r
	return null


func _first_button(n: Node) -> Control:
	for c in n.get_children():
		if c is Button and not (c as Button).disabled:
			return c
		var r := _first_button(c)
		if r != null:
			return r
	return null


func _menu_main(v: VBoxContainer) -> void:
	v.add_child(_title(Loc.t("menu.title"), 48))
	v.add_child(_para(Loc.t("menu.subtitle"), 17))
	v.add_child(_gap(8))
	var info: Dictionary = game.save_info()
	if bool(info.get("can_continue", false)):
		v.add_child(_btn(Loc.t("menu.continue"), "PrimaryButton", "play", func() -> void: game.continue_game()))
		v.add_child(_lbl(str(info.get("summary", "")), 15, UiTheme.TEXT_2, 400, true))
	v.add_child(_btn(Loc.t("menu.new"), "" if bool(info.get("can_continue", false)) else "PrimaryButton", "", func() -> void:
		if bool(game.save_info().get("can_continue", false)):
			_confirm_new_game(v)
		else:
			game.new_game()))
	v.add_child(_btn(Loc.t("menu.options"), "", "", func() -> void: _show_menu("options")))
	v.add_child(_btn(Loc.t("menu.quit"), "FlatButton", "", func() -> void: game.quit_game()))
	var msg := _menu_message
	if msg.is_empty():
		msg = str(info.get("message", ""))
	if not msg.is_empty():
		v.add_child(_status_line("warn", UiTheme.WARN, msg))
	v.add_child(_lbl(Loc.t("menu.version", {"v": str(ProjectSettings.get_setting("application/config/version"))}), 14, UiTheme.MUTED))


func _confirm_new_game(v: VBoxContainer) -> void:
	for c in v.get_children():
		c.queue_free()
	v.add_child(_lbl(Loc.t("menu.new_confirm_title"), 22, UiTheme.TEXT, 600))
	v.add_child(_para(Loc.t("menu.new_confirm"), 15))
	var row := _hbox(8)
	v.add_child(row)
	var keep := _btn(Loc.t("ui.cancel"), "PrimaryButton", "", func() -> void: _show_menu("main"))
	row.add_child(keep)
	row.add_child(_btn(Loc.t("menu.new_overwrite"), "DangerButton", "", func() -> void: game.new_game()))
	_focus_later(keep)


func _menu_pause(v: VBoxContainer) -> void:
	v.add_child(_lbl(Loc.t("pause.title"), 28, UiTheme.TEXT, 600))
	v.add_child(_para(Loc.t("pause.desc"), 14))
	v.add_child(_btn(Loc.t("pause.resume"), "PrimaryButton", "play", func() -> void: hide_menu()))
	v.add_child(_btn(Loc.t("menu.options"), "", "", func() -> void: _show_menu("options")))
	v.add_child(_btn(Loc.t("pause.save_menu"), "", "", func() -> void: game.quit_to_menu()))
	v.add_child(_btn(Loc.t("menu.quit"), "FlatButton", "", func() -> void: game.quit_game()))


func _menu_options(v: VBoxContainer, footer: VBoxContainer) -> void:
	v.add_child(_lbl(Loc.t("opt.title"), 28, UiTheme.TEXT, 600))
	v.add_child(_section(Loc.t("opt.audio")))
	var snd := CheckButton.new()
	snd.text = Loc.t("opt.sound")
	snd.button_pressed = bool(Settings.get_value("sound"))
	snd.add_theme_font_size_override("font_size", int(px(15)))
	snd.toggled.connect(func(on: bool) -> void: Settings.set_value("sound", on))
	v.add_child(snd)
	for key: String in ["vol_master", "vol_sfx", "vol_fans"]:
		v.add_child(_slider_row(Loc.t("opt.%s" % key), key, 0.0, 1.0, 0.05, true))
	v.add_child(_section(Loc.t("opt.view")))
	v.add_child(_slider_row(Loc.t("opt.text_scale"), "text_scale", 0.85, 1.4, 0.05, true))
	var rm := CheckButton.new()
	rm.text = Loc.t("opt.reduced_motion")
	rm.button_pressed = Settings.reduced_motion()
	rm.add_theme_font_size_override("font_size", int(px(15)))
	rm.toggled.connect(func(on: bool) -> void: Settings.set_value("reduced_motion", on))
	v.add_child(rm)
	var q_row := _hbox(8)
	q_row.add_child(_lbl(Loc.t("opt.quality"), 15, UiTheme.TEXT))
	q_row.add_child(_spacer())
	var q_group := ButtonGroup.new()
	for q: String in ["quality", "efficiency"]:
		var b := Button.new()
		b.theme_type_variation = "SegmentButton"
		b.toggle_mode = true
		b.text = Loc.t("opt.q_%s" % q)
		b.add_theme_font_size_override("font_size", int(px(14)))
		b.set_pressed_no_signal(str(Settings.get_value("quality")) == q)
		b.button_group = q_group
		var qq := q
		b.pressed.connect(func() -> void: Settings.set_value("quality", qq))
		q_row.add_child(b)
	v.add_child(q_row)
	v.add_child(_para(Loc.t("opt.quality_desc"), 13, UiTheme.MUTED))
	var fs := CheckButton.new()
	fs.text = Loc.t("opt.fullscreen")
	fs.button_pressed = bool(Settings.get_value("fullscreen"))
	fs.add_theme_font_size_override("font_size", int(px(15)))
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", on))
	v.add_child(fs)
	footer.add_child(HSeparator.new())
	var back := _btn(Loc.t("ui.back"), "PrimaryButton", "", func() -> void:
		if _menu_from.is_empty():
			hide_menu()
		else:
			_show_menu(_menu_from))
	footer.add_child(back)


func _slider_row(label: String, key: String, lo: float, hi: float, step: float, pct: bool) -> Control:
	var v := _vbox(4)
	var h := _hbox()
	h.add_child(_lbl(label, 15, UiTheme.TEXT))
	h.add_child(_spacer())
	var val := _lbl("", 15, UiTheme.TEXT_2, 600, true)
	h.add_child(val)
	v.add_child(h)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = float(Settings.get_value(key))
	sl.focus_mode = Control.FOCUS_ALL
	sl.custom_minimum_size.y = px(24)
	val.text = Loc.pct(sl.value) if pct else str(sl.value)
	if key == "text_scale":
		# Ricostruisce l'interfaccia: col trascinamento si applica al rilascio, con
		# frecce e rotella subito. Il cursore riprende poi il focus.
		var drag := {"on": false}
		var apply := func() -> void:
			_menu_focus_slider = true
			Settings.set_value.call_deferred(key, sl.value)
		sl.drag_started.connect(func() -> void: drag["on"] = true)
		sl.drag_ended.connect(func(_c: bool) -> void:
			drag["on"] = false
			apply.call())
		sl.value_changed.connect(func(x: float) -> void:
			val.text = Loc.pct(x) if pct else str(x)
			if not bool(drag["on"]):
				apply.call())
		if _menu_focus_slider:
			_menu_focus_slider = false
			sl.set_meta("menu_focus", true)
	else:
		sl.value_changed.connect(func(x: float) -> void:
			val.text = Loc.pct(x) if pct else str(x)
			Settings.set_value(key, x))
	v.add_child(sl)
	return v
