## Premios por sala, rarezas, pozo de la apuesta y reto diario.
extends SceneTree

const Boons = preload("res://src/core/boons.gd")
const Profile = preload("res://src/core/profile.gd")
const Check = preload("res://src/net/check.gd")
const Settings = preload("res://src/core/settings.gd")

var main
var frames := 0
var errors := 0
var first: Array = []


func _check(ok: bool, text: String) -> void:
	if not ok:
		errors += 1
		print("FALLO: ", text)


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.chronicle.path = "user://prueba_premios.json"
	main.chronicle.new_world("PREMIOS")
	main.profile.path = ""
	root.add_child(main)
	var seen := [0, 0, 0]
	for i in 300:
		for raw in Boons.offer("R%d" % i, 0, "p0", [], 5):
			_check(Boons.valid(raw), "oferta no válida: " + raw)
			seen[Boons.rank(raw)] += 1
		for raw in Boons.offer("R%d" % i, 0, "p0", [], 5, 1):
			_check(Boons.rank(raw) >= 1, "la rareza asegurada no llega")
	_check(seen[0] > seen[1] and seen[1] > seen[2] and seen[2] > 0, "reparto de rarezas raro: %s" % str(seen))
	_check(not Boons.valid("filo+9") and not Boons.valid("nada+1"), "acepta mejoras inventadas")
	var profile := Profile.new()
	profile.path = ""
	profile.record_daily("2027-01-01", false, 100, 5)
	profile.record_daily("2027-01-01", true, 300, 9)
	profile.record_daily("2027-01-01", true, 400, 20)
	profile.record_daily("2027-01-01", false, 10, 50)
	_check(profile.data["diario"]["2027-01-01"] == {"gana": true, "tiempo": 300, "bajas": 9}, "récord diario mal")
	_check(Profile.clean(profile.data)["diario"] == profile.data["diario"], "el récord no sobrevive al guardado")


func _process(_delta: float) -> bool:
	frames += 1
	var run = main.run
	if frames == 5:
		Settings.values["tutorial_visto"] = true
		main.start("PREMIOS", false)
	elif frames == 20:
		var p = run.player
		_check(not run.prizes.rooms.is_empty(), "no hay premios")
		var cell: Vector2i = run.prizes.rooms.keys()[0]
		var id: String = run.prizes.id_of(cell)
		var ash: int = p.ash
		var offers: int = p.offer.size()
		var kind: String = run.prizes.rooms[cell]
		run._give_prize(cell)
		run._give_prize(cell)
		_check(id in run._opened(), "el premio cobrado no se guarda")
		_check((kind == "ceniza") == (p.ash > ash) and (kind == "mejora") == (p.offer.size() > offers), "premio distinto del anunciado: " + kind)
		_check(Check.event("abrir", [id]), "el invitado no aceptaría el premio")
		run.store()
		main.show_main()
	elif frames == 30:
		main.start("", true)
	elif frames == 45:
		_check(run.prizes.claimed.size() == 1, "al continuar se puede volver a cobrar: %s" % str(run.prizes.claimed))
		run.events.well_cell = run.map["start"]
		run.events.well_at = run.player.global_position
		run.player.ash = 500
		run.events.use(run.player)
		run.events.use(run.player)
		_check(run.events.well_used and run.player.ash != 500, "el pozo no funciona")
		_check(run.events.state()["pozo"], "el pozo no se guarda")
		main.show_main()
	elif frames == 55:
		main.show_daily()
		main.start("", false, false, false, "2027-01-01")
	elif frames == 70:
		_check(run.daily == "2027-01-01" and run.level == 3 and run.chronicle != main.chronicle, "el reto no va aparte")
		first = [run.seed_text, str(run.map)]
		main.show_main()
		main.start("", false, false, false, "2027-01-01")
	elif frames == 85:
		_check(first == [run.seed_text, str(run.map)], "el reto del día no repite mapa")
		run._defeat()
		run._finish(false)
		_check(main.profile.data["diario"].has("2027-01-01"), "el reto no apunta la marca")
		_check(main.chronicle.data["asalto"] != null, "el reto borró el asalto de la campaña")
		print("premios: %d errores" % errors)
		DirAccess.remove_absolute("user://prueba_premios.json")
		quit(errors)
	return false
