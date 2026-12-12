extends RefCounted
## Percorso dei menu con eventi del mouse veri: ogni cambio di opzione deve lasciare
## il menu al suo posto e Indietro deve tornare alla schermata di provenienza.

var failures: PackedStringArray = PackedStringArray()
var checks: int = 0
var completed := false
var _tree: SceneTree
var _game: Node
var _hud: Node
var _settings: Node
var _loc: Node
var _at := ""


func run(tree: SceneTree, game: Node) -> void:
	_tree = tree
	_game = game
	_hud = game.get("hud")
	_settings = tree.root.get_node("Settings")
	_loc = tree.root.get_node("Loc")
	var old_values: Dictionary = (_settings.get("values") as Dictionary).duplicate()
	var old_path: String = _settings.get("path")
	_settings.set("path", "user://test_settings.cfg")
	_settings.call("set_value", "quality", "quality")
	_settings.call("set_value", "text_scale", 1.0)

	for win: Vector2i in [Vector2i(1440, 900), Vector2i(1280, 720), Vector2i(1024, 600), Vector2i(1920, 1080)]:
		tree.root.size = win
		await _frames(4)
		_at = "%dx%d " % [win.x, win.y]
		for origin: String in ["main", "pause"]:
			await _open(origin)
			await _click("menu.options")
			_kind("options", "%s: Opzioni si apre" % origin)
			var before := _card_rect()
			_check(_centered(before), "%s: menu centrato %s" % [origin, before])
			for q: String in ["efficiency", "quality", "efficiency"]:
				await _click("opt.q_%s" % q)
				_check(str(_settings.call("get_value", "quality")) == q, "%s: grafica %s applicata" % [origin, q])
				_check(_card_rect().is_equal_approx(before), "%s: il menu si sposta da %s a %s" % [origin, before, _card_rect()])
			await _click("ui.back")
			_kind(origin, "%s: Indietro dopo il cambio di grafica" % origin)

			await _open(origin)
			await _click("menu.options")
			for ts: float in [1.4, 0.85, 1.0]:
				_settings.call("set_value", "text_scale", ts)
				await _frames(6)
				_kind("options", "%s: Opzioni restano aperte a testo %s" % [origin, ts])
				_check(_centered(_card_rect()), "%s: menu centrato a testo %s %s" % [origin, ts, _card_rect()])
				_check(_on_screen("ui.back"), "%s: Indietro visibile a testo %s" % [origin, ts])
			await _click("ui.back")
			_kind(origin, "%s: Indietro dopo la scala del testo" % origin)

			await _open(origin)
			await _click("menu.options")
			await _click("opt.q_quality")
			_hud.call("escape")
			await _frames(4)
			_kind(origin, "%s: Esc dopo il cambio di grafica" % origin)

		# Scala del testo da tastiera, poi un solo clic su Indietro.
		_settings.call("set_value", "text_scale", 1.0)
		await _open("main")
		await _click("menu.options")
		var sl := _scale_slider()
		sl.grab_focus()
		for i in 2:
			for pressed: bool in [true, false]:
				var key := InputEventKey.new()
				key.keycode = KEY_RIGHT
				key.pressed = pressed
				_tree.root.push_input(key)
			await _frames(6)
		_check(is_equal_approx(float(_settings.call("get_value", "text_scale")), 1.1), "due frecce portano il testo a 110%% (%s)" % _settings.call("get_value", "text_scale"))
		await _click("ui.back")
		_kind("main", "un solo clic su Indietro dopo le frecce")

		# Trascinamento vero del cursore.
		_settings.call("set_value", "text_scale", 1.0)
		await _open("main")
		await _click("menu.options")
		sl = _scale_slider()
		sl.grab_focus()
		await _frames(3)
		var y := sl.get_global_rect().get_center().y
		var x0 := sl.get_global_rect().position.x + sl.size.x * 0.28
		var x1 := sl.get_global_rect().position.x + sl.size.x * 0.75
		await _mouse(Vector2(x0, y), true)
		var mv := InputEventMouseMotion.new()
		mv.position = Vector2(x1, y)
		mv.global_position = mv.position
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		_tree.root.push_input(mv, true)
		await _frames(2)
		_check(is_equal_approx(float(_settings.call("get_value", "text_scale")), 1.0), "durante il trascinamento la scala non cambia")
		await _mouse(Vector2(x1, y), false)
		await _frames(6)
		_check(float(_settings.call("get_value", "text_scale")) > 1.1, "al rilascio la scala si applica (%s)" % _settings.call("get_value", "text_scale"))
		await _click("ui.back")
		_kind("main", "un solo clic su Indietro dopo il trascinamento")
		_settings.call("set_value", "text_scale", 1.0)

	for k: String in old_values:
		_settings.call("set_value", k, old_values[k])
	_settings.set("path", old_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings.cfg"))
	completed = true


func _open(origin: String) -> void:
	_hud.set("_menu_kind", "")
	if origin == "main":
		_hud.call("show_main_menu")
	else:
		_hud.call("show_pause_menu")
	await _frames(6)


func _frames(n: int) -> void:
	for i in n:
		await _tree.process_frame


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("menu: " + _at + msg)


func _kind(expected: String, msg: String) -> void:
	var k: String = _hud.call("menu_kind")
	_check(k == expected, "%s (atteso %s, ottenuto '%s')" % [msg, expected, k])


func _button(key: String, n: Node = null) -> Button:
	var from: Node = _hud.get("menu_layer") if n == null else n
	for c in from.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is Button and (c as Button).text == str(_loc.call("t", key)):
			return c
		var r := _button(key, c)
		if r != null:
			return r
	return null


func _on_screen(key: String) -> bool:
	var b := _button(key)
	return b != null and b.get_viewport_rect().encloses(b.get_global_rect())


func _card_rect() -> Rect2:
	var n: Node = _button("ui.back")
	while n != null and not n is PanelContainer:
		n = n.get_parent()
	return (n as Control).get_global_rect() if n != null else Rect2()


func _centered(r: Rect2) -> bool:
	var vs := _tree.root.get_visible_rect().size
	return r.has_area() and (r.get_center() - vs * 0.5).abs().x <= 1.5 and (r.get_center() - vs * 0.5).abs().y <= 1.5


func _click(key: String) -> void:
	var b := _button(key)
	_check(b != null, "pulsante %s presente" % key)
	if b == null:
		return
	# Con finestre basse le Opzioni scorrono: il giocatore scorrerebbe fino al pulsante.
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
	await _frames(6)


func _mouse(at: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = at
	ev.global_position = at
	_tree.root.push_input(ev, true)
	await _tree.process_frame


func _scale_slider(n: Node = null) -> HSlider:
	var from: Node = _hud.get("menu_layer") if n == null else n
	for c in from.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is HSlider and is_equal_approx((c as HSlider).max_value, 1.4):
			return c
		var r := _scale_slider(c)
		if r != null:
			return r
	return null
