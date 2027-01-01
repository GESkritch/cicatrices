## Sala de práctica: muñecos que no mueren, sin riesgo ni premios. Solo para un jugador.
extends Node

const Fortress = preload("res://src/world/fortress.gd")

const DUMMY_HP := 400.0

var run
var dummies: Array = []
var fighting := false  # el muñeco de la derecha pelea de verdad


func build() -> void:
	var center: Vector3 = Fortress.center(run.map["boss"])
	for i in 3:
		var r := RandomNumberGenerator.new()
		r.seed = i + 1
		var data: Dictionary = run._soldier("muneco_%d" % i, r, "soldado")
		data["invocado"] = true
		data["muneco"] = true
		data["afijos"] = []
		data["nombre"] = "Muñeco"
		var foe = run._spawn(data, run.map["boss"], Vector3(-4.0 + 4.0 * i, 0, -3.0))
		foe.brain_off = true
		foe.max_hp = DUMMY_HP
		foe.hp = DUMMY_HP
		foe.damage_mult *= 0.5
		dummies.append(foe)


func toggle_fight() -> void:
	fighting = not fighting
	var foe = dummies[2]
	foe.brain_off = not fighting
	foe.awake = fighting


func tick(_delta: float) -> void:
	for foe in dummies:
		if is_instance_valid(foe) and foe.hp < foe.max_hp * 0.3:
			foe.hp = foe.max_hp
	for p in run.players:
		p.st = p.max_st
		p.abilities.fury = p.abilities.MAX_FURY
		p.abilities.flasks = p.abilities.max_flasks
		if p.hp < p.max_hp * 0.35:
			p.hp = p.max_hp
