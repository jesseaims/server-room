extends Node
## Impostazioni separate dal salvataggio di partita.

signal changed(key: String)

const PATH := "user://settings.cfg"

## Sostituibile dai test, per non toccare le preferenze del giocatore.
var path := PATH

var values: Dictionary = {
	"vol_master": 0.8,
	"vol_sfx": 0.8,
	"vol_fans": 0.6,
	"sound": true,
	"reduced_motion": false,
	"text_scale": 1.0,
	"quality": "quality",
	"fullscreen": false,
}


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for k in values.keys():
		if cfg.has_section_key("settings", k):
			var v: Variant = cfg.get_value("settings", k)
			if typeof(v) == typeof(values[k]) or (typeof(values[k]) == TYPE_FLOAT and typeof(v) == TYPE_INT):
				values[k] = v
	values["text_scale"] = clampf(float(values["text_scale"]), 0.85, 1.4)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in values.keys():
		cfg.set_value("settings", k, values[k])
	cfg.save(path)


func get_value(key: String) -> Variant:
	return values.get(key)


func set_value(key: String, v: Variant) -> void:
	if values.get(key) == v:
		return
	values[key] = v
	save_settings()
	changed.emit(key)


func reduced_motion() -> bool:
	return bool(values["reduced_motion"])
