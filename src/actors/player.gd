## El jugador: teclado y ratón + cámara en tercera persona.
extends "res://src/actors/fighter.gd"

const Costumes = preload("res://src/actors/boss_costumes.gd")
const LuxFx = preload("res://src/actors/luxfx.gd")
const SPINS := {"torbellino": 5, "onda": 1, "juicio": 2}  # vueltas completas
const Abilities = preload("res://src/actors/abilities.gd")
const Settings = preload("res://src/core/settings.gd")
const Fx = preload("res://src/world/fx.gd")
const Keys = preload("res://src/core/keys.gd")
const Body = preload("res://src/actors/body.gd")
const Foes = preload("res://src/core/foes.gd")
const SENSITIVITY := 0.003
const BUFFER := 0.25  # una pulsación algo adelantada no se pierde
const HOLD_TO_CHARGE := 0.3  # mantener atacar tanto empieza a cargar
## Color del nombre según el puesto en la sala, para distinguirse entre cuatro.
const NAME_COLORS := [Color(0.55, 0.85, 1.0), Color(0.6, 1.0, 0.6), Color(1.0, 0.75, 0.4), Color(0.85, 0.65, 1.0)]
const ELEMENT_COLORS := {"fuego": Color(1.0, 0.45, 0.1), "hielo": Color(0.5, 0.85, 1.0), "rayo": Color(0.95, 0.9, 0.35),
	"veneno": Color(0.45, 0.95, 0.25)}

var worn := {}  # lujos puestos: hueco -> id
# Ventanas para los combos sencillos: venías corriendo, acabas de esquivar o de bloquear.
var run_t := 0.0
var dodged_t := 0.0
var counter_t := 0.0
var riposte_t := 0.0  # acabas de parar un golpe
var step_t := 0.0  # acabas de esquivar
var frenzy := 0
var frenzy_t := 0.0
var cam_yaw := 0.0
var cam_pitch := -0.48
var rig: Node3D
var camera: Camera3D
var local := true  # tiene la cámara y el teclado de este PC
var remote := false  # lo maneja el amigo por la red
var remote_input := {"move": Vector3.ZERO, "sprint": false, "block": false, "yaw": 0.0, "hold": false}
var send: Callable  # en el PC del invitado las acciones viajan al anfitrión
var frozen := false  # hay un menú abierto en partida de dos
var fake_input := {}  # para las pruebas automáticas
const POISE := 1.4
var poise_t := 0.0
var hero := {}
var shake := 0.0  # temblor de cámara en los golpes pesados
var target  # enemigo fijado (o null)
var abilities := Abilities.new()
var boons: Array = []  # mejoras elegidas en este asalto
const WEAPON_SCALE := 0.9  # balance: las armas pegaban de más
var premium := 0  # elecciones en espera que vienen con rareza asegurada
var offer: Array = []  # tres mejoras (o artículos "$x" del mercader) esperando elección
var pending := 0  # ofertas en cola
var lifesteal := 0.0
var fury_mult := 1.0
var combo := 0  # golpes seguidos sin que te den
var combo_t := 0.0
var best_combo := 0
var perfect := 0  # esquivas en el último instante
var perfect_at := 0
var shown_cast := ""
var ghost_t := 0.0
var no_fury := false  # el golpe en curso es de una habilidad
var brain: Callable  # para pruebas automáticas: reemplaza al teclado
var rebirth := 0  # veces que aún puede esquivar la muerte
var weapons: Array = Weapons.BASIC.duplicate()  # las tres de las teclas 1-3
var slots: Array = ["onda", "remate", "embate", "saeta"]  # teclas de habilidades
var ash_mult := 1.0
var ash := 0  # ceniza ganada en este asalto
var chest_mult := 1.0
var discount := 0.0
var inheritance := 0  # mejoras de partida (La Forja)
var mastery := {}  # bajas por arma, para la maestría
var stats := {}  # lo hecho en este asalto, para logros
var element := ""  # "", "fuego", "hielo", "rayo" o "veneno"
var element_t := 0.0  # segundos que quedan; negativo = hasta acabar el nivel
var base_element := ""  # el del brasero: vuelve cuando se apaga el de una habilidad
var element_hits := 0
var bubble: MeshInstance3D  # el escudo, a la vista
var fury_light: OmniLight3D
var crows: Node3D  # la bandada, a la vista
var element_fx: CPUParticles3D
var element_shown := ""
var lag := 0.1  # retardo con el anfitrión (solo invitado)
var history: Array = []  # posiciones predichas: [segundo, posición]
var clock := 0.0
var burst_swing := -1  # golpe que ya estalló
var dodge_hit := {}
var buffered := ""
var buffered_dir := Vector3.ZERO
var buffered_t := 0.0
var hold_t := 0.0
var contra_ready := false  # tras un desvío (mejora Contraataque)
var sombra_t := 0.0  # tras esquivar (mejora Sombra veloz)
var venganza_t := 0.0
var relevo_t := 0.0
var guard_t := 8.0  # Guardián espectral
var roots_t := 1.0  # Raíces


func _ready() -> void:
	super()
	Looks.ring(self)
	if not worn.is_empty():
		var lux := LuxFx.new()
		add_child(lux)
		lux.setup(worn, 3.1)
	team = 0
	display_name = str(hero.get("nombre", "Tú"))
	max_hp = 120.0
	hp = max_hp
	base_speed = 5.4
	set_look({"cuerpo": "caballero", "color": Color(0.25, 0.55, 1.0), "heroe": hero})
	Costumes.wear_trophies(model, worn)  # sobre el modelo definitivo
	if not local:
		var label := Label3D.new()
		label.text = display_name
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 44
		label.outline_size = 12
		label.pixel_size = 0.008
		label.modulate = NAME_COLORS[int(net_id.trim_prefix("p")) % NAME_COLORS.size()]
		label.position.y = 2.7
		add_child(label)
		set_process(false)
		set_process_unhandled_input(false)
		return
	rig = Node3D.new()
	rig.top_level = true
	add_child(rig)
	var arm := SpringArm3D.new()
	arm.spring_length = 7.0
	arm.collision_mask = 1
	arm.margin = 0.3
	rig.add_child(arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 60.0  # con la niebla de run.gd no se ven las salas lejanas
	camera.near = 0.2  # más precisión a lo lejos: menos parpadeos entre cosas juntas
	arm.add_child(camera)
	camera.current = true
	_update_camera(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var speed: float = SENSITIVITY * Settings.get_value("sensibilidad") / 5.0
			cam_yaw -= event.relative.x * speed
			cam_pitch = clamp(cam_pitch - event.relative.y * speed, -1.2, 0.3)
		return
	if not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed or event.is_echo():
		return
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	_press(event)


func _press(event: InputEvent) -> void:
	# El botón de bloquear, en pleno ataque, da el golpe fuerte.
	if Keys.matches(event, "fuerte") or (state == "ataque" and Keys.matches(event, "bloquear")):
		act("fuerte")
	elif Keys.matches(event, "atacar"):
		act("atacar")
	elif Keys.matches(event, "esquivar"):
		act("esquivar", _input_dir())
	elif Keys.matches(event, "fijar"):
		act("fijar")
	elif Keys.matches(event, "frasco"):
		act("habilidad", "frasco")
	elif Keys.matches(event, "usar"):
		act("usar")
	else:
		for i in 4:
			if Keys.matches(event, "hab%d" % (i + 1)):
				act("habilidad", slots[i])
				return
		for i in 3:
			if Keys.matches(event, "arma%d" % (i + 1)):
				act("arma", i)
				return
			if Keys.matches(event, "mejora%d" % (i + 1)):
				act("mejora", i)
				return


## Una pulsación: aquí mismo, o enviada al anfitrión.
func act(action: String, arg = null) -> void:
	if send.is_valid():
		send.call(action, arg)
		return
	match action:
		"mejora":
			if arg is int:
				world.choose_boon(self, arg)
		"atacar":
			if not try_attack() and state != "ataque":
				_buffer("atacar")
		"fuerte":
			if not try_heavy() and state != "ataque":
				_buffer("fuerte")
		"esquivar":
			if arg is Vector3 and not try_dodge(arg):
				_buffer("esquivar", arg)
		"usar":
			world.use(self)
		"fijar":
			toggle_target()
		"habilidad":
			if arg is String and (arg == "frasco" or arg in slots):
				use_ability(arg)
		"arma":
			if arg is int and arg >= 0 and arg < weapons.size() and state == "libre":
				equip(weapons[arg])


func equip(id: String) -> void:
	var changed := id != weapon_id
	super(id)
	element_shown = ""  # las partículas van en la mano: se rehacen
	if changed and boons.has("relevo"):
		relevo_t = 4.0


func _buffer(action: String, dir := Vector3.ZERO) -> void:
	buffered = action
	buffered_dir = dir
	buffered_t = BUFFER


func _replay_buffer(delta: float) -> void:
	if buffered == "":
		return
	buffered_t -= delta
	var done := false
	match buffered:
		"esquivar":
			done = try_dodge(buffered_dir)
		"fuerte":
			done = try_heavy()
		_:
			done = try_attack()
	if done or buffered_t <= 0.0:
		buffered = ""


## Paso cortante: cada esquiva hiere una vez a quien roce.
func _dodge_blade() -> void:
	if state != "esquiva" or not boons.has("danza"):
		dodge_hit.clear()
		return
	for f in world.fighters.duplicate():
		if f.team != team and f.is_alive() and not dodge_hit.has(f) and global_position.distance_to(f.global_position) < 1.7:
			dodge_hit[f] = true
			world.strike_one(self, f, 16.0 * damage_bonus(), 3.0)


func _survive() -> bool:
	if world.get("practice") == true:
		hp = max_hp
		return true
	if rebirth <= 0:
		return false
	rebirth -= 1
	hp = max_hp * 0.35
	world.on_rebirth(self)
	return true


func _on_shield_broken() -> void:
	if boons.has("manto_volatil") and not puppet:
		world.burst.call_deferred(self, global_position, 4.0, 30.0 * damage_bonus(), 9.0, null)


func read_keyboard() -> Dictionary:
	if not fake_input.is_empty():
		return fake_input
	if frozen:
		return {"move": Vector3.ZERO, "sprint": false, "block": false, "yaw": cam_yaw, "hold": false}
	return {"move": _input_dir(), "sprint": Keys.held("correr"), "block": Keys.held("bloquear"), "yaw": cam_yaw,
		"hold": Keys.held("atacar")}


func try_dodge(dir: Vector3) -> bool:
	var ok := super(dir)
	if ok and world:
		world.note(self, "esquiva")
		if boons.has("sombra_veloz"):
			sombra_t = 2.0
		if boons.has("rastro") and not puppet:
			world.patch(global_position, 1.3, 3.0, 9.0 * damage_bonus(), "fuego", 0)
	return ok


func use_ability(id: String) -> bool:
	var why: String = abilities.try_use(self, id)
	if why != "" and why != "ocupado":
		world.tell(self, why)
	return why == ""


## Las armas toman un elemento: un rato (habilidad) o hasta acabar el nivel (brasero).
func imbue(kind: String, time: float) -> void:
	element = kind
	element_t = time
	element_hits = 0


func _special(delta: float) -> Vector3:
	return abilities.update(self, delta)


func _special_animation() -> void:
	if abilities.current == "":
		return
	var info: Dictionary = abilities.DATA[abilities.current]
	var name: String = info["anim"]
	model.play(name, model.anim.get_animation(name).length / float(info["dura"]))
	var turns: int = SPINS.get(abilities.current, 0)
	if turns > 0:
		model.rotation.y += TAU * turns * clampf(state_t / float(info["dura"]), 0.0, 1.0)


## Corriendo, tras esquivar o tras bloquear, el mismo botón de atacar hace otra cosa.
func try_attack() -> bool:
	var kind := ""
	if counter_t > 0.0:
		kind = "contra"
	elif dodged_t > 0.0:
		kind = "esquiva"
	elif run_t > 0.0 and combo_window <= 0.0:
		kind = "carrera"
	if kind == "" or state != "libre" or st <= 1.0:
		return super()
	run_t = 0.0
	dodged_t = 0.0
	counter_t = 0.0
	_start_move(Moves.quick(weapon_id, kind))
	return true


## Un enemigo con la herida abierta al alcance: el fijado o el que tienes delante.
func wounded_prey():
	var reach: float = 8.0 if str(weapon.get("proyectil", "")) != "" else 5.5
	var spots: Array = [target] if target else []
	spots.append_array(world.fighters)
	for f in spots:
		if is_instance_valid(f) and f != self and f.team != team and f.is_alive() and f.get("wound_open") == true:
			var to: Vector3 = f.global_position - global_position
			to.y = 0
			if to.length() <= reach and (f == target or to.length() < 1.6 or forward().angle_to(to.normalized()) < 1.3):
				return f
	return null


func _leap_at(prey) -> Dictionary:
	var to: Vector3 = prey.global_position - global_position
	to.y = 0
	face(to)
	var strike := Moves.finisher(weapon_id)
	if not strike.has("disparo"):
		strike["paso"] = clampf(to.length() - 1.4, 0.0, 4.5) / float(strike["golpe"])
	if not world.net and world.player == self and DisplayServer.get_name() != "headless":  # un respiro para verlo
		world.freeze_until = maxi(world.freeze_until, Time.get_ticks_msec() + 300)
		Engine.time_scale = 0.45
	return strike


func try_heavy() -> bool:
	var prey = wounded_prey() if state == "libre" and st > 1.0 else null
	if not prey:
		return super()
	_start_move(_leap_at(prey))
	return true


func _next_heavy() -> Dictionary:
	var prey = wounded_prey()
	return _leap_at(prey) if prey else super()


## Durante el remate no te pueden tocar; el resto de habilidades no se interrumpen.
func take_hit(attacker, amount: float, opts := {}) -> String:
	if state == "especial" and abilities.current == "remate":
		return "esquivado"
	if state == "ataque" and move.has("herida"):
		amount *= 0.5  # en el salto aguantas mejor
	if boons.has("voluntad") and hp < max_hp * 0.3:
		amount *= 0.6
	var result := super(attacker, amount, opts)
	if result in ["golpe", "roto"]:
		frenzy = 0
	elif result in ["bloqueado", "desvio"]:
		riposte_t = 3.0
		counter_t = 1.0
	if result == "golpe" and state == "aturdido":
		poise_t = POISE  # tras un golpe, un momento sin volver a aturdirte: da para escapar
	if boons.has("venganza") and result in ["golpe", "roto"]:
		venganza_t = 4.0
	return result


func _unflinching(_amount: float) -> bool:
	return state == "especial" or poise_t > 0.0


## Las mejoras, la maestría y el elemento cambian lo que pega cada golpe del arma.
func outgoing(other, amount: float) -> float:
	amount *= WEAPON_SCALE * _gift_power(other)
	if boons.has("cazador") and other.team != 0 and other.is_named():
		amount *= 1.25
	if boons.has("sangre_fria") and hp < max_hp * 0.5:
		amount *= 1.3
	if boons.has("primera") and other.hp >= other.max_hp * 0.99:
		amount *= 1.35
	if boons.has("verdugo") and other.hp <= other.max_hp * 0.35:
		amount *= 1.35
	if boons.has("matagigantes") and (world.is_champion(other) or Foes.is_beast(other.kind())):
		amount *= 1.25
	if venganza_t > 0.0:
		amount *= 1.3
	if relevo_t > 0.0:
		amount *= 1.3
	if sombra_t > 0.0:
		amount *= 1.6
		sombra_t = 0.0
	if contra_ready:
		amount *= 2.0
		contra_ready = false
	if boons.has("critico") and randf() < 0.15:
		amount *= 2.0
		world.float_text(other.global_position + Vector3(0, 2.8, 0), "¡Crítico!", Color(1.0, 0.85, 0.3))
	amount *= 1.0 + 0.025 * Weapons.mastery_rank(int(mastery.get(weapon_id, 0)))
	if element != "" and other.has_method("element_mult"):
		amount *= other.element_mult(element)
	return amount


## Lo que cada arma tiene de suyo, al calcular el daño.
func _gift_power(other) -> float:
	var away: float = global_position.distance_to(other.global_position)
	match weapon_id:
		"espada":
			if riposte_t > 0.0:
				return 1.7
		"lanza":
			if away >= float(weapon["alcance"]) * 0.65:
				return 1.35
		"dagas":
			return 1.0 + 0.04 * frenzy
		"mandoble":
			if not move.is_empty() or combo_step >= int(weapon["combo"]) - 1:
				return 1.2
		"hacha":
			return 1.0 + 0.5 * (1.0 - clampf(other.hp / other.max_hp, 0.0, 1.0))
		"ballesta":
			return 1.0 + 0.5 * clampf((away - 3.0) / 9.0, 0.0, 1.0)
		"estoque":
			if riposte_t > 0.0:
				return 2.5
		"sable":
			if step_t > 0.0:
				return 1.7
	return 1.0


## Lo que cada arma provoca al acertar.
func _gift_hit(foe, amount: float) -> void:
	var big: bool = (not move.is_empty() and not move.has("ligero")) or combo_step >= int(weapon["combo"]) - 1
	var champion: bool = world.is_champion(foe)
	match weapon_id:
		"espada":
			if riposte_t > 0.0:
				riposte_t = 0.0
				foe.stun(1.0)
				world.float_text(foe.global_position + Vector3(0, 2.8, 0), "¡Escudazo!", Color(0.85, 0.9, 1.0))
		"estoque":
			riposte_t = 0.0
		"sable":
			step_t = 0.0
		"martillo":
			var daze: int = int(foe.get_meta("mareo", 0)) + (2 if not move.is_empty() and not move.has("ligero") else 1)
			if daze >= (6 if champion else 3):
				daze = 0
				foe.stun(2.0)
				world.float_text(foe.global_position + Vector3(0, 2.8, 0), "¡Aturdido!", Color(1.0, 0.85, 0.3))
			foe.set_meta("mareo", daze)
		"dagas":
			frenzy = mini(frenzy + 1, 10)
			frenzy_t = 3.0
		"mandoble":
			if big and not champion:
				foe.stun(0.9)
		"guadana":
			if not foe.is_alive():
				heal(10.0)
		"mayal":
			for f in world.fighters:
				if f != foe and f.team != team and f.is_alive() and f.global_position.distance_to(foe.global_position) < 3.0:
					world.beam(foe.global_position + Vector3(0, 1.0, 0), f.global_position + Vector3(0, 1.0, 0), Color(0.75, 0.75, 0.8))
					world.strike_one(self, f, amount * 0.35, 2.0)
					break
		"guanteletes":
			st = minf(max_st, st + 3.0)
			if big and not champion:
				foe.stun(0.7)
		"alabarda":
			foe.slow_t = maxf(foe.slow_t, 1.5)
		"baculo":
			foe.burn((5.0 + 0.4 * world.level) * damage_bonus(), 3.0, self)


## Un golpe de arma que acierta: mejoras de golpe y el elemento de tus armas.
func on_weapon_hit(foe, amount: float) -> void:
	_gift_hit(foe, amount)
	if boons.has("descanso"):
		st = minf(max_st, st + 6.0)
	var power := damage_bonus()
	var level: int = world.level
	if boons.has("brasa_filo") and foe.is_alive():
		foe.burn((3.0 + 0.3 * level) * power, 3.0, self)
	if boons.has("veneno") and foe.is_alive():
		foe.poison((1.5 + 0.2 * level) * power, 5.0, self)
	if boons.has("hielo") and foe.is_alive():
		foe.frost(1.2, self)
	if boons.has("chispa"):
		element_hits += 1
		if element_hits % 5 == 0:
			_chain(foe, amount * 0.5, 2)
	if element == "":
		return
	world.note(self, "elemento", element)
	var strength: float = foe.element_mult(element) if foe.has_method("element_mult") else 1.0
	if strength <= 0.9 and foe.has_method("element_immune") and foe.element_immune(element):
		return
	match element:
		"fuego":
			foe.burn((4.0 + 0.4 * level) * power * strength, 3.0, self)
		"veneno":
			foe.poison((2.0 + 0.25 * level) * power * strength, 5.0, self)
		"hielo":
			foe.frost(2.0 * strength, self)
			if foe.has_method("chill") and foe.chill(strength):
				world.float_text(foe.global_position + Vector3(0, 3.0, 0), "¡Congelado!", ELEMENT_COLORS["hielo"])
				foe.stun(1.4)
		"rayo":
			foe.shock(self)
			element_hits += 1
			if element_hits % 3 == 0:
				_chain(foe, amount * 0.4 * strength, 2)


## Una descarga que salta a otros cercanos.
func _chain(from_foe, amount: float, jumps: int) -> void:
	var from: Vector3 = from_foe.global_position
	var done := [from_foe]
	for i in jumps:
		var best = null
		var dist := 5.0
		for f in world.fighters:
			if f.team != team and f.is_alive() and not f in done and from.distance_to(f.global_position) < dist:
				dist = from.distance_to(f.global_position)
				best = f
		if not best:
			return
		done.append(best)
		world.beam(from + Vector3(0, 1.2, 0), best.global_position + Vector3(0, 1.2, 0), ELEMENT_COLORS["rayo"])
		world.strike_one(self, best, amount, 1.0)
		best.shock(self)
		from = best.global_position


func _boon_timers(delta: float) -> void:
	sombra_t = maxf(sombra_t - delta, 0.0)
	riposte_t = maxf(riposte_t - delta, 0.0)
	step_t = 1.2 if state == "esquiva" else maxf(step_t - delta, 0.0)
	frenzy_t = maxf(frenzy_t - delta, 0.0)
	if frenzy_t <= 0.0:
		frenzy = 0
	venganza_t = maxf(venganza_t - delta, 0.0)
	relevo_t = maxf(relevo_t - delta, 0.0)
	if element_t > 0.0:
		element_t -= delta
		if element_t <= 0.0:
			element = base_element
			element_t = -1.0 if base_element != "" else 0.0
	if boons.has("raices"):
		roots_t -= delta
		if roots_t <= 0.0:
			roots_t = 1.0
			heal(1.0)
	if boons.has("guardian"):
		guard_t -= delta
		if guard_t <= 0.0:
			guard_t = 20.0
			shield = maxf(shield, max_hp * 0.2)
			shield_t = 20.0


func net_flags() -> int:
	var out := super()
	if abilities.crows_t > 0.0:
		out |= NetTables.FLAG_CROWS
	if abilities.drain_t > 0.0:
		out |= NetTables.FLAG_DRAIN
	return out | (maxi(NetTables.ELEMENTS.find(element), 0) << NetTables.ELEMENT_SHIFT)


func apply_flags(value: int) -> void:
	super(value)
	abilities.crows_t = 1.0 if value & NetTables.FLAG_CROWS else 0.0
	abilities.drain_t = 1.0 if value & NetTables.FLAG_DRAIN else 0.0
	var index := (value >> NetTables.ELEMENT_SHIFT) & 7
	element = NetTables.ELEMENTS[index] if index < NetTables.ELEMENTS.size() else ""


func _animate(delta: float) -> void:
	super(delta)
	_show_effects()
	var cast: String = abilities.current if state == "especial" else ""
	if cast != shown_cast:
		shown_cast = cast
		if cast != "":
			Fx.cast(self, cast)
	Fx.whirl(self, cast == "torbellino", delta)
	ghost_t -= delta
	if state == "esquiva" and ghost_t <= 0.0:
		ghost_t = 0.06
		Fx.afterimage(self)


## El escudo, el grito, los cuervos y el elemento se ven, también en el personaje de un amigo.
func _show_effects() -> void:
	if shield > 0.0 and not bubble:
		var mesh := SphereMesh.new()
		mesh.radius = 1.05
		mesh.height = 2.3
		var mat := Body.material(Color(0.95, 0.7, 0.35, 0.22), 0.8)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		bubble = MeshInstance3D.new()
		bubble.mesh = mesh
		bubble.material_override = mat
		bubble.position.y = 1.1
		add_child(bubble)
	if bubble:
		bubble.visible = shield > 0.0
	var glowing := buff_t > 0.0 or abilities.drain_t > 0.0
	if glowing and not fury_light:
		fury_light = OmniLight3D.new()
		fury_light.light_energy = 2.5
		fury_light.omni_range = 4.0
		fury_light.position.y = 1.4
		add_child(fury_light)
	if fury_light:
		fury_light.visible = glowing
		fury_light.light_color = Color(0.85, 0.05, 0.2) if abilities.drain_t > 0.0 else Color(1.0, 0.3, 0.1)
	_show_crows()
	_show_element()


func _show_crows() -> void:
	var on := abilities.crows_t > 0.0
	if on and not crows:
		crows = Node3D.new()
		var black := Body.material(Color(0.05, 0.04, 0.07))
		var eye := Body.material(Color(1.0, 0.2, 0.1), 2.0)
		for i in 4:
			var bird := Node3D.new()
			var angle := TAU * i / 4.0
			bird.position = Vector3(cos(angle), 0.0, sin(angle)) * 2.2
			bird.rotation.y = -angle
			Body.box(bird, Vector3(0.16, 0.14, 0.34), Vector3.ZERO, black)
			Body.box(bird, Vector3(0.62, 0.03, 0.16), Vector3(0, 0.05, 0), black)
			Body.box(bird, Vector3(0.06, 0.05, 0.02), Vector3(0, 0.03, -0.18), eye)
			crows.add_child(bird)
		crows.position.y = 1.7
		add_child(crows)
	if crows:
		crows.visible = on
		if on:
			crows.rotation.y += 0.09
			for i in crows.get_child_count():
				crows.get_child(i).position.y = sin(crows.rotation.y * 2.0 + i * 1.7) * 0.35


func _show_element() -> void:
	if element == element_shown and (element == "" or (element_fx and is_instance_valid(element_fx))):
		return
	element_shown = element
	if element_fx and is_instance_valid(element_fx):
		element_fx.queue_free()
		element_fx = null
	if element == "" or not model or not model.get("hand"):
		return
	element_fx = CPUParticles3D.new()
	element_fx.amount = 18
	element_fx.lifetime = 0.5
	element_fx.local_coords = false
	element_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	element_fx.emission_box_extents = Vector3(0.08, 0.6, 0.08)
	element_fx.direction = Vector3.UP
	element_fx.spread = 25.0
	element_fx.gravity = Vector3(0, 1.5 if element == "fuego" else -0.6, 0)
	element_fx.initial_velocity_min = 0.2
	element_fx.initial_velocity_max = 0.8
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 0.07, 0.07)
	mesh.material = Body.material(ELEMENT_COLORS[element], 2.5)
	element_fx.mesh = mesh
	element_fx.position.y = 0.8
	model.hand.add_child(element_fx)


## En el PC del invitado su propio personaje responde al instante y luego se corrige con lo que dice el anfitrión.
func _interpolates() -> bool:
	return not local and super()


func _puppet_step(delta: float) -> void:
	if not local or state != "libre":
		history.clear()
		super(delta)
		return
	clock += delta
	var i := read_keyboard()
	var move_dir: Vector3 = i["move"]
	var speed := base_speed * float(weapon["velocidad"]) * (0.6 if slow_t > 0.0 else 1.0)
	if i["sprint"] and st > 1.0:
		move_dir *= 1.45
	var before := global_position
	velocity = move_dir.limit_length(1.6) * speed * (0.45 if i["block"] else 1.0)
	move_and_slide()
	global_position.y = 0.0
	history.append([clock, global_position])
	while history.size() > 1 and history[1][0] <= clock - lag:
		history.pop_front()
	var error: Vector3 = net_pos - history[0][1]
	if error.length() > 2.5:
		global_position = net_pos
		history.clear()
	elif error.length() > 0.06:
		var fix := error * minf(1.0, delta * 5.0)
		global_position += fix
		for entry in history:
			entry[1] += fix
	motion = (global_position - before) / delta
	motion.y = 0
	if target:
		face(target.global_position - global_position, delta, 14.0)
	elif i["block"]:
		face(Vector3.FORWARD.rotated(Vector3.UP, cam_yaw), delta, 14.0)
	else:
		face(move_dir, delta, 14.0)
	state_t += delta
	_animate(delta)


func toggle_target() -> void:
	if target:
		target = null
		return
	# Se fija el que tienes más centrado en la mirada, no el más cercano.
	var look := Vector3.FORWARD.rotated(Vector3.UP, cam_yaw)
	var best := 0.9
	for f in world.fighters:
		if f != self and f.team != team and f.is_alive():
			var to: Vector3 = f.global_position - global_position
			to.y = 0
			if to.length() > 18.0:
				continue
			var angle := look.angle_to(to.normalized())
			if angle < best:
				best = angle
				target = f


func _input_dir() -> Vector3:
	var x := float(Keys.held("derecha")) - float(Keys.held("izquierda"))
	var z := float(Keys.held("atras")) - float(Keys.held("adelante"))
	return Vector3(x, 0, z).limit_length(1.0).rotated(Vector3.UP, cam_yaw)


func think(delta: float) -> void:
	poise_t = maxf(poise_t - delta, 0.0)
	abilities.tick(delta, self)
	_boon_timers(delta)
	run_t = maxf(run_t - delta, 0.0)
	counter_t = maxf(counter_t - delta, 0.0)
	dodged_t = 0.4 if state == "esquiva" else maxf(dodged_t - delta, 0.0)
	_replay_buffer(delta)
	_dodge_blade()
	if target and (not is_instance_valid(target) or not target.is_alive() or global_position.distance_to(target.global_position) > 22.0):
		target = null
	if brain.is_valid():
		brain.call(self)
	else:
		var i := remote_input if remote else read_keyboard()
		if remote:
			cam_yaw = i["yaw"]
		wish = i["move"]
		if i["sprint"] and st > 1.0 and state == "libre" and wish.length() > 0.1:
			wish *= 1.45
			_spend(12.0 * delta)
			run_t = 0.15
		set_block(i["block"])
		_hold(bool(i.get("hold", false)), bool(i["block"]), delta)
	if state == "libre" or state == "carga" or (state == "ataque" and state_t < windup_time()):
		if target:
			face(target.global_position - global_position, delta, 14.0)
		elif state != "libre" or blocking:
			face(Vector3.FORWARD.rotated(Vector3.UP, cam_yaw), delta, 14.0)
		else:
			face(wish, delta, 14.0)


## Mantener atacar carga el golpe; soltar lo lanza.
func _hold(on: bool, block: bool, delta: float) -> void:
	hold_t = hold_t + delta if on else 0.0
	if not on and state == "carga":
		release_charge()
	elif on and not block and hold_t > HOLD_TO_CHARGE and state == "libre":
		start_charge()


func _process(delta: float) -> void:
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if not rig:
		return
	if target and is_instance_valid(target):
		var to: Vector3 = target.global_position - global_position
		cam_yaw = lerp_angle(cam_yaw, atan2(-to.x, -to.z), min(1.0, 6.0 * delta))
	var seen: Node3D = self
	if state == "muerto" and world and world.net and world.watched_by(self):
		seen = world.watched_by(self)  # caído: la cámara sigue a un compañero
	rig.global_position = seen.get_global_transform_interpolated().origin + Vector3(0, 2.3, 0)
	rig.rotation = Vector3(cam_pitch, cam_yaw, 0)
	camera.fov = move_toward(camera.fov, 56.0 if state == "ataque" and move.has("herida") else 70.0, 70.0 * delta)
	shake = maxf(shake - delta, 0.0) if Settings.get_value("temblor") else 0.0
	camera.h_offset = sin(shake * 90.0) * shake * 0.35
	camera.v_offset = cos(shake * 70.0) * shake * 0.35
