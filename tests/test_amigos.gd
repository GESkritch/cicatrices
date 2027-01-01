## Con amigos: el invitado atrasado pelea reforzado, pero no salta de nivel.
extends SceneTree

const Profile = preload("res://src/core/profile.gd")


func _initialize() -> void:
	var errors := 0
	var host := {"nivel": 7, "forja": {"vigor": 3, "filo": 2, "codicia": 4}}
	var guest := {"nivel": 1, "forja": {"vigor": 1, "coraza": 2}}
	var out: Dictionary = Profile.lift(guest, host)
	if out["forja"] != {"vigor": 3, "filo": 2, "coraza": 2} or out["nivel"] != 1 or guest["forja"].has("filo"):
		errors += 1
		push_error("Refuerzo de sala incorrecto: %s" % out)
	var mine := Profile.new()
	mine.path = ""
	mine.reach(mine.guest_reach(7))
	if mine.level() != 2:
		errors += 1
		push_error("El invitado saltó al nivel %d" % mine.level())
	mine.reach(9)
	mine.reach(mine.guest_reach(3))
	if mine.level() != 9:
		errors += 1
		push_error("El invitado adelantado cambió de nivel")
	print("amigos: %d errores" % errors)
	quit(1 if errors else 0)
