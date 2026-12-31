## Rata de cripta: poca cosa sola; en montón muerde sin parar y envenena.
extends "res://src/actors/enemy.gd"

var biting := false
var weave := 0.0


func setup(enemy_data: Dictionary, enemy_tactics: Dictionary, campaign := 1) -> void:
	super(enemy_data, enemy_tactics.merged({"bloqueo": 0.0, "esquiva": 0.0}, true), campaign)
	informer = false
	flee_decided = true
	weave = float(int(enemy_data["azar"]) % 63) * 0.1
	hit_landed.connect(_on_bite)


func _strike() -> void:
	biting = true
	super()
	biting = false


func _on_bite(_attacker, victim, result: String, _amount: float) -> void:
	if biting and result in ["golpe", "roto"]:
		victim.poison(3.0, 3.0, self)


func _behave(_t, to: Vector3, dist: float, delta: float) -> void:
	weave += delta * 5.0
	if state == "libre" or (state == "ataque" and state_t < windup_time() * 0.6):
		face(to, delta, 12.0)
	if state != "libre":
		return
	_decide(to, dist, delta)
	cooldown = minf(cooldown, 1.1)
	if dist > 2.2:  # corren en zigzag
		wish = wish.rotated(Vector3.UP, sin(weave) * 0.6)
