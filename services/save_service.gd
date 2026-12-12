class_name SaveService
extends RefCounted
## Salvataggio con file temporaneo, verifica e backup dell'ultimo file valido.

const FILE_MAIN := "save.json"
const FILE_BACKUP := "save.bak.json"
const FILE_TMP := "save.tmp.json"

var dir: String = "user://"
## Vero se il file principale è di una versione futura: non va mai sovrascritto.
var future_locked: bool = false


func _init(base_dir: String = "user://") -> void:
	dir = base_dir if base_dir.ends_with("/") else base_dir + "/"
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)


func path_main() -> String:
	return dir + FILE_MAIN


func path_backup() -> String:
	return dir + FILE_BACKUP


func has_save() -> bool:
	return FileAccess.file_exists(path_main()) or FileAccess.file_exists(path_backup())


## Legge e valida un file. Restituisce {ok, data, error}.
func read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "missing"}
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK:
		return {"ok": false, "error": "corrupt"}
	var data: Variant = decode(json.data)
	if typeof(data) != TYPE_DICTIONARY or not (data as Dictionary).has("state"):
		return {"ok": false, "error": "corrupt"}
	var err := GameState.validate_dict(data["state"])
	if err == "future":
		return {"ok": false, "error": "future"}
	if not err.is_empty():
		return {"ok": false, "error": "corrupt", "detail": err}
	return {"ok": true, "data": data}


## Salva lo stato. Restituisce {ok, error}.
func save(state: GameState, utc_unix: int) -> Dictionary:
	var main_check := read_file(path_main())
	if str(main_check.get("error", "")) == "future":
		future_locked = true
	if future_locked:
		return {"ok": false, "error": "future"}
	var payload := {
		"schema_version": GameState.SCHEMA_VERSION,
		"content_version": state.content_version,
		"saved_utc": utc_unix,
		"state": state.to_dict(),
	}
	var text := JSON.stringify(encode(payload), "\t", true, true)
	var f := FileAccess.open(dir + FILE_TMP, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "write"}
	f.store_string(text)
	f.close()
	var verify := read_file(dir + FILE_TMP)
	if not bool(verify.get("ok", false)):
		return {"ok": false, "error": "verify"}
	var d := DirAccess.open(dir)
	if d == null:
		return {"ok": false, "error": "write"}
	if bool(main_check.get("ok", false)):
		if d.file_exists(FILE_BACKUP):
			d.remove(FILE_BACKUP)
		if d.rename(FILE_MAIN, FILE_BACKUP) != OK:
			return {"ok": false, "error": "write"}
	elif d.file_exists(FILE_MAIN):
		# File principale danneggiato: lo conserviamo a parte invece di distruggerlo.
		var keep := "save.corrupt.%d.json" % utc_unix
		d.rename(FILE_MAIN, keep)
	if d.rename(FILE_TMP, FILE_MAIN) != OK:
		return {"ok": false, "error": "write"}
	return {"ok": true}


## Carica la partita. Restituisce {ok, state_dict, source, message, error}.
func load_game() -> Dictionary:
	var main := read_file(path_main())
	if bool(main.get("ok", false)):
		return {"ok": true, "state": main["data"]["state"], "source": "main", "saved_utc": int(main["data"].get("saved_utc", 0))}
	if str(main.get("error", "")) == "future":
		future_locked = true
		return {"ok": false, "error": "future"}
	var bak := read_file(path_backup())
	if bool(bak.get("ok", false)):
		var msg := "save.recovered_backup" if str(main.get("error", "")) != "missing" else ""
		return {"ok": true, "state": bak["data"]["state"], "source": "backup", "message": msg, "saved_utc": int(bak["data"].get("saved_utc", 0))}
	if str(bak.get("error", "")) == "future":
		future_locked = true
		return {"ok": false, "error": "future"}
	if str(main.get("error", "")) == "missing" and str(bak.get("error", "")) == "missing":
		return {"ok": false, "error": "missing"}
	return {"ok": false, "error": "corrupt"}


## Nuova partita dopo file corrotti: gli originali vengono rinominati, non distrutti.
func set_aside_corrupt(utc_unix: int) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for name in [FILE_MAIN, FILE_BACKUP]:
		if d.file_exists(name):
			d.rename(name, "%s.corrupt.%d" % [name, utc_unix])


# ------------------------------------------------ codifica esatta
# JSON perde gli ULP dei float e gli interi oltre 2^53: i float vengono salvati con i loro bit
# (più il valore leggibile in "v"), così la ripresa avviene dal medesimo stato.

static func encode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			var b := PackedFloat64Array([v]).to_byte_array()
			return {"$f": b.hex_encode(), "v": v}
		TYPE_INT:
			if absi(v) >= 9007199254740992:
				return {"$i": str(v)}
			return v
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				out[str(k)] = encode(v[k])
			return out
		TYPE_ARRAY:
			var arr: Array = []
			for x in v:
				arr.append(encode(x))
			return arr
	return v


static func decode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v)
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.has("$f"):
				var bytes := str(d["$f"]).hex_decode()
				if bytes.size() != 8:
					return float(d.get("v", 0.0))
				return bytes.decode_double(0)
			if d.has("$i"):
				return str(d["$i"]).to_int()
			var out := {}
			for k in d:
				out[k] = decode(d[k])
			return out
		TYPE_ARRAY:
			var arr: Array = []
			for x in v:
				arr.append(decode(x))
			return arr
	return v
