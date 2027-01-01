## El creador: cualquier combinación se monta, se guarda y se vuelve a leer.
extends SceneTree

const Hero = preload("res://src/core/hero.gd")
const Model = preload("res://src/actors/model.gd")

var errors := 0
var frames := 0


func _process(_delta: float) -> bool:
	frames += 1
	if frames > 1:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var looks: Array = [Hero.defaults()]
	for id in Hero.PRESETS:
		var ready: Dictionary = Hero.preset(id, "Prueba")
		for key in Hero.PRESETS[id]:  # un valor mal escrito volvería al de fábrica sin avisar
			if ready[key] != Hero.PRESETS[id][key]:
				push_error("Aspecto %s: %s no admite %s" % [id, key, Hero.PRESETS[id][key]])
				quit(1)
		looks.append(ready)
	# Cada opción de cada apartado aparece al menos una vez.
	for o in Hero.OPTIONS:
		for value in o[2]:
			var look := Hero.random(rng)
			look[o[0]] = value
			looks.append(look)
	for i in looks.size():
		var look: Dictionary = looks[i]
		var m = Model.new()
		root.add_child(m)
		m.setup({"heroe": look})
		m.equip("espada", true)
		var visible := 0
		for mesh in m.meshes:
			if mesh.visible:
				visible += 1
		if visible < 6:
			errors += 1
			print("faltan piezas: ", look)
		m.free()
	var legacy := Hero.clean({"nombre": "Veterana", "cabeza": "caballero", "pelo": "melena", "torso": "caballero"})
	if legacy["nombre"] != "Veterana":
		errors += 1
		print("FALLO al conservar personaje antiguo")
	for option in Hero.OPTIONS:
		if legacy[option[0]] not in option[2]:
			errors += 1
			print("FALLO de valor por defecto: ", option[0])
	var unknown := Hero.clean({"marca": "dragón", "ojos": "luna", "hombreras": "gigantes"})
	if unknown["marca"] != "ninguna" or unknown["ojos"] != "original" or unknown["hombreras"] != "ninguna":
		errors += 1
		print("FALLO: acepta una personalización desconocida")
	var path := "user://prueba_personaje.json"
	var chosen := Hero.random(rng)
	chosen["nombre"] = "  Ana la de Hierro y nombre larguísimo "
	Hero.save_hero(chosen, path)
	var read := Hero.load_hero(path)
	if read["nombre"].length() > 18 or read["torso"] != chosen["torso"]:
		errors += 1
		print("FALLO al guardar y leer")
	if Hero.clean({"torso": "dragón", "nombre": 5})["torso"] != "caballero":
		errors += 1
		print("FALLO: acepta valores desconocidos")
	DirAccess.remove_absolute(path)
	print("personaje: %d variantes montadas, %d errores" % [looks.size(), errors])
	quit(1 if errors else 0)
	return true
