## Semillas estables: el mismo texto da siempre el mismo número y la misma secuencia.
extends RefCounted


static func hash_text(text: String) -> int:
	var h := 2166136261
	for b in text.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0x7fffffff
	return h


## Generador de azar independiente para cada uso ("mapa", "enemigo 3", ...).
static func rng(seed_text: String, use: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash_text(seed_text + "|" + use)
	return r


static func pick(r: RandomNumberGenerator, list: Array):
	return list[r.randi_range(0, list.size() - 1)]


static func random_seed_text() -> String:
	var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var r := RandomNumberGenerator.new()
	r.randomize()
	var s := ""
	for i in 6:
		s += letters[r.randi_range(0, letters.length() - 1)]
	return s
