## Alianzas y rivalidades entre capitanes. Lista de {a, b, tipo}.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")


static func between(list: Array, a: String, b: String) -> String:
	for rel in list:
		if (rel["a"] == a and rel["b"] == b) or (rel["a"] == b and rel["b"] == a):
			return rel["tipo"]
	return ""


## Ids relacionados con `id` por un tipo ("aliado" o "rival").
static func of(list: Array, id: String, type: String) -> Array:
	var out: Array = []
	for rel in list:
		if rel["tipo"] == type and (rel["a"] == id or rel["b"] == id):
			out.append(rel["b"] if rel["a"] == id else rel["a"])
	return out


## Da a `id` una relación (dos con suerte) con alguno de `others`.
static func link(list: Array, seed_text: String, id: String, others: Array) -> void:
	var r := SeedUtil.rng(seed_text, "vinculo " + id)
	var free: Array = others.filter(func(o): return o != id and between(list, id, o) == "")
	var amount := 1 if r.randf() < 0.65 else 2
	for i in mini(amount, free.size()):
		var other: String = free.pop_at(r.randi_range(0, free.size() - 1))
		list.append({"a": id, "b": other, "tipo": "aliado" if r.randf() < 0.5 else "rival"})
