extends SceneTree
## Compila tutti gli script del progetto e riporta gli errori di parsing.
func _initialize() -> void:
	var bad := 0
	for dir: String in ["res://sim", "res://services", "res://world", "res://ui", "res://tests", "res://"]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".gd") and f != "check_scripts.gd":
				var p: String = str(dir).path_join(f)
				var s: Script = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
				if s == null or not s.can_instantiate():
					print("ERRORE: ", p)
					bad += 1
	print("script con errori: ", bad)
	quit(1 if bad > 0 else 0)
