extends Node
## Anteprima visiva della sola stanza (strumento di sviluppo): salva una schermata e chiude.
## Uso: Godot.exe --path . res://tests/visual_preview.tscn -- on out=res://docs/screenshots/_preview.png
var room: RoomView3D
var frames := 0
var sim: Simulation

func _ready() -> void:
	var c := Content.load_default()
	sim = Simulation.new(c, GameState.create_new(c))
	room = RoomView3D.new()
	add_child(room)
	var args := OS.get_cmdline_user_args()
	if args.has("on"):
		sim.execute({"type": "power", "host": "h1", "on": true})
		sim.execute({"type": "sign", "offer": "forum_a", "host": "h1"})
		sim.state.balance = 200
		sim.execute({"type": "buy", "item": "tower_used"})
	var sites: GDScript = load("res://tests/test_sites.gd")
	if args.has("garage"):
		sim = sites.garage(c)
		for item: String in ["mini_pc", "mini_pc", "tower_used"]:
			sim.execute({"type": "buy", "item": item})
		sim.execute({"type": "buy", "item": "fan", "zone": 0})
		sim.execute({"type": "buy", "item": "ac", "zone": 1})
	if args.has("hall"):
		sim = sites.hall(c, 90000.0)
		for i in 3:
			sim.execute({"type": "buy", "item": "power_level"})
		for cell in [2, 3, 5, 6, 8]:
			sim.execute({"type": "buy", "item": "rack", "cell": cell})
		for item: String in ["node_standard", "node_compute", "node_archive", "node_standard", "node_standard", "node_compute", "node_archive", "node_standard", "node_compute"]:
			sim.execute({"type": "buy", "item": item})
		for z in 3:
			sim.execute({"type": "buy", "item": "ac", "zone": z})
		sim.execute({"type": "buy", "item": "fan", "zone": 1})
	if args.has("hot"):
		sim.state.zones[0]["t"] = 39.0
		sim.state.hosts[2]["broken"] = true
	if args.has("dark"):
		sim.state.tripped = true

func _process(_d: float) -> void:
	frames += 1
	room.apply_snapshot(sim.state, sim.compute(), [0.2, 0.4, 0.5, 0.5, 0.6])
	var args := OS.get_cmdline_user_args()
	if frames == 5 and args.has("spots"):
		room.set_build_mode("rack", SiteRules.spots(sim.content, sim.state, "rack"))
	if frames == 3:
		for a in args:
			if a.begins_with("focus="):
				var p := a.substr(6).split(",")
				room.rig.focus_on(Vector3(float(p[0]), float(p[1]), float(p[2])))
			if a.begins_with("zoom="):
				room.rig.zoom = float(a.substr(5))
	if frames == 100:
		var img := get_viewport().get_texture().get_image()
		var out := "res://docs/screenshots/_preview.png"
		for a in args:
			if a.begins_with("out="):
				out = a.substr(4)
		img.save_png(out)
		if args.has("screen"):
			for c in room.monitor.get_children():
				if c is SubViewport:
					var si: Image = (c as SubViewport).get_texture().get_image()
					si.save_png("res://docs/screenshots/_screen.png")
					print("screen size ", si.get_size(), " px ", si.get_pixel(5, 5), " ", si.get_pixel(160, 120))
		print("saved ", out)
		get_tree().quit()
