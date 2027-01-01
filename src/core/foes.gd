## Los tipos de enemigo y sus rarezas ("afijos"). Lógica pura.
extends RefCounted

## nivel: desde cuándo aparece. vida/dano/vel: multiplicadores sobre un soldado. peso: cuánto sale.
## arma: la que lleva ("" = la que le toque). bestia: es un animal (no habla ni es capitán de salida).
## apoyo: cuida de los suyos (no sale de refuerzo). manada: cuántos más salen con él.
const DATA := {
	"soldado": {"nombre": "Soldado", "nivel": 1, "vida": 1.0, "dano": 1.0, "vel": 1.0, "peso": 10, "cuerpo": "", "ceniza": 3, "arma": "",
		"consejo": "Brilla en rojo antes de pegar."},
	"ballestero": {"nombre": "Ballestero", "nivel": 2, "vida": 0.85, "dano": 1.0, "vel": 1.0, "peso": 5, "cuerpo": "enjuto", "ceniza": 4, "arma": "",
		"consejo": "Dispara desde lejos: muévete a un lado, esquiva o desvía la saeta."},
	"lobo": {"nombre": "Lobo", "nivel": 3, "vida": 0.6, "dano": 0.8, "vel": 1.4, "peso": 5, "cuerpo": "enjuto", "ceniza": 3, "arma": "dagas",
		"bestia": "lobo", "manada": 1, "consejo": "Ronda y salta. Van en manada: cuando aúllan, se enfurecen."},
	"escudero": {"nombre": "Escudero", "nivel": 4, "vida": 1.4, "dano": 0.9, "vel": 0.85, "peso": 4, "cuerpo": "fornido", "ceniza": 6, "arma": "espada",
		"consejo": "Su escudo para casi todo: rodéalo, usa habilidades o rómpelo con un golpe pesado."},
	"oso": {"nombre": "Oso", "nivel": 5, "vida": 3.2, "dano": 1.3, "vel": 0.95, "peso": 2, "cuerpo": "mole", "ceniza": 14, "arma": "hacha",
		"bestia": "oso", "consejo": "Zarpazos anchos y un rugido que aturde: sal del círculo cuando ruja."},
	"alimana": {"nombre": "Alimaña", "nivel": 6, "vida": 0.4, "dano": 0.65, "vel": 1.45, "peso": 4, "cuerpo": "enjuto", "ceniza": 2, "arma": "dagas",
		"manada": 1, "consejo": "Pequeña y rápida. Cae de un golpe, pero nunca viene sola."},
	"asesino": {"nombre": "Asesino", "nivel": 7, "vida": 0.75, "dano": 1.1, "vel": 1.3, "peso": 4, "cuerpo": "enjuto", "ceniza": 6, "arma": "dagas",
		"consejo": "Salta a tu espalda: cuando brille, esquiva."},
	"lancero": {"nombre": "Lancero", "nivel": 8, "vida": 1.1, "dano": 1.05, "vel": 0.95, "peso": 4, "cuerpo": "fornido", "ceniza": 6, "arma": "lanza",
		"consejo": "Marca una línea antes de atravesarla: apártate de lado."},
	"rata": {"nombre": "Rata de cripta", "nivel": 9, "vida": 0.25, "dano": 0.45, "vel": 1.5, "peso": 4, "cuerpo": "enjuto", "ceniza": 1, "arma": "dagas",
		"bestia": "rata", "manada": 3, "consejo": "En montón muerden y envenenan. Barre con golpes anchos."},
	"portabrasas": {"nombre": "Portabrasas", "nivel": 10, "vida": 0.55, "dano": 1.6, "vel": 1.25, "peso": 3, "cuerpo": "enjuto", "ceniza": 5, "arma": "",
		"consejo": "Explota al acercarse. Mátalo de lejos... o en medio de los suyos."},
	"jabali": {"nombre": "Jabalí", "nivel": 11, "vida": 1.8, "dano": 1.2, "vel": 1.05, "peso": 3, "cuerpo": "fornido", "ceniza": 9, "arma": "hacha",
		"bestia": "jabali", "consejo": "Embiste sin frenar: apártate y deja que choque."},
	"bombardero": {"nombre": "Bombardero", "nivel": 12, "vida": 0.8, "dano": 1.0, "vel": 0.95, "peso": 3, "cuerpo": "enjuto", "ceniza": 7, "arma": "",
		"consejo": "Sus bombas caen donde estás: no te quedes quieto. También hieren a los suyos."},
	"bruto": {"nombre": "Verdugo", "nivel": 13, "vida": 2.6, "dano": 1.3, "vel": 0.85, "peso": 2, "cuerpo": "mole", "ceniza": 12, "arma": "hacha",
		"consejo": "Embiste en línea recta: apártate y que choque con la pared."},
	"arana": {"nombre": "Araña", "nivel": 14, "vida": 1.0, "dano": 0.9, "vel": 1.2, "peso": 3, "cuerpo": "fornido", "ceniza": 8, "arma": "dagas",
		"bestia": "arana", "consejo": "Escupe telarañas que frenan y muerde con veneno."},
	"furioso": {"nombre": "Berserker", "nivel": 15, "vida": 1.6, "dano": 1.0, "vel": 1.05, "peso": 3, "cuerpo": "mole", "ceniza": 10, "arma": "hacha",
		"consejo": "Herido, enloquece: más rápido y más fuerte. Acábalo pronto."},
	"hechicero": {"nombre": "Hechicero", "nivel": 16, "vida": 0.85, "dano": 1.1, "vel": 0.9, "peso": 3, "cuerpo": "enjuto", "ceniza": 8, "arma": "",
		"consejo": "Marca el suelo bajo tus pies. Acércate antes de que vuelva a parpadear."},
	"saqueador": {"nombre": "Saqueador", "nivel": 17, "vida": 0.7, "dano": 0.8, "vel": 1.35, "peso": 2, "cuerpo": "enjuto", "ceniza": 8, "arma": "dagas",
		"consejo": "Te roba ceniza y huye. Si lo alcanzas, la recuperas y algo más."},
	"chaman": {"nombre": "Chamán", "nivel": 18, "vida": 1.1, "dano": 0.8, "vel": 0.95, "peso": 2, "cuerpo": "fornido", "ceniza": 9, "arma": "", "apoyo": true,
		"consejo": "Cura a los suyos: derríbalo primero."},
	"cuervo": {"nombre": "Cuervo gigante", "nivel": 19, "vida": 0.65, "dano": 1.0, "vel": 1.35, "peso": 3, "cuerpo": "enjuto", "ceniza": 7, "arma": "dagas",
		"bestia": "cuervo", "consejo": "Sobrevuela y cae en picado: esquiva cuando baje."},
	"abanderado": {"nombre": "Abanderado", "nivel": 20, "vida": 1.5, "dano": 0.8, "vel": 0.9, "peso": 2, "cuerpo": "fornido", "ceniza": 11, "arma": "espada", "apoyo": true,
		"consejo": "Su estandarte enardece a los suyos (más daño). Derríbalo."},
	"nigromante": {"nombre": "Nigromante", "nivel": 21, "vida": 1.2, "dano": 0.9, "vel": 0.9, "peso": 2, "cuerpo": "enjuto", "ceniza": 12, "arma": "", "apoyo": true,
		"consejo": "Levanta esqueletos. Si él cae, ellos caen."},
	"gargola": {"nombre": "Gárgola", "nivel": 22, "vida": 1.3, "dano": 1.15, "vel": 1.0, "peso": 3, "cuerpo": "fornido", "ceniza": 10, "arma": "dagas",
		"consejo": "Salta sobre ti: sal de la marca antes de que caiga."},
	"serpiente": {"nombre": "Serpiente", "nivel": 23, "vida": 0.9, "dano": 1.05, "vel": 1.15, "peso": 3, "cuerpo": "enjuto", "ceniza": 8, "arma": "lanza",
		"bestia": "serpiente", "consejo": "Ataca de lejos con un latigazo y envenena."},
	"caballero": {"nombre": "Caballero oscuro", "nivel": 24, "vida": 3.0, "dano": 1.2, "vel": 1.0, "peso": 2, "cuerpo": "fornido", "ceniza": 16, "arma": "espada",
		"consejo": "Sabe cubrirse, esquivar y embestir: desvía sus golpes."},
	"carcelero": {"nombre": "Carcelero", "nivel": 25, "vida": 1.8, "dano": 1.0, "vel": 0.9, "peso": 2, "cuerpo": "mole", "ceniza": 12, "arma": "martillo",
		"consejo": "Lanza una cadena que te arrastra hacia él: sal de la línea."},
	"arquero": {"nombre": "Arquero negro", "nivel": 26, "vida": 0.8, "dano": 1.3, "vel": 0.95, "peso": 2, "cuerpo": "enjuto", "ceniza": 11, "arma": "",
		"consejo": "Apunta con una línea roja y dispara muy rápido: esquiva al soltar."},
	"custodio": {"nombre": "Custodio rúnico", "nivel": 27, "vida": 1.3, "dano": 0.7, "vel": 0.9, "peso": 2, "cuerpo": "fornido", "ceniza": 12, "arma": "", "apoyo": true,
		"consejo": "Pone escudos mágicos a los suyos: rómpelos o mátalo antes."},
	"segador": {"nombre": "Segador", "nivel": 28, "vida": 1.7, "dano": 1.15, "vel": 1.05, "peso": 2, "cuerpo": "enjuto", "ceniza": 14, "arma": "guadana",
		"consejo": "Gira con la guadaña avanzando: aléjate hasta que pare."},
	"criomante": {"nombre": "Criomante", "nivel": 28, "vida": 1.0, "dano": 1.0, "vel": 0.9, "peso": 2, "cuerpo": "enjuto", "ceniza": 12, "arma": "",
		"consejo": "Su escarcha te frena. Sal del círculo helado y acorrálalo."},
	"desangrador": {"nombre": "Desangrador", "nivel": 29, "vida": 1.2, "dano": 1.0, "vel": 1.1, "peso": 2, "cuerpo": "enjuto", "ceniza": 13, "arma": "dagas",
		"consejo": "Te drena a distancia: rompe la línea, atúrdelo o aléjate."},
	"coloso": {"nombre": "Coloso", "nivel": 29, "vida": 5.5, "dano": 1.45, "vel": 0.7, "peso": 1, "cuerpo": "mole", "ceniza": 30, "arma": "martillo",
		"consejo": "Enorme: pisa la tierra y lanza rocas. Pega y aléjate."},
	"espectro": {"nombre": "Espectro", "nivel": 30, "vida": 1.2, "dano": 1.2, "vel": 1.15, "peso": 2, "cuerpo": "enjuto", "ceniza": 14, "arma": "guadana",
		"consejo": "Se desvanece y aparece a tu lado: golpéalo cuando vuelva."},
	"duelista": {"nombre": "Duelista", "nivel": 31, "vida": 1.6, "dano": 1.15, "vel": 1.1, "peso": 3, "cuerpo": "fornido", "ceniza": 15, "arma": "sable",
		"consejo": "Si brilla en guardia y le pegas, contraataca. Espera."},
	"zapador": {"nombre": "Zapador", "nivel": 33, "vida": 1.3, "dano": 1.1, "vel": 1.0, "peso": 3, "cuerpo": "enjuto", "ceniza": 14, "arma": "hacha",
		"consejo": "Se mete bajo tierra y sale donde estás: muévete."},
	"brincador": {"nombre": "Brincador", "nivel": 35, "vida": 1.2, "dano": 1.05, "vel": 1.2, "peso": 3, "cuerpo": "enjuto", "ceniza": 14, "arma": "dagas",
		"consejo": "Salta tres veces hacia ti: esquiva las tres."},
	"artillero": {"nombre": "Artillero", "nivel": 37, "vida": 1.1, "dano": 1.15, "vel": 0.9, "peso": 2, "cuerpo": "fornido", "ceniza": 15, "arma": "",
		"consejo": "Bombardea la ruta por la que corres: gira."},
	"magnetista": {"nombre": "Magnetista", "nivel": 39, "vida": 1.5, "dano": 1.15, "vel": 0.95, "peso": 2, "cuerpo": "mole", "ceniza": 16, "arma": "",
		"consejo": "Te arrastra y revienta: sal del círculo."},
	"lanzallamas": {"nombre": "Lanzallamas", "nivel": 41, "vida": 1.7, "dano": 1.1, "vel": 0.9, "peso": 3, "cuerpo": "mole", "ceniza": 16, "arma": "",
		"consejo": "Su abanico de fuego no mira atrás."},
	"trampero": {"nombre": "Trampero", "nivel": 43, "vida": 1.1, "dano": 1.1, "vel": 1.1, "peso": 3, "cuerpo": "enjuto", "ceniza": 15, "arma": "",
		"consejo": "Siembra cepos alrededor de ti."},
	"vengador": {"nombre": "Vengador", "nivel": 45, "vida": 2.4, "dano": 1.15, "vel": 1.05, "peso": 2, "cuerpo": "mole", "ceniza": 20, "arma": "mandoble",
		"consejo": "Se fortalece con cada compañero que cae: primero él."},
	"centinela": {"nombre": "Centinela", "nivel": 47, "vida": 2.2, "dano": 1.15, "vel": 0.75, "peso": 2, "cuerpo": "fornido", "ceniza": 20, "arma": "",
		"consejo": "Gira un rayo: pégate a él o aléjate."},
	"eco": {"nombre": "Eco", "nivel": 49, "vida": 1.4, "dano": 1.2, "vel": 1.15, "peso": 3, "cuerpo": "enjuto", "ceniza": 18, "arma": "",
		"consejo": "Estalla por donde acabas de pasar: no retrocedas."},
	# El cofre que muerde: nunca sale por su cuenta, solo al abrir un cofre.
	"mimico": {"nombre": "Cofre mímico", "nivel": 999, "vida": 3.0, "dano": 1.3, "vel": 1.15, "peso": 0, "cuerpo": "fornido", "ceniza": 45, "arma": "dagas",
		"bestia": "mimico", "oculto": true, "consejo": "No todos los cofres son cofres."},
	# Los sellos del comandante: no se mueven ni pegan; hay que romperlos para quitarle el escudo.
	"sello": {"nombre": "Sello de brasa", "nivel": 999, "vida": 1.0, "dano": 0.0, "vel": 0.0, "peso": 0, "cuerpo": "mole",
		"ceniza": 0, "arma": "", "oculto": true, "consejo": "Rompe los sellos antes de que estallen."},
}

## nivel: desde cuándo pueden tenerla.
const AFFIXES := {
	"ardiente": {"nombre": "ardiente", "nivel": 3, "color": Color(1.0, 0.45, 0.08), "efecto": "estalla al morir"},
	"veloz": {"nombre": "veloz", "nivel": 3, "color": Color(0.35, 0.95, 0.9), "efecto": "se mueve y pega antes"},
	"gigante": {"nombre": "gigante", "nivel": 5, "color": Color(0.95, 0.8, 0.2), "efecto": "enorme y brutal"},
	"gelido": {"nombre": "gélido", "nivel": 6, "color": Color(0.35, 0.55, 1.0), "efecto": "sus golpes te frenan"},
	"vampirico": {"nombre": "vampírico", "nivel": 8, "color": Color(0.85, 0.05, 0.25), "efecto": "se cura al herirte"},
	"acorazado": {"nombre": "acorazado", "nivel": 9, "color": Color(0.7, 0.75, 0.85), "efecto": "resiste y no retrocede"},
	"espinoso": {"nombre": "espinoso", "nivel": 11, "color": Color(0.55, 0.75, 0.2), "efecto": "golpearlo de cerca te hiere"},
	"electrico": {"nombre": "eléctrico", "nivel": 13, "color": Color(0.55, 0.85, 1.0), "efecto": "suelta descargas a su alrededor"},
	"toxico": {"nombre": "tóxico", "nivel": 15, "color": Color(0.4, 0.9, 0.25), "efecto": "deja veneno al morir"},
	"escudado": {"nombre": "escudado", "nivel": 17, "color": Color(1.0, 0.85, 0.45), "efecto": "empieza con un escudo mágico"},
	"sanguinario": {"nombre": "sanguinario", "nivel": 20, "color": Color(0.7, 0.1, 0.55), "efecto": "se fortalece si caen los suyos"},
	"fantasmal": {"nombre": "fantasmal", "nivel": 23, "color": Color(0.75, 0.7, 1.0), "efecto": "a veces tus golpes lo atraviesan"},
	"regenerante": {"nombre": "regenerante", "nivel": 26, "color": Color(0.3, 1.0, 0.55), "efecto": "cura sus heridas poco a poco"},
}


static func unlocked(level: int) -> Array:
	return DATA.keys().filter(func(id): return DATA[id]["nivel"] <= level)


static func is_beast(id: String) -> bool:
	return DATA.get(id, {}).has("bestia")


## El tipo que se estrena en este nivel (o "" si ninguno).
static func newest(level: int) -> String:
	for id in DATA:
		if DATA[id]["nivel"] == level and level > 1:
			return id
	return ""


static func _weight(id: String, level: int) -> int:
	return int(DATA[id]["peso"]) * (3 if DATA[id]["nivel"] == level and level > 1 else 1)


## Elige un tipo según su peso; el recién estrenado sale mucho más.
static func pick(r: RandomNumberGenerator, level: int, without: Array = []) -> String:
	var pool: Array = unlocked(level).filter(func(id): return not id in without)
	var total := 0
	for id in pool:
		total += _weight(id, level)
	var roll := r.randi_range(1, maxi(total, 1))
	for id in pool:
		roll -= _weight(id, level)
		if roll <= 0:
			return id
	return "soldado"


static func affixes_at(level: int) -> Array:
	return AFFIXES.keys().filter(func(id): return AFFIXES[id]["nivel"] <= level)


static func pick_affixes(r: RandomNumberGenerator, amount: int, level := 99) -> Array:
	var pool: Array = affixes_at(level)
	var out: Array = []
	for i in mini(amount, pool.size()):
		out.append(pool.pop_at(r.randi_range(0, pool.size() - 1)))
	return out
