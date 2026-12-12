extends RefCounted
## Scorrere sopra un pannello non deve muovere la camera; sopra la stanza deve zoomare.

var failures: PackedStringArray = PackedStringArray()
var checks: int = 0
var completed := false
var _tree: SceneTree


func run(tree: SceneTree, game: Node) -> void:
	_tree = tree
	var hud: Node = game.get("hud")
	var rig: Node = (game.get("room") as Node).get("rig")
	var content: Content = game.get("content")
	for win: Vector2i in [Vector2i(1440, 900), Vector2i(1024, 600)]:
		tree.root.size = win
		await _frames(4)
		hud.call("hide_menu")
		game.call("_start_with_state", GameState.create_new(content), false)
		for kind: String in ["clients", "shop", "devices", "balance", "events"]:
			hud.call("open_panel", kind)
			await _frames(4)
			var panel: Control = hud.get("panel")
			var sc: ScrollContainer = hud.get("panel_scroll")
			var at := sc.get_global_rect().get_center()
			var where := "%dx%d %s" % [win.x, win.y, kind]
			var bar := sc.get_v_scroll_bar()
			var can_scroll := bar.max_value - bar.page > 2.0
			var z: float = rig.get("zoom")
			for mode: String in ["rotella", "trackpad lento", "pan"]:
				sc.scroll_vertical = 0
				var top := 0
				for dir: int in [1, -1]:
					for i in 40:
						_scroll(at, mode, dir)
					await _frames(1)
					if dir == 1:
						top = sc.scroll_vertical
				_check(is_equal_approx(z, rig.get("zoom")), "%s, %s: la stanza zooma (%s -> %s)" % [where, mode, z, rig.get("zoom")])
				if can_scroll:
					_check(top > 0, "%s, %s: la lista scorre" % [where, mode])
			for c: Control in [panel, hud.get("statement"), hud.get("clock_card"), hud.get("nav"), hud.get("obj_card")]:
				_scroll(c.get_global_rect().position + Vector2(6, 6), "rotella", 1)
				_check(is_equal_approx(z, rig.get("zoom")), "%s: zoom sopra un riquadro" % where)
		hud.call("close_panel")
		await _frames(4)
		for mode: String in ["rotella", "trackpad lento", "pan"]:
			var z: float = rig.get("zoom")
			_scroll(tree.root.get_visible_rect().size * 0.5, mode, -1)
			_check(float(rig.get("zoom")) < z, "%dx%d %s: sopra la stanza lo zoom funziona" % [win.x, win.y, mode])
	# Dieci decimi di scatto col trackpad devono valere quanto uno scatto di rotella.
	var mid := tree.root.get_visible_rect().size * 0.5
	rig.set("zoom", 5.0)
	_scroll(mid, "rotella", -1)
	var one: float = rig.get("zoom")
	rig.set("zoom", 5.0)
	for i in 10:
		_scroll(mid, "decimo", -1)
	_check(absf(one - float(rig.get("zoom"))) < 0.001, "zoom proporzionale (%s, %s)" % [one, rig.get("zoom")])
	game.set("playing", false)
	completed = true


func _frames(n: int) -> void:
	for i in n:
		await _tree.process_frame


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("pannelli: " + msg)


func _scroll(at: Vector2, mode: String, dir: int) -> void:
	if mode == "pan":
		var p := InputEventPanGesture.new()
		p.position = at
		p.delta = Vector2(0, dir * 0.5)
		_tree.root.push_input(p, true)
		return
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_DOWN if dir > 0 else MOUSE_BUTTON_WHEEL_UP
		ev.factor = {"trackpad lento": 0.15, "decimo": 0.1}.get(mode, 1.0)
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		_tree.root.push_input(ev, true)
