## Mejoras que se eligen durante un asalto. Solo duran esa partida.
extends RefCounted

const SeedUtil = preload("res://src/core/seed_util.gd")

## id: [nombre, qué hace, nivel de campaña en que empieza a salir]
const DATA := {
	# golpear
	"filo": ["Filo voraz", "+15% de daño", 1],
	"sangre": ["Sed de sangre", "Recuperas 3 de vida al acertar", 1],
	"remachador": ["Golpe de gracia", "El último golpe del combo y los fuertes pegan un 35% más", 1],
	"estallido": ["Golpe que estalla", "El golpe final del combo daña a los de alrededor", 1],
	"furor": ["Furor", "Atacas un 12% más rápido", 2],
	"brazo": ["Brazo largo", "+15% de alcance y amplitud del arma", 2],
	"primera": ["Primera sangre", "+35% de daño a enemigos con la vida llena", 2],
	"descanso": ["Sin descanso", "Cada golpe acertado devuelve resistencia", 2],
	"verdugo": ["Sin piedad", "+35% de daño a enemigos con poca vida", 3],
	"critico": ["Ojo certero", "A veces un golpe crítico: doble daño", 3],
	"brasa_filo": ["Filo ardiente", "Tus golpes queman durante 3 segundos", 3],
	"cazador": ["Cazador de nombres", "+25% de daño a capitanes, élites y comandantes", 3],
	"hielo": ["Filo gélido", "Tus golpes frenan al enemigo", 4],
	"chispa": ["Chispa saltarina", "Cada quinto golpe salta a dos enemigos cercanos", 5],
	"vidrio": ["Filo de cristal", "+40% de daño, pero recibes un 20% más", 5],
	"veneno": ["Veneno lento", "Tus golpes envenenan; se acumula", 6],
	"matagigantes": ["Matagigantes", "+25% de daño al comandante y a las bestias", 8],
	# aguantar
	"corazon": ["Corazón de roble", "+25 de vida máxima y curas 40", 1],
	"piel": ["Piel de hierro", "Recibes un 10% menos de daño", 1],
	"reflejos": ["Ojo de halcón", "Desviar es mucho más fácil", 1],
	"fenix": ["Última brasa", "Una vez más, un golpe mortal no te mata", 1],
	"espinas": ["Manto de espinas", "Quien te golpea de cerca se hiere", 2],
	"titan": ["Sangre de titán", "+60 de vida máxima, algo más lento", 3],
	"raices": ["Raíces", "Recuperas 1 de vida cada segundo", 3],
	"desvio_cura": ["Desvío sanador", "Cada desvío te cura 10", 3],
	"contra": ["Contraataque", "Tras desviar, tu siguiente golpe pega el doble", 3],
	"voluntad": ["Última voluntad", "Con poca vida, recibes un 40% menos", 4],
	"venganza": ["Venganza", "Cuando te hieren, +30% de daño durante 4 s", 4],
	"sangre_fria": ["Sangre fría", "Con menos de la mitad de vida, +30% de daño", 4],
	"guardian": ["Guardián espectral", "Cada 20 segundos te envuelve un escudo", 5],
	# moverse
	"pies": ["Pies ligeros", "Te mueves más rápido y esquivar cuesta menos", 1],
	"aliento": ["Aliento largo", "La resistencia vuelve un 40% más rápido", 1],
	"danza": ["Paso cortante", "Esquivar rozando a un enemigo lo hiere", 1],
	"sombra_veloz": ["Sombra veloz", "Tras esquivar, tu siguiente golpe pega un 60% más", 3],
	"rastro": ["Rastro de brasas", "Al esquivar dejas fuego en el suelo", 6],
	# furia y habilidades
	"ira": ["Ira antigua", "La Furia se llena un 50% más rápido", 1],
	"memoria": ["Manos rápidas", "Las habilidades se recargan un 35% antes", 1],
	"trueno": ["Desvío atronador", "Cada desvío suelta una onda que daña y aparta", 1],
	"cosecha": ["Cosecha", "Cada baja llena 12 de Furia", 1],
	"replica": ["Réplica", "Rompefilas abarca y pega mucho más", 2],
	"saetas": ["Abanico de saetas", "La saeta espectral dispara tres", 3],
	"remate_fuego": ["Remate explosivo", "El remate hace estallar al enemigo", 3],
	"carga_doble": ["Alas de cuervo", "La Carga del cuervo vuelve el doble de rápido y hiere al pasar", 4],
	"concentracion": ["Concentración", "Las habilidades cuestan un 15% menos", 5],
	"grito_vital": ["Grito vital", "El Grito de guerra también cura", 5],
	"manto_volatil": ["Manto volátil", "Cuando tu escudo se rompe, estalla", 5],
	"eco": ["Eco", "A veces una habilidad no gasta Furia", 7],
	"lluvia": ["Lluvia de meteoros", "El Meteoro trae dos más", 9],
	# frascos, bajas y botín
	"alforja": ["Alforja honda", "Un frasco más, y lleno", 1],
	"botin": ["Botín de guerra", "+30% de ceniza en este asalto", 1],
	"vampiro": ["Beso rojo", "Cada baja te cura 7", 2],
	"adrenalina": ["Adrenalina", "Cada baja te devuelve toda la resistencia", 2],
	"alquimia_negra": ["Alquimia negra", "El frasco cura un 15% más", 2],
	"trago": ["Trago ardiente", "Al beber, +35% de daño durante 6 s", 3],
	"suerte": ["Buena estrella", "Los cofres y jarrones dan el doble de ceniza", 4],
	"relevo": ["Maestro de armas", "Cambiar de arma da +30% de daño durante 4 s", 4],
	"ceniza_viva": ["Ceniza viva", "Quien muere a tus manos estalla", 6],
}
const REPEATABLE := ["filo", "corazon", "sangre", "piel", "furor", "remachador"]


## Rareza: [nombre, extra que trae, color, daño de más, vida de más]. Va en el id como "filo+1".
const RARITY := [
	["", "", Color(0.85, 0.8, 0.72), 0.0, 0.0],
	["Rara", "Además, +6% de daño", Color(0.4, 0.7, 1.0), 0.06, 0.0],
	["Legendaria", "Además, +12% de daño y +25 de vida", Color(1.0, 0.75, 0.2), 0.12, 25.0],
]


static func base(raw: String) -> String:
	return raw.get_slice("+", 0)


static func rank(raw: String) -> int:
	return clampi(raw.get_slice("+", 1).to_int(), 0, 2) if "+" in raw else 0


static func valid(raw) -> bool:
	return raw is String and DATA.has(base(raw)) and raw in [base(raw), base(raw) + "+1", base(raw) + "+2"]


static func title(raw: String) -> String:
	var name: String = DATA[base(raw)][0]
	return name if rank(raw) == 0 else "%s (%s)" % [name, RARITY[rank(raw)][0].to_lower()]


static func text(raw: String) -> String:
	var out: String = DATA[base(raw)][1]
	return out if rank(raw) == 0 else "%s. %s" % [out, RARITY[rank(raw)][1]]


## Tres opciones distintas; la misma semilla y momento dan las mismas.
## `best`: rareza mínima (los premios difíciles la traen asegurada).
static func offer(seed_text: String, number: int, player_id: String, owned: Array, level := 1, best := 0) -> Array:
	var rng := SeedUtil.rng(seed_text, "mejora %d %s" % [number, player_id])
	var pool: Array = DATA.keys().filter(func(id): return DATA[id][2] <= level and (id in REPEATABLE or not id in owned))
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	var legendary := minf(0.04 + 0.006 * level, 0.14)
	var rare := minf(0.18 + 0.012 * level, 0.36)
	for i in out.size():
		var roll := rng.randf()
		var quality := maxi(2 if roll < legendary else (1 if roll < legendary + rare else 0), best)
		if quality > 0:
			out[i] = "%s+%d" % [out[i], quality]
	return out


static func apply(p, raw: String) -> void:
	var id := base(raw)
	var extra: Array = RARITY[rank(raw)]
	p.damage_mult += extra[3]
	if extra[4] > 0.0:
		p.max_hp += extra[4]
		p.heal(extra[4])
	p.boons.append(id)
	match id:
		"filo":
			p.damage_mult += 0.15
		"corazon":
			p.max_hp += 25.0
			p.heal(40.0)
		"sangre":
			p.lifesteal += 3.0
		"piel":
			p.armor *= 0.9
		"remachador":
			p.finisher_mult += 0.35
		"furor":
			p.attack_speed = minf(p.attack_speed * 1.12, 1.6)
		"brazo":
			p.reach_mult *= 1.15
		"vidrio":
			p.damage_mult += 0.4
			p.vulnerable *= 1.2
		"titan":
			p.max_hp += 60.0
			p.heal(60.0)
			p.base_speed *= 0.93
		"aliento":
			p.st_regen *= 1.4
		"ira":
			p.fury_mult *= 1.5
		"reflejos":
			p.parry_window = maxf(p.parry_window, 0.28)
		"pies":
			p.base_speed *= 1.12
			p.dodge_cost = 14.0
		"alforja":
			p.abilities.max_flasks += 1
			p.abilities.flasks += 1
		"memoria":
			p.abilities.cooldown_mult *= 0.65
		"concentracion":
			p.abilities.cost_mult *= 0.85
		"alquimia_negra":
			p.abilities.flask_heal += 0.15
		"botin":
			p.ash_mult += 0.3
		"fenix":
			p.rebirth += 1
