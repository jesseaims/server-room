extends Node
## Stringhe localizzabili. Italiano iniziale; le chiavi mancanti restano visibili come chiave.

var lang := "it"
var _strings: Dictionary = {}


func _ready() -> void:
	load_lang(lang)


func load_lang(code: String) -> void:
	lang = code
	var text := FileAccess.get_file_as_string("res://data/locale/%s.json" % code)
	var parsed: Variant = JSON.parse_string(text)
	_strings = parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func has_key(key: String) -> bool:
	return _strings.has(key)


func t(key: String, args: Variant = null) -> String:
	if _strings.is_empty():
		load_lang(lang)
	var s: String = str(_strings.get(key, key))
	if args == null:
		return s
	if typeof(args) == TYPE_DICTIONARY:
		return s.format(args)
	return s % args


# ------------------------------------------------ formattazione numeri (italiano)

func num(v: float, decimals: int = 0) -> String:
	var neg := v < 0.0
	var a := absf(v)
	var p := pow(10.0, decimals)
	var r := roundf(a * p) / p
	var int_part := int(floorf(r + 0.0000001))
	var frac := r - float(int_part)
	var s := str(int_part)
	var grouped := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		grouped = s[i] + grouped
		count += 1
		if count % 3 == 0 and i > 0:
			grouped = "." + grouped
	if decimals > 0:
		var f := str(int(roundf(frac * p))).pad_zeros(decimals)
		grouped += "," + f
	return ("−" if neg and r > 0.0 else "") + grouped


func cr(v: float, decimals: int = 2) -> String:
	return "%s cr" % num(v, decimals)


func signed_cr(v: float, decimals: int = 2) -> String:
	return ("+" if v >= 0.0 else "") + cr(v, decimals)


func watts(v: float) -> String:
	return "%s W" % num(v, 0)


func pct(v: float) -> String:
	return "%s%%" % num(v * 100.0, 0)


func duration(seconds: float) -> String:
	var s := int(ceilf(maxf(0.0, seconds)))
	if s < 60:
		return t("fmt.seconds", {"s": s})
	var m := s / 60
	var r := s % 60
	if m < 60:
		return t("fmt.min_sec", {"m": m, "s": str(r).pad_zeros(2)})
	return t("fmt.hours", {"h": m / 60, "m": str(m % 60).pad_zeros(2)})
