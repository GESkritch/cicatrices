## Recorre físicamente el camino al jefe para comprobar que ningún obstáculo lo corta.
## Con "-- foto" (con ventana) guarda una captura.
extends SceneTree

const Run = preload("res://src/world/run.gd")
const Fortress = preload("res://src/world/fortress.gd")

var seeds := ["ABC123", "PRUEBA", "ZZZ999", "HOLA"]
var run
var s := 0
var step := 0
var frames := 0
var bad := 0


func _initialize() -> void:
	_start()


func _start() -> void:
	run = Run.new()
	run.seed_text = seeds[s]
	root.add_child(run)
	step = 0
	frames = 0


## Va por puntos: centro de sala -> puerta -> centro de la siguiente.
func _walk(p) -> void:
	var path: Array = run.map["path"]
	var points: Array = []
	for i in range(1, path.size()):
		points.append((Fortress.center(path[i - 1]) + Fortress.center(path[i])) / 2)
		points.append(Fortress.center(path[i]))
	step = mini(step, points.size() - 1)
	if p.global_position.distance_to(points[step]) < 0.7:
		step = mini(step + 1, points.size() - 1)
	p.wish = (points[step] - p.global_position).normalized()


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		run.player.brain = _walk
		run.player.global_position = Fortress.center(run.map["start"])
		for f in run.fighters.duplicate():
			if f != run.player and not "foto" in OS.get_cmdline_user_args():
				run.fighters.erase(f)
				f.free()
		run.boss = null
		run.player.max_hp = 100000.0
		run.player.hp = 100000.0
	if "foto" in OS.get_cmdline_user_args() and frames == 190:
		DirAccess.make_dir_recursive_absolute("res://capturas")
		root.get_texture().get_image().save_png("res://capturas/etapa2.png")
		return true
	var arrived: bool = run.room == run.map["boss"]
	if arrived or frames > 4000:
		print(seeds[s], ": ", "llega al jefe en %d pasos" % frames if arrived else "ATASCADO en el punto %d" % step)
		if not arrived:
			bad += 1
		run.free()
		s += 1
		if s >= seeds.size():
			quit(1 if bad else 0)
			return false
		_start()
	return false
