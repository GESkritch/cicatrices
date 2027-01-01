## Logros: metas largas que pagan ceniza. Lógica pura.
extends RefCounted

## id: [nombre, qué pide, estadística, cuánta, premio en ceniza]
const DATA := {
	"primera_sangre": ["Primera sangre", "Derriba a tu primer enemigo", "bajas", 1, 20],
	"matarife": ["Matarife", "Derriba 100 enemigos", "bajas", 100, 100],
	"exterminador": ["Exterminador", "Derriba 500 enemigos", "bajas", 500, 300],
	"leyenda": ["Leyenda de ceniza", "Derriba 2500 enemigos", "bajas", 2500, 1200],
	"cazanombres": ["Cazanombres", "Derriba 5 capitanes", "capitanes", 5, 80],
	"pesadilla": ["Pesadilla de capitanes", "Derriba 40 capitanes", "capitanes", 40, 400],
	"corona": ["Corona caída", "Vence a un comandante", "comandantes", 1, 50],
	"regicida": ["Regicida", "Vence a 10 comandantes", "comandantes", 10, 300],
	"tirano": ["Azote de tiranos", "Vence a 30 comandantes", "comandantes", 30, 1000],
	"montero": ["Montero", "Caza una bestia legendaria", "cacerias", 1, 150],
	"gran_montero": ["Gran montero", "Caza 8 bestias legendarias", "cacerias", 8, 700],
	"abrecofres": ["Abrecofres", "Abre 25 cofres", "cofres", 25, 100],
	"no_era": ["No era un cofre", "Derriba un cofre mímico", "mimicos", 1, 120],
	"coleccion_dientes": ["Colección de dientes", "Derriba 10 mímicos", "mimicos", 10, 500],
	"retador": ["Retador", "Supera una sala de desafío", "retos", 1, 80],
	"campeon": ["Campeón de la arena", "Supera 15 desafíos", "retos", 15, 450],
	"escudo_vivo": ["Escudo vivo", "Haz 50 desvíos", "desvios", 50, 100],
	"maestro_desvio": ["Maestro del desvío", "Haz 400 desvíos", "desvios", 400, 500],
	"ejecutor": ["Ejecutor", "Haz 30 remates", "remates", 30, 150],
	"ojo_clinico": ["Ojo clínico", "Da 25 golpes certeros", "certeros", 25, 150],
	"cirujano": ["Cirujano de cicatrices", "Da 200 golpes certeros", "certeros", 200, 600],
	"regateador": ["Buen cliente", "Compra 15 cosas al mercader", "compras", 15, 120],
	"buscador": ["Nada se me esconde", "Encuentra 5 salas ocultas", "secretos", 5, 250],
	"nivel5": ["Hasta las catacumbas", "Llega al nivel 6", "nivel", 6, 80],
	"nivel10": ["La forja negra", "Llega al nivel 11", "nivel", 11, 200],
	"nivel20": ["Las cumbres", "Llega al nivel 21", "nivel", 21, 500],
	"nivel30": ["El trono vacío", "Vence el nivel 30", "nivel", 31, 2500],
	"maestro_armas": ["Maestro de un arma", "Sube un arma a maestría máxima", "maestrias", 1, 250],
	"armero": ["Armero", "Sube 6 armas a maestría máxima", "maestrias", 6, 1200],
	"pactado": ["Sin miedo", "Vence con 3 pactos activos", "victorias_pacto", 1, 300],
	"compania": ["En compañía", "Vence con amigos", "victorias_amigos", 1, 120],
	"tropiezo": ["Tropezar enseña", "Cae 10 veces", "muertes", 10, 60],
}


## Los logros que se cumplen con estas estadísticas y aún no están en `owned`.
static func fresh(stats: Dictionary, owned: Array) -> Array:
	return DATA.keys().filter(func(id): return not id in owned and float(stats.get(DATA[id][2], 0)) >= DATA[id][3])
