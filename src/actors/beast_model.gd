## Aspecto 3D de las bestias: figuras simples animadas por código, con la misma interfaz que model.gd.
## Miran hacia -Z. Solo dibuja; no decide nada del combate.
## `position` queda libre para quien mueve el modelo (saltos, afijos): la animación mueve `root`.
extends Node3D

const Body = preload("res://src/actors/body.gd")
const MAX_MESHES := 35
const FLY := 1.6  # altura normal de vuelo del cuervo

static var _cache := {}  # materiales compartidos entre todas las bestias
static var _sphere: SphereMesh

var kind := "lobo"
var current := ""
var meshes: Array = []
var altitude := 0.0  # altura de vuelo que pide la conducta
var special_warn := 0.8  # cuánto avisa el especial en curso, para acompasar la postura

var root: Node3D
var body: Node3D
var head: Node3D
var jaw: Node3D
var tail: Node3D
var lid: Node3D
var legs: Array = []  # [{"n", "s": lado, "front", "i"}]
var wings: Array = []  # [{"n", "tip", "s"}]
var segments: Array = []  # tramos de la serpiente, de la cabeza a la cola
var hidden_asleep: Array = []  # patas y dientes del mímico mientras finge
var woken := false

var _rest: Array = []  # [nodo, transformación en reposo]
var _speed := 1.0
var _clock := 0.0
var _anim_t := 0.0
var _cycle := 0.0
var _air := 0.0
var _pose := ""  # "", "ataque", "especial", "carga"
var _special := ""
var _times := [0.0, 0.3, 0.1, 0.3]  # reloj, preparar, golpe, recuperar
var _step := 0
var _charge := 0.0
var _ghost := false
var _scarred := {}
var _head_center := Vector3.ZERO
var _head_size := Vector3.ONE
var _flank := Vector3.ZERO


## look: {"bestia", "color", "cicatrices", "capitan", "comandante", "tinte"?}
func setup(look: Dictionary) -> void:
	kind = str(look.get("bestia", "lobo"))
	root = Node3D.new()
	add_child(root)
	body = _pivot(root, Vector3.ZERO)
	match kind:
		"oso":
			_bear(look)
		"jabali":
			_boar(look)
		"rata":
			_rat(look)
		"arana":
			_spider(look)
		"cuervo":
			_crow(look)
			altitude = FLY
			_air = FLY
		"serpiente":
			_snake(look)
		"mimico":
			_mimic()
		_:
			kind = "lobo"
			_wolf(look)
	var rank := 1.35 if look.get("comandante", false) else (1.15 if look.get("capitan", false) else 1.0)
	root.scale = Vector3.ONE * rank * float({"rata": 1.3, "serpiente": 1.1}.get(kind, 1.0))
	_rank_marks(look)
	for node in [root, body, head, jaw, tail, lid]:
		if node:
			_keep(node)
	for leg in legs:
		_keep(leg["n"])
	for wing in wings:
		_keep(wing["n"])
		_keep(wing["tip"])
	for s in segments:
		_keep(s)
	_scars(look.get("cicatrices", []))
	play("Idle")
	_process(0.0)


# --- interfaz común con model.gd ---

func equip(_weapon_id: String, _player_shield: bool) -> void:
	pass  # las bestias pelean con lo puesto


func play(anim: String, speed := 1.0) -> void:
	if current != anim:
		current = anim
		_anim_t = 0.0
	_speed = speed
	_pose = ""


func replay() -> void:
	current = ""
	_pose = ""


func attack_pose(_weapon_id: String, step: int, t: float, windup: float, active: float, recovery: float) -> void:
	current = "ataque"
	_pose = "ataque"
	_step = step
	_times = [t, maxf(windup, 0.01), maxf(active, 0.01), maxf(recovery, 0.01)]
	woken = true


func attack_pose_move(_move: Dictionary, t: float, windup: float, active: float, recovery: float) -> void:
	attack_pose("", 0, t, windup, active, recovery)


func charge_pose(_move: Dictionary, k: float) -> void:
	current = "carga"
	_pose = "carga"
	_charge = clampf(k, 0.0, 1.0)


func special_pose(special_id: String, state_t: float) -> void:
	current = "especial"
	_pose = "especial"
	_special = special_id
	_times[0] = state_t
	woken = true


func overlay(hurt: bool, telegraph: bool, unblockable := false, extra := "") -> void:
	var mat: Material = null
	if hurt:
		mat = _flat(Color(1, 1, 1, 0.6))
	elif telegraph:
		mat = _flat(Color(0.72, 0.15, 1.0, 0.55) if unblockable else Color(1.0, 0.15, 0.05, 0.4))
	else:
		match extra:
			"cargado":
				mat = _flat(Color(1.0, 0.8, 0.2, 0.45))
			"furia":
				mat = _flat(Color(1.0, 0.1, 0.0, 0.28))
			"veneno":
				mat = _flat(Color(0.35, 0.95, 0.2, 0.3))
			"fuego":
				mat = _flat(Color(1.0, 0.45, 0.05, 0.35))
	for m in meshes:
		m.material_overlay = mat


func set_ghost(on: bool) -> void:
	if on == _ghost:
		return
	_ghost = on
	for m in meshes:
		_apply_ghost(m)


## Cada arma deja una marca distinta y visible.
func _scars(scars: Array) -> void:
	if not head:
		return
	var red := _mat(Color(0.85, 0.03, 0.06), 0.9)
	var black := _mat(Color(0.03, 0.03, 0.04))
	var cloth := _mat(Color(0.93, 0.9, 0.8))
	var c := _head_center
	var h := _head_size * 0.5
	for s in scars:
		var id := str(s)
		if _scarred.has(id) or meshes.size() > MAX_MESHES - 2:
			continue
		_scarred[id] = true
		match id:
			"espada":  # tajo cruzando la cara
				_box(head, Vector3(0.07, h.y * 2.1, 0.05), c + Vector3(h.x * 0.35, 0.02, -h.z - 0.01), red, Vector3(0, 0, 38))
				_box(head, Vector3(0.05, 0.05, h.z * 1.5), c + Vector3(h.x * 0.3, h.y + 0.01, -h.z * 0.2), red, Vector3(0, 30, 0))
			"martillo":  # cabeza vendada
				_box(head, Vector3(h.x * 2.12, h.y * 0.34, h.z * 2.12), c + Vector3(0, h.y * 0.5, 0), cloth, Vector3(0, 0, 9))
				_box(head, Vector3(h.x * 0.5, h.y * 0.34, 0.05), c + Vector3(-h.x * 0.4, h.y * 0.45, -h.z * 1.1), red)
			"lanza":  # parche en un ojo
				_box(head, Vector3(h.x * 0.6, h.y * 0.55, 0.07), c + Vector3(-h.x * 0.55, h.y * 0.25, -h.z - 0.02), black)
				_box(head, Vector3(h.x * 2.1, 0.05, 0.05), c + Vector3(0, h.y * 0.5, -h.z), black, Vector3(0, 0, -16))
			_:  # las demás armas: cortes en el lomo
				var tilt := 25.0 + float(id.length() % 4) * 18.0
				var side := 1.0 if _scarred.size() % 2 == 0 else -1.0
				for i in 2:
					_box(body, Vector3(0.05, _flank.y * 0.1 + 0.3, 0.06),
						Vector3(side * _flank.x, _flank.y, _flank.z - 0.14 + i * 0.26), red, Vector3(tilt, 0, 0))


# --- animación ---

func _process(delta: float) -> void:
	if not root:
		return
	_clock += delta
	_anim_t += delta
	for entry in _rest:
		entry[0].transform = entry[1]
	var dead := current == "Death_A"
	_air = move_toward(_air, 0.0 if dead else altitude, delta * 10.0)
	if kind == "cuervo":
		_wings_pose(dead)
	var gait: float = {"oso": 0.7, "rata": 1.7, "arana": 1.3, "mimico": 0.9, "jabali": 1.1}.get(kind, 1.0)
	match current:
		"Death_A":
			_die_pose()
		"Hit_A":
			var shake := sin(_anim_t * 38.0)
			root.position.x += shake * 0.08
			root.rotation.z += shake * 0.06
			if head:
				head.rotation.x -= 0.35
				head.rotation.z += sin(_anim_t * 11.0) * 0.3
		"Walking_A", "Walking_Backwards":
			_cycle += delta * 8.0 * gait * _speed
			_walk(0.5, false)
			woken = true
		"Running_A", "Running_Strafe_Left", "Running_Strafe_Right":
			_cycle += delta * 12.0 * gait * maxf(_speed, 0.8)
			_walk(0.8, true)
			woken = true
		"Dodge_Forward", "Dodge_Backward", "Dodge_Left", "Dodge_Right":
			root.position.y += sin(minf(_anim_t / 0.4, 1.0) * PI) * 0.45
			_tuck(0.7)
			woken = true
		"Block_Hit", "Block_Attack", "Blocking":
			root.position.z += 0.12
			if head:
				head.rotation.x -= 0.3
		_:
			match _pose:
				"ataque":
					_attack()
				"especial":
					_special_move()
				"carga":
					_crouch(_charge)
				_:
					_idle()
	if kind == "mimico":
		for node in hidden_asleep:
			node.visible = woken
		if not woken:
			body.position.y -= 0.2  # sin patas, se asienta como un cofre cualquiera
	if not dead:
		root.position.y += _air + (sin(_clock * 4.5) * 0.12 if _air > 0.5 else 0.0)


func _idle() -> void:
	var breath := sin(_clock * 2.4)
	body.scale = Vector3.ONE * (1.0 + breath * 0.012)
	if tail:
		tail.rotation.y += sin(_clock * 2.0) * 0.25
	if head:
		head.rotation.y += sin(_clock * 0.9) * 0.18
		head.rotation.x += breath * 0.03
	match kind:
		"serpiente":
			_slither(_clock * 2.0, 0.07)
			jaw.rotation.x -= maxf(sin(_clock * 3.1), 0.0) * 0.12
		"mimico":
			if woken:  # respira abriendo y cerrando la boca
				lid.rotation.x += 0.35 + sin(_clock * 3.0) * 0.18
		"arana":
			for leg in legs:
				leg["n"].rotation.z += sin(_clock * 3.0 + leg["i"] * 1.7) * 0.04 * leg["s"]


func _walk(amp: float, running: bool) -> void:
	match kind:
		"serpiente":
			_slither(_cycle, 0.24)
		"arana":
			for leg in legs:
				var phase := PI * float((int(leg["i"]) + (0 if leg["s"] > 0.0 else 1)) % 2)
				leg["n"].rotation.y += sin(_cycle + phase) * 0.28
				leg["n"].rotation.z += maxf(cos(_cycle + phase), 0.0) * 0.3 * leg["s"]
		"cuervo":
			if _air < 0.3:  # en el suelo anda a saltitos
				root.position.y += absf(sin(_cycle * 0.5)) * 0.15
		"mimico":
			var hop := absf(sin(_cycle * 0.5))
			root.position.y += hop * 0.35
			lid.rotation.x += 0.25 + hop * 0.6
			for leg in legs:
				leg["n"].rotation.x += sin(_cycle + (0.0 if leg["s"] > 0.0 else PI)) * 0.7
		_:
			for leg in legs:
				var phase := 0.0
				if running:  # galope: las de delante juntas, las de atrás después
					phase = (0.0 if leg["front"] else PI) + (0.0 if leg["s"] > 0.0 else 0.35)
				else:  # al paso: en diagonal
					phase = 0.0 if (leg["front"] == (leg["s"] > 0.0)) else PI
				leg["n"].rotation.x += sin(_cycle + phase) * amp
			root.position.y += absf(sin(_cycle)) * (0.12 if running else 0.04)
			if running:
				root.rotation.x += sin(_cycle) * 0.06
			if tail:
				tail.rotation.y += sin(_cycle * 0.5) * 0.3
			if head:
				head.rotation.x -= sin(_cycle * 2.0) * 0.05


func _attack() -> void:
	var t: float = _times[0]
	var load_k := ease(clampf(t / _times[1], 0.0, 1.0), 0.45)
	var hit := clampf((t - _times[1]) / _times[2], 0.0, 1.0)
	var back := clampf((t - _times[1] - _times[2]) / _times[3], 0.0, 1.0)
	var push := -load_k
	if t >= _times[1] + _times[2]:
		push = 1.0 - back
	elif t >= _times[1]:
		push = lerpf(-1.0, 1.0, hit)
	var open := load_k * (1.0 - hit)
	var forth := maxf(push, 0.0)
	match kind:
		"oso":  # zarpazo: una pata arriba y abajo, alternando
			var side := 1.0 if _step % 2 == 0 else -1.0
			_rear(maxf(-push, 0.0) * 0.35, 0.65)
			for leg in legs:
				if leg["front"] and leg["s"] == side:
					leg["n"].rotation.x += open * 2.2 + forth * 0.5
					leg["n"].rotation.z += side * (open * 0.5 - forth * 0.6)
			root.position.z -= forth * 0.3
			head.rotation.x -= forth * 0.3
			jaw.rotation.x -= open * 0.6
		"jabali":  # cornada: agacha y lanza la cabeza hacia arriba
			head.rotation.x += -maxf(-push, 0.0) * 0.6 + forth * 0.7
			root.position.z -= push * 0.35
			root.rotation.x += forth * 0.08
		"serpiente":
			_lunge(maxf(-push, 0.0) * -0.3 + forth * 1.1)
			jaw.rotation.x -= open * 0.9
		"mimico":  # mordisco enorme
			lid.rotation.x += open * 1.6
			root.position.z -= push * 0.45
			root.rotation.x -= forth * 0.15
		"arana":
			_rear(maxf(-push, 0.0) * 0.4, 0.5)
			root.position.z -= push * 0.35
			for leg in legs:
				if leg["i"] == 0:
					leg["n"].rotation.z += open * 0.9 * leg["s"]
		"cuervo":  # picotazo
			head.rotation.x += maxf(-push, 0.0) * 0.6 - forth * 0.9
			jaw.rotation.x -= open * 0.7
			root.position.z -= push * 0.25
		_:  # lobo y rata: mordisco a fondo
			root.position.z -= push * (0.3 if kind == "rata" else 0.4)
			root.position.y += forth * 0.12
			head.rotation.x += maxf(-push, 0.0) * 0.45 - forth * 0.35
			if jaw:
				jaw.rotation.x -= open * 0.85


func _special_move() -> void:
	var t: float = _times[0]
	var w := maxf(special_warn, 0.05)
	var load_k := ease(clampf(t / w, 0.0, 1.0), 0.45)
	var after := t - w
	match _special:
		"brinco":
			if after < 0.0:
				_crouch(load_k)
				root.position.x += sin(t * 30.0) * 0.03 * load_k
			elif after < 0.4:
				var k := after / 0.4
				root.rotation.x += lerpf(0.35, -0.35, k)
				for leg in legs:
					leg["n"].rotation.x += 0.9 if leg["front"] else -0.9
				if jaw:
					jaw.rotation.x -= 0.7
				if lid:
					lid.rotation.x += 1.4
			else:
				_crouch(maxf(1.0 - (after - 0.4) / 0.3, 0.0))
		"aullido", "despertar":
			if kind == "mimico":  # despertar: se sacude, saca las patas y abre la boca
				root.position.x += sin(t * 45.0) * 0.07 * (1.0 - clampf(t / 0.9, 0.0, 1.0))
				root.position.y += sin(clampf(t / 0.6, 0.0, 1.0) * PI) * 0.5
				lid.rotation.x += clampf(t / 0.35, 0.0, 1.0) * 1.5
			else:
				var up := clampf(t / 0.35, 0.0, 1.0)
				_rear(up * 0.3, 0.5)
				head.rotation.x += up * 0.9 + sin(t * 18.0) * 0.04
				jaw.rotation.x -= up * 0.7
		"zarpazo":
			var down := clampf(after / 0.12, 0.0, 1.0)
			var up := load_k * (1.0 - down)
			_rear(up * 0.6, 0.65)
			for leg in legs:
				if leg["front"]:
					leg["n"].rotation.x += up * 1.8 + down * 0.3
			head.rotation.x -= down * 0.4
			jaw.rotation.x -= load_k * 0.7
			root.position.z -= down * 0.4
		"rugido":
			var stand := load_k * (1.0 - clampf((after - 0.5) / 0.3, 0.0, 1.0))
			_rear(stand * 1.05, 0.65)
			for leg in legs:
				if leg["front"]:
					leg["n"].rotation.x += stand * 0.7
					leg["n"].rotation.z += stand * 0.5 * leg["s"]
			head.rotation.x -= stand * 0.4
			jaw.rotation.x -= stand * 1.0
			root.position.x += sin(t * 40.0) * 0.04 * stand
		"embiste":
			head.rotation.x -= load_k * 0.55
			if after < 0.0:  # escarba antes de arrancar
				root.position.z += load_k * 0.25
				for leg in legs:
					if leg["front"] and leg["s"] > 0.0:
						leg["n"].rotation.x += -0.2 + sin(t * 17.0) * 0.6
			elif after < 0.9:
				_cycle = after * 24.0
				for leg in legs:
					leg["n"].rotation.x += sin(_cycle + (0.0 if leg["front"] else PI)) * 1.0
				root.rotation.x += sin(_cycle) * 0.08
		"telarana":
			var shot := clampf(after / 0.15, 0.0, 1.0)
			_rear(load_k * (1.0 - shot) * 0.55, 0.6)
			for leg in legs:
				if leg["i"] == 0:
					leg["n"].rotation.z += load_k * (1.0 - shot) * 1.0 * leg["s"]
			root.position.z += sin(shot * PI) * 0.3
		"picado":
			if after < 0.0:
				root.rotation.x += load_k * 0.35
				jaw.rotation.x -= load_k * 0.8
			elif after < 0.22:
				root.rotation.x -= 0.8
			elif after < 1.5:  # posado y aturdido por el golpe
				head.rotation.x -= 0.5 + sin(t * 9.0) * 0.12
				head.rotation.z += sin(t * 6.0) * 0.2
		"latigazo":
			if after < 0.0:  # se recoge
				_lunge(-load_k * 0.7)
				head.position.y += load_k * 0.35
				jaw.rotation.x -= load_k * 0.9
				_slither(t * 26.0, 0.1)
			else:
				_lunge(lerpf(-0.7, 3.6, clampf(after / 0.1, 0.0, 1.0)) if after < 0.3 else maxf(3.6 * (1.0 - (after - 0.3) / 0.35), 0.0))
		_:
			_crouch(load_k)


func _die_pose() -> void:
	var k := ease(clampf(_anim_t / 0.6, 0.0, 1.0), 2.0)
	root.position.y -= position.y * k  # si murió en el aire, cae
	root.position.y += _air * (1.0 - k)
	match kind:
		"arana":  # patas arriba y encogidas
			root.rotation.z += PI * k
			root.position.y += 1.1 * k * root.scale.y
			for leg in legs:
				leg["n"].rotation.z += 0.7 * leg["s"] * k
		"serpiente":
			head.position.y = lerpf(head.position.y, 0.18, k)
			head.rotation.z += 1.3 * k
			for i in segments.size():
				segments[i].position.y = lerpf(segments[i].position.y, segments[i].scale.y * 0.5, k)
				segments[i].position.x += sin(i * 0.9) * 0.3 * k
		"mimico":
			woken = true
			lid.rotation.x += 2.0 * k
			root.rotation.z += 0.25 * k
			root.position.y -= 0.18 * k
		_:  # se desploma de costado
			var half: float = {"oso": 0.6, "jabali": 0.45, "rata": 0.18, "cuervo": 0.32}.get(kind, 0.3)
			root.rotation.z += PI / 2.0 * k
			root.position.x += _flank.y * 0.5 * k * root.scale.x
			root.position.y += half * k * root.scale.y
			if jaw:
				jaw.rotation.x -= 0.4 * k
			if head:
				head.rotation.x -= 0.2 * k


## Levanta el cuerpo por delante girando sobre las patas traseras (en z = `back`).
func _rear(angle: float, back: float) -> void:
	var pivot := Vector3(0, 0, back * root.scale.z)
	root.rotation.x += angle
	root.position += pivot - Basis(Vector3.RIGHT, angle) * pivot


func _crouch(k: float) -> void:
	root.position.y -= 0.22 * k * (0.4 if kind == "rata" else 1.0)
	if head:
		head.rotation.x -= 0.25 * k
	if tail:
		tail.rotation.x -= 0.4 * k
	if lid:
		lid.rotation.x += 0.7 * k
	for leg in legs:
		leg["n"].rotation.x += (0.5 if leg["front"] else -0.5) * k


func _tuck(k: float) -> void:
	for leg in legs:
		leg["n"].rotation.x += (-0.6 if leg["front"] else 0.6) * k


func _slither(phase: float, amount: float) -> void:
	for i in segments.size():
		segments[i].position.x += sin(phase - i * 0.75) * amount * minf(0.35 + i * 0.15, 1.0)
	head.position.x += sin(phase) * amount * 0.35


## Estira la serpiente hacia delante (negativo: se recoge).
func _lunge(reach: float) -> void:
	head.position.z -= reach
	head.position.y -= maxf(reach, 0.0) * 0.1
	var n := float(segments.size())
	for i in segments.size():
		var k := maxf(1.0 - i / (n * 0.8), 0.0)
		segments[i].position.z -= reach * k
		if k > 0.0:  # cada tramo se alarga para que no se corte el cuerpo
			segments[i].scale.z += maxf(reach, 0.0) / (n * 0.8)
		segments[i].position.y *= 1.0 - clampf(reach / 3.6, 0.0, 1.0) * 0.4


func _wings_pose(dead: bool) -> void:
	var flying := _air > 0.35 and not dead
	var diving: bool = _pose == "especial" and _times[0] >= special_warn and _times[0] < special_warn + 0.22
	var raised: bool = _pose == "especial" and _times[0] < special_warn
	for wing in wings:
		var s: float = wing["s"]
		var n: Node3D = wing["n"]
		var tip: Node3D = wing["tip"]
		if diving:  # plegadas hacia atrás
			n.rotation.y -= s * 1.0
			n.rotation.z += s * 0.5
		elif flying:
			var beat := sin(_clock * (16.0 if raised else 9.0))
			n.rotation.z += s * (beat * 0.6 + (0.45 if raised else 0.08))
			tip.rotation.z += s * sin(_clock * (16.0 if raised else 9.0) - 0.9) * 0.45
		elif dead:
			n.rotation.z += s * 0.2
		else:  # posado: alas a medio abrir
			n.rotation.y -= s * 0.55
			n.rotation.z -= s * 0.25
			tip.rotation.y -= s * 0.7


# --- construcción ---

func _fur(look: Dictionary, color: Color) -> Color:
	return look.get("tinte", color)


func _wolf(look: Dictionary) -> void:
	var fur := _fur(look, Color(0.46, 0.48, 0.54))
	var coat := _mat(fur)
	var dark := _mat(fur.darkened(0.4))
	var pale := _mat(fur.lightened(0.45))
	_ball(body, Vector3(0.56, 0.58, 1.2), Vector3(0, 0.88, 0.14), coat)
	_ball(body, Vector3(0.68, 0.74, 0.66), Vector3(0, 0.94, -0.32), coat)
	_ball(body, Vector3(0.46, 0.4, 0.7), Vector3(0, 0.74, -0.18), pale)
	_ball(body, Vector3(0.34, 0.24, 1.0), Vector3(0, 1.16, 0.02), dark)  # lomo
	_quad_legs(0.22, -0.42, 0.52, 0.82, 0.14, dark, coat)
	head = _pivot(body, Vector3(0, 1.08, -0.56))
	_limb(head, Vector3(0, -0.14, 0.1), Vector3(0, 0.16, -0.2), 0.19, coat)
	_box(head, Vector3(0.42, 0.36, 0.38), Vector3(0, 0.24, -0.3), coat)
	_box(head, Vector3(0.22, 0.17, 0.36), Vector3(0, 0.19, -0.64), pale)
	_box(head, Vector3(0.13, 0.11, 0.09), Vector3(0, 0.25, -0.84), _mat(Color(0.03, 0.03, 0.04)))
	jaw = _pivot(head, Vector3(0, 0.08, -0.46))
	_box(jaw, Vector3(0.18, 0.07, 0.34), Vector3(0, -0.02, -0.17), dark)
	for x in [-0.07, 0.07]:
		_cone(jaw, 0.03, 0.0, 0.11, Vector3(x, 0.05, -0.3), _mat(Color(0.96, 0.95, 0.88)))
	var eye := _mat(Color(1.0, 0.72, 0.1), 3.0)
	for x in [-0.13, 0.13]:
		_cone(head, 0.11, 0.0, 0.3, Vector3(x * 1.1, 0.54, -0.22), dark, Vector3(-8, 0, -x * 90.0))
		_box(head, Vector3(0.08, 0.06, 0.04), Vector3(x, 0.31, -0.5), eye)
	tail = _pivot(body, Vector3(0, 1.0, 0.68))
	_limb(tail, Vector3.ZERO, Vector3(0, 0.12, 0.46), 0.13, coat)
	_limb(tail, Vector3(0, 0.12, 0.46), Vector3(0, 0.06, 0.82), 0.09, dark)
	_head_center = Vector3(0, 0.24, -0.3)
	_head_size = Vector3(0.42, 0.36, 0.4)
	_flank = Vector3(0.34, 0.95, 0.0)


func _bear(look: Dictionary) -> void:
	var fur := _fur(look, Color(0.36, 0.2, 0.09))
	var coat := _mat(fur)
	var dark := _mat(fur.darkened(0.35))
	var muzzle := _mat(fur.lightened(0.35))
	var claw := _mat(Color(0.92, 0.88, 0.74))
	_ball(body, Vector3(1.3, 1.25, 1.9), Vector3(0, 1.18, 0.18), coat)
	_ball(body, Vector3(1.2, 1.15, 1.0), Vector3(0, 1.45, -0.38), coat)  # joroba
	for front in [true, false]:
		for s in [-1.0, 1.0]:
			var leg := _pivot(body, Vector3(s * 0.48, 1.08, -0.56 if front else 0.72))
			_limb(leg, Vector3.ZERO, Vector3(0, -0.92, 0), 0.23, coat)
			_box(leg, Vector3(0.42, 0.2, 0.52), Vector3(0, -0.98, -0.08), dark)
			_box(leg, Vector3(0.36, 0.07, 0.16), Vector3(0, -1.04, -0.39), claw)
			legs.append({"n": leg, "s": s, "front": front, "i": legs.size()})
	head = _pivot(body, Vector3(0, 1.6, -0.82))
	_ball(head, Vector3(0.8, 0.74, 0.72), Vector3(0, 0.08, -0.28), coat)
	_box(head, Vector3(0.4, 0.26, 0.38), Vector3(0, 0.0, -0.66), muzzle)
	_box(head, Vector3(0.2, 0.14, 0.1), Vector3(0, 0.1, -0.87), _mat(Color(0.04, 0.03, 0.03)))
	jaw = _pivot(head, Vector3(0, -0.16, -0.46))
	_box(jaw, Vector3(0.32, 0.11, 0.38), Vector3(0, -0.02, -0.19), dark)
	for x in [-0.12, 0.12]:
		_cone(jaw, 0.04, 0.0, 0.14, Vector3(x, 0.08, -0.33), claw)
	var eye := _mat(Color(1.0, 0.45, 0.08), 2.5)
	for x in [-0.28, 0.28]:
		_ball(head, Vector3(0.27, 0.27, 0.14), Vector3(x, 0.48, -0.16), dark)  # orejas
		_box(head, Vector3(0.09, 0.07, 0.04), Vector3(x * 0.65, 0.2, -0.635), eye)
	_ball(body, Vector3(0.3, 0.3, 0.3), Vector3(0, 1.42, 1.1), dark)
	_head_center = Vector3(0, 0.08, -0.28)
	_head_size = Vector3(0.8, 0.72, 0.7)
	_flank = Vector3(0.68, 1.35, 0.05)


func _boar(look: Dictionary) -> void:
	var fur := _fur(look, Color(0.36, 0.22, 0.17))
	var coat := _mat(fur)
	var dark := _mat(fur.darkened(0.55))
	var ivory := _mat(Color(0.97, 0.94, 0.82), 0.25)
	var pink := _mat(Color(0.75, 0.45, 0.42))
	_ball(body, Vector3(0.9, 0.95, 1.55), Vector3(0, 0.8, 0.2), coat)
	_ball(body, Vector3(1.06, 1.12, 0.9), Vector3(0, 0.9, -0.3), coat)
	for i in 5:  # cresta de cerdas
		_cone(body, 0.11, 0.0, 0.34, Vector3(0, 1.52 - i * 0.07, -0.46 + i * 0.28), dark, Vector3(28, 0, 0))
	_quad_legs(0.32, -0.38, 0.6, 0.6, 0.14, coat, dark)
	head = _pivot(body, Vector3(0, 0.9, -0.66))
	_ball(head, Vector3(0.68, 0.68, 0.72), Vector3(0, -0.04, -0.24), coat)
	_cone(head, 0.23, 0.18, 0.4, Vector3(0, -0.14, -0.64), dark, Vector3(-90, 0, 0))
	_cone(head, 0.18, 0.18, 0.07, Vector3(0, -0.14, -0.87), pink, Vector3(-90, 0, 0))
	var eye := _mat(Color(1.0, 0.1, 0.05), 3.0)
	for x in [-0.22, 0.22]:
		# colmillos: salen de los lados del hocico y se curvan hacia arriba
		_limb(head, Vector3(x * 0.8, -0.26, -0.6), Vector3(x * 1.7, -0.2, -0.82), 0.06, ivory)
		_cone(head, 0.055, 0.0, 0.34, Vector3(x * 1.75, -0.04, -0.85), ivory, Vector3(-8, 0, -x * 50.0))
		_cone(head, 0.12, 0.0, 0.3, Vector3(x * 1.2, 0.33, -0.12), dark, Vector3(0, 0, -x * 130.0))
		_box(head, Vector3(0.08, 0.06, 0.05), Vector3(x * 0.8, 0.08, -0.575), eye)
	tail = _pivot(body, Vector3(0, 1.0, 0.95))
	_limb(tail, Vector3.ZERO, Vector3(0, -0.25, 0.22), 0.05, dark)
	_head_center = Vector3(0, -0.04, -0.24)
	_head_size = Vector3(0.68, 0.66, 0.7)
	_flank = Vector3(0.52, 0.95, 0.0)


func _rat(look: Dictionary) -> void:
	var fur := _fur(look, Color(0.42, 0.34, 0.3))
	var coat := _mat(fur)
	var pink := _mat(Color(0.86, 0.52, 0.52), 0.15)
	_ball(body, Vector3(0.48, 0.42, 0.8), Vector3(0, 0.3, 0.06), coat)
	_ball(body, Vector3(0.52, 0.48, 0.46), Vector3(0, 0.33, 0.24), coat)
	for front in [true, false]:
		for s in [-1.0, 1.0]:
			var leg := _pivot(body, Vector3(s * 0.19, 0.22, -0.18 if front else 0.3))
			_box(leg, Vector3(0.09, 0.22, 0.15), Vector3(0, -0.11, -0.03), pink)
			legs.append({"n": leg, "s": s, "front": front, "i": legs.size()})
	head = _pivot(body, Vector3(0, 0.36, -0.3))
	_cone(head, 0.18, 0.04, 0.46, Vector3(0, 0, -0.2), coat, Vector3(-90, 0, 0))
	_ball(head, Vector3(0.1, 0.09, 0.09), Vector3(0, 0, -0.45), pink)
	jaw = _pivot(head, Vector3(0, -0.07, -0.16))
	_box(jaw, Vector3(0.1, 0.04, 0.22), Vector3(0, -0.02, -0.11), pink)
	_box(jaw, Vector3(0.06, 0.08, 0.03), Vector3(0, 0.03, -0.2), _mat(Color(0.95, 0.85, 0.4)))
	var eye := _mat(Color(1.0, 0.08, 0.04), 4.0)
	for x in [-0.14, 0.14]:
		_ball(head, Vector3(0.24, 0.24, 0.07), Vector3(x * 1.15, 0.19, -0.04), pink)  # orejas
		_ball(head, Vector3(0.08, 0.08, 0.08), Vector3(x * 0.7, 0.08, -0.25), eye)
	tail = _pivot(body, Vector3(0, 0.3, 0.45))
	_limb(tail, Vector3.ZERO, Vector3(0.06, -0.14, 0.3), 0.055, pink)
	_limb(tail, Vector3(0.06, -0.14, 0.3), Vector3(-0.07, -0.24, 0.58), 0.04, pink)
	_limb(tail, Vector3(-0.07, -0.24, 0.58), Vector3(0.05, -0.22, 0.86), 0.025, pink)
	_head_center = Vector3(0, 0.02, -0.14)
	_head_size = Vector3(0.28, 0.24, 0.32)
	_flank = Vector3(0.26, 0.36, 0.1)


func _spider(look: Dictionary) -> void:
	var shell := _fur(look, Color(0.16, 0.11, 0.18))
	var coat := _mat(shell)
	var joint := _mat(shell.lightened(0.18))
	var red := _mat(Color(0.95, 0.08, 0.04), 1.6)
	_ball(body, Vector3(0.66, 0.46, 0.72), Vector3(0, 0.62, -0.24), coat)
	_ball(body, Vector3(1.0, 0.86, 1.15), Vector3(0, 0.82, 0.62), coat)
	_box(body, Vector3(0.22, 0.05, 0.5), Vector3(0, 1.25, 0.62), red)  # la marca roja
	_box(body, Vector3(0.48, 0.05, 0.14), Vector3(0, 1.245, 0.62), red)
	var yaws := [52.0, 18.0, -16.0, -48.0]
	for s in [-1.0, 1.0]:
		for i in 4:
			var leg := _pivot(body, Vector3(s * 0.24, 0.62, -0.42 + i * 0.16))
			leg.rotation_degrees.y = s * yaws[i]
			var knee := Vector3(s * 0.66, 0.46, 0)
			_limb(leg, Vector3.ZERO, knee, 0.075, joint)
			_limb(leg, knee, Vector3(s * 1.14, -0.6, 0), 0.05, coat)
			legs.append({"n": leg, "s": s, "front": i < 2, "i": i})
	head = _pivot(body, Vector3(0, 0.66, -0.56))
	for x in [-0.1, 0.1]:
		_ball(head, Vector3(0.14, 0.14, 0.1), Vector3(x, 0.1, -0.02), red)
		_ball(head, Vector3(0.08, 0.08, 0.06), Vector3(x * 2.1, 0.06, 0.04), red)
		_cone(head, 0.07, 0.0, 0.3, Vector3(x, -0.17, -0.02), _mat(Color(0.85, 0.82, 0.7)), Vector3(180, 0, x * 130.0))
	_head_center = Vector3(0, 0.02, 0.08)
	_head_size = Vector3(0.42, 0.3, 0.2)
	_flank = Vector3(0.5, 0.82, 0.62)


func _crow(look: Dictionary) -> void:
	var black := _fur(look, Color(0.09, 0.09, 0.14))
	var coat := _mat(black)
	var sheen := _mat(black.lightened(0.16))
	var horn := _mat(Color(0.95, 0.66, 0.1), 0.3)
	_ball(body, Vector3(0.68, 0.64, 1.15), Vector3(0, 0.74, 0.05), coat)
	_ball(body, Vector3(0.56, 0.56, 0.56), Vector3(0, 0.82, -0.3), sheen)
	head = _pivot(body, Vector3(0, 1.0, -0.46))
	_ball(head, Vector3(0.5, 0.48, 0.52), Vector3(0, 0.14, -0.14), coat)
	_cone(head, 0.14, 0.0, 0.52, Vector3(0, 0.15, -0.62), horn, Vector3(-90, 0, 0))
	jaw = _pivot(head, Vector3(0, 0.04, -0.34))
	_cone(jaw, 0.08, 0.0, 0.38, Vector3(0, -0.01, -0.18), horn, Vector3(-90, 0, 0))
	var eye := _mat(Color(1.0, 0.08, 0.04), 4.0)
	for x in [-0.19, 0.19]:
		_ball(head, Vector3(0.11, 0.11, 0.11), Vector3(x, 0.24, -0.3), eye)
	tail = _pivot(body, Vector3(0, 0.74, 0.55))
	for x in [-1.0, 0.0, 1.0]:
		_box(tail, Vector3(0.2, 0.05, 0.7), Vector3(x * 0.19, -absf(x) * 0.015, 0.3), coat, Vector3(0, x * 17.0, 0))
	for s in [-1.0, 1.0]:
		var wing := _pivot(body, Vector3(s * 0.28, 0.94, -0.08))
		_box(wing, Vector3(0.82, 0.08, 0.64), Vector3(s * 0.4, 0, 0.04), coat)
		var tip := _pivot(wing, Vector3(s * 0.8, 0, 0))
		_box(tip, Vector3(0.62, 0.05, 0.5), Vector3(s * 0.3, 0, 0.04), sheen)
		for i in 3:  # plumas de la punta
			_box(tip, Vector3(0.5 - i * 0.05, 0.035, 0.13), Vector3(s * (0.76 - i * 0.07), 0, -0.14 + i * 0.19), coat,
				Vector3(0, -s * i * 13.0, 0))
		wings.append({"n": wing, "tip": tip, "s": s})
		var leg := _pivot(body, Vector3(s * 0.18, 0.5, 0.1))
		_limb(leg, Vector3.ZERO, Vector3(0, -0.45, -0.04), 0.045, horn)
		_box(leg, Vector3(0.2, 0.06, 0.3), Vector3(0, -0.47, -0.1), horn)
		legs.append({"n": leg, "s": s, "front": false, "i": legs.size()})
	_head_center = Vector3(0, 0.14, -0.14)
	_head_size = Vector3(0.46, 0.46, 0.48)
	_flank = Vector3(0.33, 0.76, 0.08)


func _snake(look: Dictionary) -> void:
	var skin := _fur(look, Color(0.22, 0.52, 0.16))
	var coat := _mat(skin)
	var band := _mat(skin.darkened(0.5))
	var belly := _mat(Color(0.88, 0.78, 0.3))
	# Cuello erguido y cuerpo arrastrado hacia atrás.
	var path := [Vector3(0, 0.72, -0.42), Vector3(0, 0.5, -0.24), Vector3(0, 0.3, -0.08), Vector3(0, 0.23, 0.16)]
	for i in 9:
		path.append(Vector3(0, 0.22 - i * 0.012, 0.42 + i * 0.25))
	for i in path.size():
		var thick := 0.44 if i < 6 else 0.44 - (i - 5) * 0.045
		var piece := _pivot(body, path[i])
		piece.scale = Vector3.ONE * thick
		_ball(piece, Vector3(1.0, 1.0, 1.2), Vector3.ZERO, band if i % 3 == 1 else coat)
		if i < 3:
			_ball(piece, Vector3(0.7, 0.7, 0.6), Vector3(0, -0.08, -0.34), belly)
		segments.append(piece)
	head = _pivot(body, Vector3(0, 0.92, -0.52))
	_ball(head, Vector3(0.5, 0.3, 0.62), Vector3(0, 0.06, -0.2), coat)
	_box(head, Vector3(0.09, 0.03, 0.34), Vector3(0, 0.215, -0.1), band)
	jaw = _pivot(head, Vector3(0, -0.04, -0.06))
	_ball(jaw, Vector3(0.36, 0.11, 0.46), Vector3(0, -0.04, -0.18), belly)
	var tongue := _mat(Color(0.95, 0.08, 0.15), 1.2)
	for x in [-0.045, 0.045]:
		_box(jaw, Vector3(0.035, 0.02, 0.34), Vector3(x, 0.0, -0.52), tongue, Vector3(0, -x * 350.0, 0))
		_cone(head, 0.03, 0.0, 0.16, Vector3(x * 2.6, -0.1, -0.42), _mat(Color(0.95, 0.94, 0.85)), Vector3(180, 0, 0))
	var eye := _mat(Color(1.0, 0.8, 0.05), 3.5)
	for x in [-0.17, 0.17]:
		_ball(head, Vector3(0.12, 0.11, 0.12), Vector3(x, 0.16, -0.32), eye)
	_head_center = Vector3(0, 0.06, -0.2)
	_head_size = Vector3(0.46, 0.3, 0.58)
	_flank = Vector3(0.24, 0.26, 0.4)


func _mimic() -> void:
	var wood := _mat(Color(0.33, 0.19, 0.09))
	var gold := _mat(Color(0.95, 0.72, 0.22), 0.5, 0.6)
	var ivory := _mat(Color(0.95, 0.92, 0.8), 0.2)
	var flesh := _mat(Color(0.85, 0.12, 0.2), 0.3)
	var dark := _mat(Color(0.18, 0.06, 0.08))
	# El mismo cofre de la fortaleza, con el frente hacia -Z.
	_box(body, Vector3(1.3, 0.6, 0.85), Vector3(0, 0.5, 0), wood)
	for x in [-0.5, 0.5]:
		_box(body, Vector3(0.12, 0.62, 0.89), Vector3(x, 0.51, 0), gold)
	lid = _pivot(body, Vector3(0, 0.8, 0.42))
	_box(lid, Vector3(1.3, 0.26, 0.85), Vector3(0, 0.13, -0.42), wood)
	for x in [-0.5, 0.5]:
		_box(lid, Vector3(0.12, 0.28, 0.89), Vector3(x, 0.14, -0.42), gold)
	_box(lid, Vector3(0.22, 0.24, 0.08), Vector3(0, 0.04, -0.87), gold)
	for i in 5:
		var x := -0.36 + i * 0.18
		hidden_asleep.append(_cone(body, 0.065, 0.0, 0.2, Vector3(x, 0.89, -0.38), ivory))
		hidden_asleep.append(_cone(lid, 0.065, 0.0, 0.2, Vector3(x + 0.09, -0.09, -0.8), ivory, Vector3(180, 0, 0)))
	hidden_asleep.append(_box(body, Vector3(1.1, 0.04, 0.68), Vector3(0, 0.815, 0), dark))
	hidden_asleep.append(_box(body, Vector3(0.36, 0.09, 0.6), Vector3(0, 0.86, -0.3), flesh, Vector3(4, 0, 0)))
	hidden_asleep.append(_box(body, Vector3(0.32, 0.09, 0.36), Vector3(0, 0.74, -0.72), flesh, Vector3(-38, 0, 0)))
	var eye := _mat(Color(1.0, 0.8, 0.1), 4.0)
	for x in [-0.28, 0.28]:
		hidden_asleep.append(_ball(lid, Vector3(0.17, 0.17, 0.12), Vector3(x, 0.14, -0.86), eye))
	for front in [true, false]:
		for s in [-1.0, 1.0]:
			var leg := _pivot(body, Vector3(s * 0.54, 0.24, -0.28 if front else 0.28))
			hidden_asleep.append(_limb(leg, Vector3.ZERO, Vector3(s * 0.14, -0.2, -0.08), 0.07, dark))
			legs.append({"n": leg, "s": s, "front": front, "i": legs.size()})
	head = lid
	_head_center = Vector3(0, 0.13, -0.42)
	_head_size = Vector3(1.3, 0.27, 0.86)
	_flank = Vector3(0.66, 0.55, 0.0)


## Cuatro patas: pivote arriba, caña y pezuña.
func _quad_legs(x: float, front_z: float, back_z: float, height: float, radius: float, upper: Material, foot: Material) -> void:
	for front in [true, false]:
		for s in [-1.0, 1.0]:
			var leg := _pivot(body, Vector3(s * x, height, front_z if front else back_z))
			_limb(leg, Vector3.ZERO, Vector3(0, -height + 0.08, 0), radius * 0.8, upper)
			_box(leg, Vector3(radius * 1.6, 0.13, radius * 2.2), Vector3(0, -height + 0.065, -0.05), foot)
			legs.append({"n": leg, "s": s, "front": front, "i": legs.size()})


## Los capitanes llevan collar de su color; los comandantes, corona.
func _rank_marks(look: Dictionary) -> void:
	var commander: bool = look.get("comandante", false)
	if not commander and not look.get("capitan", false):
		return
	var c := _head_center
	var h := _head_size * 0.5
	var color := _mat(look.get("color", Color(0.85, 0.2, 0.25)), 0.6)
	_box(head, Vector3(h.x * 2.2, 0.09, h.z * 0.5), c + Vector3(0, -h.y - 0.02, h.z * 0.5), color)
	if commander:
		var gold := _mat(Color(1.0, 0.76, 0.18), 0.5, 0.5)
		var top := c.y + h.y + 0.06
		_box(head, Vector3(h.x * 1.3, 0.1, 0.1), Vector3(0, top, c.z), gold)
		for i in 3:
			_cone(head, 0.055, 0.0, 0.24, Vector3((i - 1) * h.x * 0.55, top + 0.15, c.z), gold)


# --- piezas ---

func _keep(node: Node3D) -> void:
	_rest.append([node, node.transform])


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


func _track(mi: MeshInstance3D) -> MeshInstance3D:
	meshes.append(mi)
	mi.set_meta("material", mi.material_override)
	if _ghost:
		_apply_ghost(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return _track(Body.box(parent, size, pos, mat, rot))


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return _track(mi)


## Elipsoide: `size` son los diámetros.
func _ball(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	if not _sphere:
		_sphere = SphereMesh.new()
		_sphere.radius = 0.5
		_sphere.height = 1.0
		_sphere.radial_segments = 12
		_sphere.rings = 6
	var mi := _part(parent, _sphere, pos, mat)
	mi.scale = size
	return mi


func _cone(parent: Node3D, bottom: float, top: float, height: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 0
	var mi := _part(parent, mesh, pos, mat)
	mi.rotation_degrees = rot
	return mi


## Un tramo de miembro o cola entre dos puntos.
func _limb(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mi := _cone(parent, radius, radius * 0.75, from.distance_to(to) + radius, (from + to) / 2.0, mat)
	mi.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	return mi


static func _mat(color: Color, glow := 0.0, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s %s %s" % [color.to_html(), glow, metallic]
	if not _cache.has(key):
		var m := Body.material(color, glow)
		m.metallic = metallic
		_cache[key] = m
	return _cache[key]


static func _flat(color: Color) -> StandardMaterial3D:
	var key := "velo " + color.to_html()
	if not _cache.has(key):
		var m := Body.material(color)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cache[key] = m
	return _cache[key]


func _apply_ghost(mi: MeshInstance3D) -> void:
	var original: StandardMaterial3D = mi.get_meta("material")
	if not _ghost:
		mi.material_override = original
		return
	var key := "fantasma %d" % original.get_instance_id()
	if not _cache.has(key):
		var m: StandardMaterial3D = original.duplicate()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(original.albedo_color.lerp(Color(0.6, 0.7, 1.0), 0.5), 0.35)
		_cache[key] = m
	mi.material_override = _cache[key]
