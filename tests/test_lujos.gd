## La ceniza sobrante: lujos, bendiciones de un uso y el rango sin límite (que no desequilibra).
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Chronicle = preload("res://src/core/chronicle.gd")
const Profile = preload("res://src/core/profile.gd")
const Luxury = preload("res://src/core/luxury.gd")

var errors := 0
var run
var profile
var frames := 0


func _initialize() -> void:
	profile = Profile.new()
	profile.path = ""
	profile.data["ceniza"] = 100000
	var all := Luxury.ITEMS.keys().filter(func(id): return Luxury.ITEMS[id][2] > 0)
	for id in all:
		_check(profile.wear(id), "no se compra " + id)
	_check(profile.data["lujos"].size() == all.size() and profile.data["puesto"].size() == 4, "lujos mal puestos")
	var before: int = profile.ash()
	_check(profile.wear("titulo_senor") and profile.ash() == before and not profile.data["puesto"].has("titulo"), "quitarse un lujo no cuesta")
	profile.wear("titulo_senor")
	for id in Luxury.BLESSINGS:
		_check(profile.pray(id) and not profile.pray(id), "bendición repetida " + id)
	for i in 60:
		profile.buy("temple")
	_check(profile.rank("temple") > 10 and Profile.temple_bonus(100000) < Profile.TEMPLE_TOP, "el temple se pasa del tope")
	var sent := Profile.clean(profile.summary())
	_check(sent["puesto"] == profile.data["puesto"] and sent["bendiciones"].size() == 4, "no viaja al anfitrión")
	var chronicle := Chronicle.new()
	chronicle.path = ""
	chronicle.new_world("LUJOS")
	run = Run.new()
	run.chronicle = chronicle
	run.seed_text = "LUJOS"
	run.profile = profile
	root.add_child(run)


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		push_error(text)


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 10:
		return false
	var p = run.player
	_check(p.worn.size() == 4 and p.rebirth >= 1 and p.premium + p.offer.size() > 0, "faltan lujos o bendiciones en el asalto")
	_check(profile.data["bendiciones"].is_empty(), "las bendiciones no se gastaron")
	p.try_attack()
	var forge = load("res://src/ui/forge.gd").new()
	forge.profile = load("res://src/core/profile.gd").new()
	forge.profile.path = ""
	root.add_child(forge)
	forge.show_tab("vitrina")
	var card = forge.cards["aura_oro"]
	_check(card.status == "" and card.rank < card.ranks, "lo que no tienes debe mostrar su precio")
	forge.free()
	print("lujos: %d errores" % errors)
	quit(1 if errors else 0)
	return true
