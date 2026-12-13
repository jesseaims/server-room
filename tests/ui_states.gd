extends Node
## Strumento di sviluppo: fotografa tutti gli stati dell'interfaccia, anche in finestre piccole e con testo grande.
## Uso: godot --path . res://tests/ui_states.tscn -- CARTELLA

var _g: Node
var _out := ""
var _tag := ""


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var path: String = Settings.path
	var values: Dictionary = Settings.values.duplicate()
	Settings.path = "user://test_states.cfg"
	Settings.set_value("fullscreen", false)
	for setup: Array in [["1440", Vector2i(1440, 900), 1.0], ["1024", Vector2i(1024, 600), 1.0], ["testo140", Vector2i(1280, 720), 1.4]]:
		_tag = setup[0]
		Settings.set_value("text_scale", setup[2])
		get_window().size = setup[1]
		_g = (load("res://main.tscn") as PackedScene).instantiate()
		_g.set_meta("smoke_test", true)
		add_child(_g)
		if OS.get_cmdline_user_args().has("fase5"):
			await _advanced()
		else:
			await _walk()
		_g.queue_free()
		await get_tree().process_frame
	for k: String in values:
		Settings.set_value(k, values[k])
	Settings.path = path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_states.cfg"))
	get_tree().quit()


func _walk() -> void:
	var c: Content = _g.content
	_g._start_with_state(GameState.create_new(c), false)
	await _shot("a_inizio")
	_g.select("h1")
	await _shot("b_pc_spento")
	_g.run({"type": "power", "host": "h1", "on": true})
	_g.hud.open_panel("clients")
	await _shot("c_offerte")
	_g.run({"type": "sign", "offer": "radio", "host": "h1"})
	await _shot("d_contratto")
	for k: String in ["devices", "shop", "modem", "outlet", "events"]:
		_g.hud.open_panel(k)
		await _shot("e_" + k)
	_g.sim.state.balance = 200.0
	_g.set_build_mode(true)
	await _shot("f_posiziona")
	_g.confirm_placement()
	_g.run({"type": "power", "host": "h2", "on": true})
	await _shot("g_sovraccarico")
	_g.confirm_overload()
	await _shot("h_blackout")
	_g.select("outlet")
	await _shot("i_blackout_presa")
	_g.run({"type": "restore_safe"})
	_g.hud.close_panel()
	_g.hud.open_panel("clients")
	await _shot("l_due_pc")
	_g.hud.show_close_confirm(str(_g.sim.state.contracts[0]["id"]))
	await _shot("m_disdetta")
	_g.hud.hide_critical()
	_g.sim.state.balance = 0.0
	_g.sim.state.insolvent = true
	_g.hud.close_panel()
	await _shot("n_saldo_esaurito")
	_g.sim.state.insolvent = false
	_g.hud.show_pause_menu()
	await _shot("o_pausa")
	# Fase 3: bacheca, contratti con scadenza, linea temporale, bilancio per giorno.
	var b: GDScript = load("res://tests/board_ui.gd")
	_g._start_with_state(b.open_state(c), false)
	_g.sim.execute({"type": "speed", "value": 0})
	await _shot("p_promemoria")
	_g.hud.show_clients("board")
	await _shot("q_bacheca")
	_g._start_with_state(b.signed_state(c), false)
	_g.sim.execute({"type": "speed", "value": 0})
	_g.hud.show_clients("active")
	await _shot("r_in_corso")
	_g.hud.show_clients("deadlines")
	await _shot("s_scadenze")
	_g.hud.show_close_confirm("c1")
	await _shot("t_recesso")
	_g.hud.hide_critical()
	for i in 1300:
		_g.sim.step()
	_g.hud.open_panel("balance")
	await _shot("u_bilancio")
	var tight: GameState = b.open_state(c)
	tight.power_limit_w = 245.0
	tight.hosts[1]["profile"] = "eco"
	tight.board = [b._offer(c, "shop")]
	_g._start_with_state(tight, false)
	_g.sim.execute({"type": "speed", "value": 0})
	_g.run({"type": "sign", "offer": "shop_1#50", "host": "h1"})
	await _shot("v_picco")
	await _walk_sites(c)
	await _advanced()
	_g.playing = false


## Fase 4: trasloco, garage, sala server, zone, rack, pacchetti e imprevisti.
func _walk_sites(c: Content) -> void:
	var t: GDScript = load("res://tests/test_sites.gd")
	_begin(t.won(c, 480.0).state)
	_g.hud.open_panel("shop")
	await _shot("wa_sede_negozio")
	_g.hud.show_relocate()
	await _shot("wb_trasloco")
	_g.relocate()
	await _shot("wc_garage")
	var sim: Simulation = t.garage(c, 3000.0)
	for item: String in ["mini_pc", "tower_used", "tower_used"]:
		sim.execute({"type": "buy", "item": item})
	for hid: String in ["h1", "h1", "h2", "h2", "h4"]:
		t.add_contract(sim, "forum", hid, t.sla())
	for i in 150:
		sim.step()
	_begin(sim.state)
	_g.hud.open_panel("devices")
	await _shot("xa_stanza")
	_g.select("h2")
	await _shot("xb_macchina")
	_g.hud.panel_scroll.scroll_vertical = 2000
	await _shot("xc_macchina_giu")
	_g.select("zone0")
	await _shot("xd_zona")
	_g.hud.open_panel("shop")
	await _shot("xe_acquisti")
	_g.set_build_mode(true, "fan")
	await _shot("xf_posiziona")
	_g.set_build_mode(false)
	_g.hud.show_clients("board")
	await _shot("xg_bacheca")
	_g.hud.show_clients("active")
	await _shot("xh_in_corso")
	_g.select("outlet")
	await _shot("xi_quadro")
	_g.hud.close_panel()
	_g.sim.state.incident = {"kind": "heat", "start": _g.sim.state.tick + 40}
	_g.sim.state.hosts[1]["broken"] = true
	_g.sim.state.zones[0]["t"] = 39.0
	await _shot("xl_imprevisto")
	_g.sim._trip(1620.0, "h2", _g.sim.state.to_dict())
	await _shot("xm_blackout")
	sim = t.hall(c, 60000.0)
	sim.execute({"type": "buy", "item": "power_level"})
	for cell: int in [2, 4, 5, 8]:
		sim.execute({"type": "buy", "item": "rack", "cell": cell})
	for item: String in ["node_standard", "node_compute", "node_archive", "node_standard", "node_standard", "node_compute"]:
		sim.execute({"type": "buy", "item": item})
	for z in 3:
		sim.execute({"type": "buy", "item": "ac", "zone": z})
	sim.state.board[0] = {"id": "pack_1#70", "service": "forum", "tier": "standard", "count": 5, "pay": 32.0, "days": 1, "required": 0.9, "expires": 99999, "pinned": false}
	sim.state.board[1] = {"id": "pack_2#71", "service": "shop", "tier": "standard", "count": 3, "pay": 45.0, "days": 1, "required": 0.9, "expires": 99999, "pinned": false}
	sim.execute({"type": "sign", "offer": "pack_2#71", "host": "h3"})
	_begin(sim.state)
	await _shot("ya_sala")
	_g.select("r2")
	await _shot("yb_rack")
	_g.hud.open_panel("shop")
	await _shot("yc_acquisti")
	_g.set_build_mode(true, "node_standard")
	await _shot("yd_posiziona")
	_g.set_build_mode(false)
	_g.hud.show_clients("board")
	await _shot("ye_pacchetto")
	_g.sim.state.board = [load("res://tests/board_ui.gd")._offer(c, "shop")]
	_g.hud.refresh_panel(true)
	await _shot("ye_scelta")
	_g.hud.panel_scroll.scroll_vertical = 250
	await _shot("ye_nodi")
	_g.hud.show_clients("active")
	await _shot("yf_in_corso")
	_g.hud.open_panel("balance")
	await _shot("yg_bilancio")


func _begin(st: GameState) -> void:
	_g._start_with_state(st, false)
	_g.sim.execute({"type": "speed", "value": 0})


func _shot(n: String) -> void:
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _tag, n])


func _advanced() -> void:
	var t: GDScript = load("res://tests/test_sites.gd")
	_begin(t.datacenter(_g.content).state)
	await _shot("z1_dc")
	_g.select("zone0")
	await _shot("z2_zone")
	_g.hud.open_panel("operations")
	await _shot("z3_ops")
	_g.hud.panel_scroll.scroll_vertical = 650
	await _shot("z4_rules")
	_begin(t.challenge(_g.content).state)
	await _shot("z5_region")
	_g.hud.open_panel("operations")
	await _shot("z6_trial")
	_g.run({"type":"ops","action":"finale"})
	await _shot("z7_notice")
	for c in _g.sim.state.contracts.duplicate():
		if c.has("standby"):
			_g.run({"type":"move","contract":c.id,"host":c.standby})
	for i in 600:
		_g.sim.step()
	_g.hud.open_panel("operations")
	await _shot("z8_won")
