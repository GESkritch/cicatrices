## Modo Oleadas: todos en la sala grande, con las rejas echadas. Cada tanda es más dura y
## cada quinta trae un campeón. Lo calcula el anfitrión (o tú si juegas solo).
extends Node

const Foes = preload("res://src/core/foes.gd")
const Fortress = preload("res://src/world/fortress.gd")

const PAUSE := 5.0

var run
var wave := 0
var wait := PAUSE
var fighting := false
var record := 0  # la marca que había al empezar


func alive() -> int:
	return run.fighters.filter(func(f): return not f in run.players and f.team != 0 and f.is_alive()).size()


func tick(delta: float) -> void:
	if run.over:
		return
	if fighting:
		if alive() == 0:
			_cleared()
		return
	wait -= delta
	if wait <= 0.0:
		_send()


func _send() -> void:
	wave += 1
	fighting = true
	var champion := wave % 5 == 0
	run.hud.banner("OLEADA %d%s" % [wave, " · CAMPEÓN" if champion else ""], Color(1.0, 0.72, 0.3))
	run.sound("aviso")
	var count: int = mini(2 + wave, 9) + run.players.size() - 1
	var center: Vector3 = Fortress.center(run.map["boss"])
	var turn := randf() * TAU
	for i in count:
		var id := "%s%d_%d" % ["caza_ola" if champion and i == 0 else "ola_", wave, i]
		var r := RandomNumberGenerator.new()
		r.seed = hash("%s %s" % [run.seed_text, id])
		var job: String = Foes.pick(r, run.level + wave / 3, run.NO_BACKUP)
		var data: Dictionary = run._soldier(id, r, job)
		data["invocado"] = true
		var offset: Vector3 = Vector3(6.5, 0, 0).rotated(Vector3.UP, turn + TAU * i / count)
		var foe = run._spawn(data, run.map["boss"], offset)
		if not foe:
			continue
		var grow := 1.0 + 0.09 * (wave - 1)
		foe.max_hp *= grow * (3.5 if champion and i == 0 else 1.0)
		foe.hp = foe.max_hp
		foe.damage_mult *= 1.0 + 0.05 * (wave - 1)
		foe.awake = true
		run.sparks(center + offset + Vector3(0, 0.6, 0), Color(1.0, 0.5, 0.2), 20, 4.0)
		run.relay("aparece", [run._entry(foe)])


func _cleared() -> void:
	fighting = false
	wait = PAUSE
	var premium := wave % 5 == 0
	if run.profile:
		run.profile.data["oleadas"] = maxi(int(run.profile.data.get("oleadas", 0)), wave)
		run.profile.save()
	for p in run.players:
		if not p.is_alive():
			p.revive(p.max_hp * 0.5)
			run.revive.erase(p)
		p.heal(p.max_hp * 0.25)
		p.abilities.flasks = mini(p.abilities.flasks + 1, p.abilities.max_flasks)
		p.pending += 1
		if premium:
			p.premium += 1
		run._next_offer(p)
	run._reward(8 + 3 * wave)
	run.hud.message("Oleada %d superada. Respiren: la siguiente llega en %d segundos." % [wave, int(PAUSE)])
