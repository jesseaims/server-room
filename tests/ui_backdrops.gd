extends Node
## Strumento di sviluppo: sfondi della sola stanza per le anteprime dell'interfaccia.
func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var c := Content.load_default()
	var pos := {}
	var views := {"a": [0, 0, 5.7], "ap": [440, 0, 6.3], "b": [0, 0, 5.7], "bp": [640, 0, 7.2], "c": [0, 0, 6.0], "d": [0, 264, 7.3]}
	for stage: String in ["scelta", "attivo", "limite"]:
		var sim := Simulation.new(c, GameState.create_new(c))
		sim.execute({"type": "power", "host": "h1", "on": true})
		if stage != "scelta":
			sim.execute({"type": "sign", "offer": "radio", "host": "h1"})
		if stage == "limite":
			sim.state.balance = 200
			sim.execute({"type": "buy", "item": "tower_used"})
		var room := RoomView3D.new()
		add_child(room)
		room.rig.reduced_motion = true
		if stage == "limite":
			for i in 3:
				room.apply_snapshot(sim.state, sim.compute(), [0.2, 0.4, 0.5, 0.9, 1.0])
				await get_tree().process_frame
			room.set_selected("h2")
		for v: String in views:
			if v in ["a", "b"] and stage != "attivo" or v in ["ap", "bp"] and stage == "attivo":
				continue
			room.rig.occluded_right = views[v][0]
			room.rig.occluded_bottom = views[v][1]
			room.rig.zoom = views[v][2]
			for i in 60:
				room.apply_snapshot(sim.state, sim.compute(), [0.2, 0.4, 0.5, 0.9, 1.0])
				await get_tree().process_frame
			var key := "%s-%s" % [v, stage]
			get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, key], 0.9)
			var p := {}
			for id: String in ["h1", "h2", "modem", "outlet"]:
				if id == "h2" and stage != "limite":
					continue
				var q: Vector2 = room.rig.camera.unproject_position(room.world_pos_of(id) + Vector3(0, 0.25 if id.begins_with("h") else 0.0, 0))
				p[id] = [roundi(q.x), roundi(q.y)]
			pos[key] = p
		room.queue_free()
		await get_tree().process_frame
	print("POS ", JSON.stringify(pos))
	get_tree().quit()
