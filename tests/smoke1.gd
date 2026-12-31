## Etapa 1: un robot pelea en la arena. Con ventana y "-- foto" guarda una captura.
extends SceneTree

var main
var frames := 0
var hits := {}


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _bot(p) -> void:
	var best = null
	var d := 999.0
	for f in main.fighters:
		if f != p and f.is_alive() and p.global_position.distance_to(f.global_position) < d:
			best = f
			d = p.global_position.distance_to(f.global_position)
	if best:
		p.target = best
		if d > float(p.weapon["alcance"]) - 0.4:
			p.wish = (best.global_position - p.global_position).normalized()
		else:
			p.try_attack()


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		main.player.brain = _bot
		main.player.max_hp = 100000.0
		main.player.hp = 100000.0
		for f in main.fighters:
			f.hit_landed.connect(func(a, _v, r, _n): hits[a.weapon_id + ":" + r] = int(hits.get(a.weapon_id + ":" + r, 0)) + 1)
	if "foto" in OS.get_cmdline_user_args() and frames == 110:
		DirAccess.make_dir_recursive_absolute("res://capturas")
		root.get_texture().get_image().save_png("res://capturas/etapa1.png")
		return true
	if frames % 700 == 0 and frames < 2100:
		main.player.equip(["espada", "martillo", "lanza"][frames / 700])
	if frames >= 2100:
		var alive: int = main.fighters.filter(func(f): return f != main.player and f.is_alive()).size()
		print("golpes: ", hits)
		print("enemigos vivos: ", alive, "  daño recibido: ", 100000.0 - main.player.hp)
		quit(0 if alive < 3 and main.player.hp < 100000.0 else 1)
	return false
