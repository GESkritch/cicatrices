## Cómo cambia la fortaleza con el nivel de campaña y con cuántos juegan: más dura,
## enemigos nuevos y más por desbloquear. Lógica pura (sin 3D), fácil de probar y de ajustar.
extends RefCounted

const Foes = preload("res://src/core/foes.gd")
const Weapons = preload("res://src/core/weapons.gd")
const Boons = preload("res://src/core/boons.gd")
const Abilities = preload("res://src/actors/abilities.gd")
const EnemyGen = preload("res://src/core/enemy_gen.gd")

const FINAL := 50  # hasta aquí cada nivel trae algo nuevo; después sigue sin fin

## Cincuenta niveles, cincuenta lugares distintos: color, suelo, adornos ("adorno"), lo que flota ("aire"),
## fauna, qué elemento aguantan y temen, reglas (aliento, paso) y peligros propios. "estilo" es el de decor.gd.
const THEMES := [
	{"nombre": "Las Murallas", "niebla": Color(0.10, 0.09, 0.08), "ambiente": Color(0.68, 0.58, 0.51), "antorcha": Color(1.00, 0.65, 0.30), "luna": Color(0.96, 0.82, 0.72),
		"estilo": 0, "suelo": Color(0, 0, 0, 0), "resiste": "", "teme": "", "adorno": "ruinas", "aire": "",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": [],
		"aviso": ""},
	{"nombre": "Las Dunas Muertas", "niebla": Color(0.28, 0.21, 0.07), "ambiente": Color(0.68, 0.57, 0.34), "antorcha": Color(1.00, 0.74, 0.30), "luna": Color(0.96, 0.86, 0.67),
		"estilo": 0, "suelo": Color(0.85, 0.68, 0.34, 0.75), "resiste": "fuego", "teme": "hielo", "adorno": "arena", "aire": "arena",
		"aliento": 0.8, "paso": 1.0, "peligro": "", "fauna": ["bombardero", "lobo", "serpiente", "lancero"],
		"aviso": "El calor te ahoga: recuperas resistencia más lento."},
	{"nombre": "El Bosque Marchito", "niebla": Color(0.08, 0.11, 0.06), "ambiente": Color(0.50, 0.68, 0.37), "antorcha": Color(1.00, 0.82, 0.30), "luna": Color(0.79, 0.96, 0.67),
		"estilo": 0, "suelo": Color(0.20, 0.25, 0.11, 0.70), "resiste": "", "teme": "", "adorno": "arboles", "aire": "hojas",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["lobo", "oso", "jabali", "arana"],
		"aviso": ""},
	{"nombre": "Las Cumbres Heladas", "niebla": Color(0.15, 0.21, 0.28), "ambiente": Color(0.37, 0.50, 0.68), "antorcha": Color(0.30, 0.77, 1.00), "luna": Color(0.67, 0.79, 0.96),
		"estilo": 4, "suelo": Color(0.92, 0.96, 1.00, 0.65), "resiste": "hielo", "teme": "fuego", "adorno": "hielo", "aire": "hielo",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["lobo", "oso", "criomante", "jabali"],
		"aviso": ""},
	{"nombre": "El Pantano Podrido", "niebla": Color(0.08, 0.11, 0.02), "ambiente": Color(0.57, 0.68, 0.34), "antorcha": Color(0.82, 1.00, 0.30), "luna": Color(0.86, 0.96, 0.67),
		"estilo": 3, "suelo": Color(0.25, 0.35, 0.05, 0.55), "resiste": "veneno", "teme": "fuego", "adorno": "juncos", "aire": "juncos",
		"aliento": 1.0, "paso": 1.0, "peligro": "veneno", "fauna": ["serpiente", "arana", "rata", "chaman"],
		"aviso": "Charcos de veneno brotan del barro: muévete."},
	{"nombre": "Los Cuarteles Abandonados", "niebla": Color(0.08, 0.10, 0.13), "ambiente": Color(0.48, 0.56, 0.68), "antorcha": Color(1.00, 0.75, 0.40), "luna": Color(0.67, 0.79, 0.96),
		"estilo": 0, "suelo": Color(0.18, 0.24, 0.32, 0.55), "resiste": "", "teme": "", "adorno": "cajas", "aire": "polvo",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["escudero", "bruto", "caballero", "arquero"],
		"aviso": ""},
	{"nombre": "Las Cisternas Inundadas", "niebla": Color(0.02, 0.11, 0.18), "ambiente": Color(0.34, 0.54, 0.68), "antorcha": Color(0.30, 0.88, 1.00), "luna": Color(0.67, 0.84, 0.96),
		"estilo": 1, "suelo": Color(0.05, 0.34, 0.55, 0.62), "resiste": "fuego", "teme": "rayo", "adorno": "agua", "aire": "agua",
		"aliento": 1.0, "paso": 0.9, "peligro": "", "fauna": ["serpiente", "rata", "lancero", "escudero"],
		"aviso": "El agua frena a todos: cuesta más escapar."},
	{"nombre": "La Forja Negra", "niebla": Color(0.16, 0.05, 0.02), "ambiente": Color(0.68, 0.41, 0.34), "antorcha": Color(1.00, 0.51, 0.30), "luna": Color(0.96, 0.73, 0.67),
		"estilo": 2, "suelo": Color(0.35, 0.10, 0.03, 0.45), "resiste": "fuego", "teme": "hielo", "adorno": "brasas", "aire": "brasas",
		"aliento": 1.0, "paso": 1.0, "peligro": "fuego", "fauna": ["bruto", "portabrasas", "bombardero"],
		"aviso": "El suelo escupe fuego: sal de los círculos."},
	{"nombre": "El Jardín Carmesí", "niebla": Color(0.14, 0.06, 0.09), "ambiente": Color(0.68, 0.34, 0.45), "antorcha": Color(1.00, 0.30, 0.42), "luna": Color(0.96, 0.67, 0.77),
		"estilo": 0, "suelo": Color(0.20, 0.35, 0.17, 0.55), "resiste": "", "teme": "", "adorno": "flores", "aire": "petalos",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["asesino", "desangrador", "arana"],
		"aviso": ""},
	{"nombre": "Las Catacumbas", "niebla": Color(0.03, 0.10, 0.07), "ambiente": Color(0.34, 0.68, 0.51), "antorcha": Color(0.30, 1.00, 0.53), "luna": Color(0.67, 0.96, 0.82),
		"estilo": 1, "suelo": Color(0.04, 0.10, 0.08, 0.40), "resiste": "veneno", "teme": "fuego", "adorno": "tumbas", "aire": "huesos",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["nigromante", "espectro", "rata", "asesino"],
		"aviso": ""},
	{"nombre": "Las Cuevas de Cristal", "niebla": Color(0.13, 0.06, 0.16), "ambiente": Color(0.57, 0.34, 0.68), "antorcha": Color(0.88, 0.30, 1.00), "luna": Color(0.86, 0.67, 0.96),
		"estilo": 4, "suelo": Color(0.30, 0.20, 0.40, 0.50), "resiste": "rayo", "teme": "veneno", "adorno": "cristales", "aire": "luciernagas",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["gargola", "hechicero", "arana"],
		"aviso": ""},
	{"nombre": "La Meseta de las Tormentas", "niebla": Color(0.13, 0.14, 0.20), "ambiente": Color(0.44, 0.46, 0.68), "antorcha": Color(1.00, 0.94, 0.30), "luna": Color(0.67, 0.70, 0.96),
		"estilo": 0, "suelo": Color(0.36, 0.38, 0.45, 0.45), "resiste": "rayo", "teme": "veneno", "adorno": "ruinas", "aire": "agua",
		"aliento": 1.0, "paso": 1.0, "peligro": "rayos", "fauna": ["cuervo", "lancero", "hechicero"],
		"aviso": "Caen rayos: golpean a todos, también a ellos."},
	{"nombre": "El Hongal Luminoso", "niebla": Color(0.09, 0.04, 0.09), "ambiente": Color(0.68, 0.34, 0.68), "antorcha": Color(0.30, 1.00, 0.88), "luna": Color(0.96, 0.67, 0.96),
		"estilo": 3, "suelo": Color(0.19, 0.09, 0.22, 0.55), "resiste": "veneno", "teme": "hielo", "adorno": "hongos", "aire": "luciernagas",
		"aliento": 1.0, "paso": 1.0, "peligro": "veneno", "fauna": ["rata", "chaman", "arana", "alimana"],
		"aviso": "Las esporas dejan charcos venenosos."},
	{"nombre": "El Oasis Envenenado", "niebla": Color(0.24, 0.24, 0.08), "ambiente": Color(0.68, 0.68, 0.34), "antorcha": Color(0.65, 1.00, 0.30), "luna": Color(0.96, 0.96, 0.67),
		"estilo": 0, "suelo": Color(0.45, 0.55, 0.17, 0.60), "resiste": "veneno", "teme": "hielo", "adorno": "juncos", "aire": "arena",
		"aliento": 0.85, "paso": 1.0, "peligro": "veneno", "fauna": ["serpiente", "bombardero", "desangrador"],
		"aviso": "Calor y aguas malas: recuperas lento y hay charcos."},
	{"nombre": "El Cementerio Nevado", "niebla": Color(0.18, 0.21, 0.22), "ambiente": Color(0.54, 0.63, 0.68), "antorcha": Color(0.30, 1.00, 0.77), "luna": Color(0.77, 0.90, 0.96),
		"estilo": 4, "suelo": Color(0.85, 0.89, 0.90, 0.70), "resiste": "hielo", "teme": "rayo", "adorno": "tumbas", "aire": "hielo",
		"aliento": 1.0, "paso": 0.95, "peligro": "", "fauna": ["espectro", "nigromante", "lobo"],
		"aviso": "La nieve pesa en los pies."},
	{"nombre": "El Mercado Saqueado", "niebla": Color(0.17, 0.12, 0.08), "ambiente": Color(0.68, 0.51, 0.34), "antorcha": Color(1.00, 0.71, 0.30), "luna": Color(0.96, 0.82, 0.67),
		"estilo": 0, "suelo": Color(0.38, 0.25, 0.15, 0.45), "resiste": "", "teme": "", "adorno": "cajas", "aire": "hojas",
		"aliento": 1.15, "paso": 1.0, "peligro": "", "fauna": ["saqueador", "asesino", "arquero", "alimana"],
		"aviso": "Aire fresco: recuperas resistencia antes."},
	{"nombre": "La Caldera", "niebla": Color(0.22, 0.03, 0.01), "ambiente": Color(0.68, 0.37, 0.34), "antorcha": Color(1.00, 0.77, 0.30), "luna": Color(0.96, 0.70, 0.67),
		"estilo": 2, "suelo": Color(0.55, 0.20, 0.03, 0.60), "resiste": "fuego", "teme": "hielo", "adorno": "brasas", "aire": "ceniza",
		"aliento": 0.8, "paso": 1.0, "peligro": "fuego", "fauna": ["portabrasas", "bombardero", "furioso"],
		"aviso": "La caldera hierve: fuego y poco aliento."},
	{"nombre": "La Biblioteca Sumergida", "niebla": Color(0.05, 0.11, 0.12), "ambiente": Color(0.34, 0.65, 0.68), "antorcha": Color(1.00, 0.82, 0.30), "luna": Color(0.67, 0.94, 0.96),
		"estilo": 1, "suelo": Color(0.11, 0.31, 0.35, 0.60), "resiste": "hielo", "teme": "rayo", "adorno": "cajas", "aire": "luciernagas",
		"aliento": 1.0, "paso": 0.92, "peligro": "", "fauna": ["hechicero", "custodio", "espectro"],
		"aviso": "El agua te frena."},
	{"nombre": "La Colmena Oscura", "niebla": Color(0.12, 0.09, 0.01), "ambiente": Color(0.68, 0.60, 0.34), "antorcha": Color(1.00, 0.88, 0.30), "luna": Color(0.96, 0.89, 0.67),
		"estilo": 3, "suelo": Color(0.30, 0.22, 0.05, 0.55), "resiste": "veneno", "teme": "fuego", "adorno": "raices", "aire": "juncos",
		"aliento": 1.0, "paso": 0.95, "peligro": "", "fauna": ["arana", "alimana", "rata"],
		"aviso": "El suelo pegajoso te frena."},
	{"nombre": "El Santuario Blanco", "niebla": Color(0.42, 0.41, 0.39), "ambiente": Color(0.68, 0.67, 0.64), "antorcha": Color(1.00, 0.93, 0.65), "luna": Color(0.96, 0.95, 0.90),
		"estilo": 5, "suelo": Color(0.95, 0.93, 0.87, 0.50), "resiste": "", "teme": "", "adorno": "ruinas", "aire": "petalos",
		"aliento": 1.15, "paso": 1.0, "peligro": "", "fauna": ["caballero", "custodio", "abanderado"],
		"aviso": "Aquí se respira: recuperas resistencia antes."},
	{"nombre": "El Glaciar Partido", "niebla": Color(0.10, 0.22, 0.24), "ambiente": Color(0.34, 0.62, 0.68), "antorcha": Color(0.30, 0.94, 1.00), "luna": Color(0.67, 0.91, 0.96),
		"estilo": 4, "suelo": Color(0.50, 0.85, 0.90, 0.70), "resiste": "hielo", "teme": "fuego", "adorno": "cristales", "aire": "hielo",
		"aliento": 1.0, "paso": 1.08, "peligro": "escarcha", "fauna": ["criomante", "oso", "jabali"],
		"aviso": "Hielo: todos corren más y la escarcha brota del suelo."},
	{"nombre": "Las Minas Hundidas", "niebla": Color(0.06, 0.05, 0.03), "ambiente": Color(0.68, 0.53, 0.37), "antorcha": Color(1.00, 0.79, 0.30), "luna": Color(0.96, 0.82, 0.67),
		"estilo": 2, "suelo": Color(0.18, 0.15, 0.10, 0.50), "resiste": "rayo", "teme": "veneno", "adorno": "cristales", "aire": "polvo",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["gargola", "bruto", "coloso", "rata"],
		"aviso": ""},
	{"nombre": "El Coliseo", "niebla": Color(0.20, 0.16, 0.10), "ambiente": Color(0.68, 0.54, 0.34), "antorcha": Color(1.00, 0.67, 0.30), "luna": Color(0.96, 0.84, 0.67),
		"estilo": 0, "suelo": Color(0.65, 0.53, 0.36, 0.65), "resiste": "", "teme": "", "adorno": "ruinas", "aire": "arena",
		"aliento": 1.0, "paso": 1.05, "peligro": "", "fauna": ["furioso", "caballero", "lancero", "bruto"],
		"aviso": "Arena firme: todos pelean más rápido."},
	{"nombre": "Las Raíces del Mundo", "niebla": Color(0.04, 0.08, 0.04), "ambiente": Color(0.34, 0.68, 0.40), "antorcha": Color(0.59, 1.00, 0.30), "luna": Color(0.67, 0.96, 0.72),
		"estilo": 3, "suelo": Color(0.22, 0.14, 0.09, 0.65), "resiste": "veneno", "teme": "fuego", "adorno": "raices", "aire": "hojas",
		"aliento": 1.0, "paso": 0.95, "peligro": "", "fauna": ["oso", "arana", "chaman", "serpiente"],
		"aviso": "Las raíces estorban el paso."},
	{"nombre": "La Torre del Rayo", "niebla": Color(0.07, 0.04, 0.15), "ambiente": Color(0.43, 0.34, 0.68), "antorcha": Color(0.30, 0.30, 1.00), "luna": Color(0.74, 0.67, 0.96),
		"estilo": 5, "suelo": Color(0.12, 0.09, 0.30, 0.50), "resiste": "rayo", "teme": "hielo", "adorno": "cristales", "aire": "ceniza",
		"aliento": 1.0, "paso": 1.0, "peligro": "rayos", "fauna": ["hechicero", "cuervo", "gargola"],
		"aviso": "La torre descarga rayos sobre todos."},
	{"nombre": "El Desierto de Sal", "niebla": Color(0.33, 0.36, 0.36), "ambiente": Color(0.63, 0.68, 0.68), "antorcha": Color(1.00, 0.82, 0.65), "luna": Color(0.88, 0.96, 0.96),
		"estilo": 0, "suelo": Color(0.98, 0.95, 0.92, 0.75), "resiste": "hielo", "teme": "fuego", "adorno": "cristales", "aire": "polvo",
		"aliento": 0.75, "paso": 1.0, "peligro": "", "fauna": ["lancero", "arquero", "segador"],
		"aviso": "La sal reseca: recuperas resistencia muy lento."},
	{"nombre": "El Matadero", "niebla": Color(0.10, 0.03, 0.03), "ambiente": Color(0.68, 0.34, 0.34), "antorcha": Color(1.00, 0.39, 0.30), "luna": Color(0.96, 0.67, 0.67),
		"estilo": 2, "suelo": Color(0.25, 0.04, 0.06, 0.55), "resiste": "", "teme": "", "adorno": "huesos", "aire": "brasas",
		"aliento": 1.0, "paso": 1.05, "peligro": "", "fauna": ["desangrador", "carcelero", "furioso", "lobo"],
		"aviso": "Huele a sangre: todos están más rápidos."},
	{"nombre": "El Abismo de Niebla", "niebla": Color(0.24, 0.27, 0.34), "ambiente": Color(0.48, 0.54, 0.68), "antorcha": Color(0.65, 0.30, 1.00), "luna": Color(0.67, 0.77, 0.96),
		"estilo": 1, "suelo": Color(0.08, 0.10, 0.14, 0.55), "resiste": "", "teme": "", "adorno": "arboles", "aire": "ceniza",
		"aliento": 1.0, "paso": 1.0, "peligro": "", "fauna": ["espectro", "asesino", "segador"],
		"aviso": ""},
	{"nombre": "La Ciudadela en Llamas", "niebla": Color(0.26, 0.10, 0.03), "ambiente": Color(0.68, 0.45, 0.34), "antorcha": Color(1.00, 0.59, 0.30), "luna": Color(0.96, 0.77, 0.67),
		"estilo": 5, "suelo": Color(0.20, 0.14, 0.06, 0.60), "resiste": "fuego", "teme": "hielo", "adorno": "ruinas", "aire": "brasas",
		"aliento": 1.0, "paso": 1.0, "peligro": "fuego", "fauna": ["caballero", "abanderado", "portabrasas", "coloso"],
		"aviso": "La ciudadela arde a tu alrededor."},
	{"nombre": "El Trono de Ceniza", "niebla": Color(0.09, 0.07, 0.13), "ambiente": Color(0.46, 0.34, 0.68), "antorcha": Color(0.65, 0.30, 1.00), "luna": Color(0.78, 0.67, 0.96),
		"estilo": 5, "suelo": Color(0.22, 0.15, 0.34, 0.40), "resiste": "rayo", "teme": "veneno", "adorno": "ceniza", "aire": "ceniza",
		"aliento": 1.0, "paso": 1.0, "peligro": "rayos", "fauna": ["caballero", "gargola", "hechicero", "segador"],
		"aviso": "El trono castiga con rayos a quien se queda quieto."},
	{"nombre": "El Tesoro Sepultado", "niebla": Color(0.17, 0.14, 0.05), "ambiente": Color(0.68, 0.60, 0.32), "antorcha": Color(1.00, 0.80, 0.15), "luna": Color(0.96, 0.91, 0.72),
		"estilo": 0, "suelo": Color(0.75, 0.58, 0.12, 0.55), "resiste": "", "teme": "", "adorno": "oro", "aire": "destellos",
		"aliento": 1.00, "paso": 1.00, "peligro": "", "fauna": ["duelista", "saqueador", "caballero", "escudero"],
		"aviso": ""},
	{"nombre": "La Relojería Detenida", "niebla": Color(0.17, 0.13, 0.09), "ambiente": Color(0.68, 0.57, 0.45), "antorcha": Color(1.00, 0.70, 0.40), "luna": Color(0.96, 0.88, 0.81),
		"estilo": 2, "suelo": Color(0.42, 0.30, 0.18, 0.60), "resiste": "veneno", "teme": "rayo", "adorno": "engranajes", "aire": "polvo",
		"aliento": 1.00, "paso": 1.00, "peligro": "", "fauna": ["duelista", "custodio", "arquero", "gargola"],
		"aviso": ""},
	{"nombre": "El Arrecife Hundido", "niebla": Color(0.05, 0.17, 0.16), "ambiente": Color(0.32, 0.68, 0.65), "antorcha": Color(0.15, 1.00, 0.93), "luna": Color(0.72, 0.96, 0.94),
		"estilo": 1, "suelo": Color(0.04, 0.42, 0.40, 0.60), "resiste": "fuego", "teme": "rayo", "adorno": "coral", "aire": "burbujas",
		"aliento": 1.00, "paso": 0.90, "peligro": "", "fauna": ["zapador", "duelista", "serpiente", "lancero", "desangrador"],
		"aviso": "El agua te pesa en los pies."},
	{"nombre": "Las Jaulas Colgantes", "niebla": Color(0.15, 0.14, 0.17), "ambiente": Color(0.61, 0.58, 0.68), "antorcha": Color(0.77, 0.65, 1.00), "luna": Color(0.92, 0.89, 0.96),
		"estilo": 1, "suelo": Color(0.16, 0.15, 0.19, 0.62), "resiste": "", "teme": "", "adorno": "jaulas", "aire": "ceniza",
		"aliento": 1.00, "paso": 1.00, "peligro": "", "fauna": ["zapador", "carcelero", "cuervo", "verdugo"],
		"aviso": ""},
	{"nombre": "La Capilla de las Velas", "niebla": Color(0.17, 0.09, 0.06), "ambiente": Color(0.68, 0.45, 0.35), "antorcha": Color(1.00, 0.44, 0.20), "luna": Color(0.96, 0.81, 0.74),
		"estilo": 5, "suelo": Color(0.30, 0.08, 0.08, 0.55), "resiste": "", "teme": "", "adorno": "velas", "aire": "humo",
		"aliento": 1.00, "paso": 1.00, "peligro": "", "fauna": ["brincador", "duelista", "nigromante", "espectro", "desangrador"],
		"aviso": ""},
	{"nombre": "El Nido", "niebla": Color(0.11, 0.17, 0.07), "ambiente": Color(0.50, 0.68, 0.37), "antorcha": Color(0.56, 1.00, 0.25), "luna": Color(0.84, 0.96, 0.76),
		"estilo": 3, "suelo": Color(0.28, 0.24, 0.10, 0.60), "resiste": "veneno", "teme": "fuego", "adorno": "huevos", "aire": "polvo",
		"aliento": 1.00, "paso": 1.00, "peligro": "veneno", "fauna": ["brincador", "duelista", "arana", "rata", "alimana", "serpiente"],
		"aviso": "Los huevos revientan en veneno."},
	{"nombre": "El Campo de las Espadas", "niebla": Color(0.17, 0.13, 0.12), "ambiente": Color(0.68, 0.55, 0.53), "antorcha": Color(1.00, 0.61, 0.55), "luna": Color(0.96, 0.87, 0.86),
		"estilo": 0, "suelo": Color(0.36, 0.28, 0.24, 0.60), "resiste": "", "teme": "", "adorno": "armas", "aire": "arena",
		"aliento": 1.00, "paso": 1.05, "peligro": "", "fauna": ["artillero", "brincador", "segador", "caballero", "furioso"],
		"aviso": "Terreno de duelo: todos van más rápido."},
	{"nombre": "El Salón de los Espejos", "niebla": Color(0.11, 0.15, 0.17), "ambiente": Color(0.50, 0.61, 0.68), "antorcha": Color(0.50, 0.79, 1.00), "luna": Color(0.84, 0.91, 0.96),
		"estilo": 5, "suelo": Color(0.72, 0.78, 0.86, 0.60), "resiste": "rayo", "teme": "veneno", "adorno": "espejos", "aire": "destellos",
		"aliento": 1.00, "paso": 1.00, "peligro": "", "fauna": ["artillero", "zapador", "hechicero", "asesino", "espectro"],
		"aviso": ""},
	{"nombre": "La Cantera de Obsidiana", "niebla": Color(0.14, 0.07, 0.17), "ambiente": Color(0.60, 0.37, 0.68), "antorcha": Color(0.81, 0.25, 1.00), "luna": Color(0.91, 0.76, 0.96),
		"estilo": 2, "suelo": Color(0.08, 0.04, 0.10, 0.65), "resiste": "fuego", "teme": "hielo", "adorno": "cristales", "aire": "brasas",
		"aliento": 1.00, "paso": 1.00, "peligro": "fuego", "fauna": ["magnetista", "coloso", "portabrasas", "bombardero"],
		"aviso": "La piedra negra escupe fuego."},
	{"nombre": "El Trono de las Mareas", "niebla": Color(0.05, 0.08, 0.17), "ambiente": Color(0.32, 0.41, 0.68), "antorcha": Color(0.15, 0.36, 1.00), "luna": Color(0.72, 0.78, 0.96),
		"estilo": 1, "suelo": Color(0.06, 0.18, 0.50, 0.62), "resiste": "hielo", "teme": "rayo", "adorno": "coral", "aire": "agua",
		"aliento": 1.00, "paso": 0.90, "peligro": "", "fauna": ["magnetista", "brincador", "escudero", "serpiente", "hechicero"],
		"aviso": "El agua frena a todos."},
	{"nombre": "El Desierto de Vidrio", "niebla": Color(0.13, 0.17, 0.16), "ambiente": Color(0.55, 0.68, 0.65), "antorcha": Color(0.60, 1.00, 0.90), "luna": Color(0.88, 0.96, 0.94),
		"estilo": 0, "suelo": Color(0.62, 0.92, 0.82, 0.65), "resiste": "rayo", "teme": "veneno", "adorno": "cristales", "aire": "arena",
		"aliento": 0.80, "paso": 1.00, "peligro": "rayos", "fauna": ["lanzallamas", "duelista", "lancero", "arquero", "gargola"],
		"aviso": "Caen rayos y cuesta respirar."},
	{"nombre": "El Huerto de Huesos", "niebla": Color(0.16, 0.17, 0.11), "ambiente": Color(0.64, 0.68, 0.50), "antorcha": Color(0.88, 1.00, 0.50), "luna": Color(0.93, 0.96, 0.84),
		"estilo": 3, "suelo": Color(0.40, 0.40, 0.26, 0.55), "resiste": "veneno", "teme": "fuego", "adorno": "arboles", "aire": "huesos",
		"aliento": 1.00, "paso": 1.00, "peligro": "", "fauna": ["lanzallamas", "artillero", "nigromante", "lobo", "segador"],
		"aviso": ""},
	{"nombre": "La Fundición Helada", "niebla": Color(0.08, 0.15, 0.17), "ambiente": Color(0.40, 0.61, 0.68), "antorcha": Color(0.30, 0.82, 1.00), "luna": Color(0.78, 0.91, 0.96),
		"estilo": 4, "suelo": Color(0.58, 0.66, 0.74, 0.62), "resiste": "hielo", "teme": "fuego", "adorno": "engranajes", "aire": "hielo",
		"aliento": 1.00, "paso": 1.05, "peligro": "escarcha", "fauna": ["trampero", "zapador", "criomante", "bruto", "custodio"],
		"aviso": "Hielo bajo los pies."},
	{"nombre": "Las Alcantarillas", "niebla": Color(0.07, 0.17, 0.06), "ambiente": Color(0.38, 0.68, 0.35), "antorcha": Color(0.27, 1.00, 0.20), "luna": Color(0.76, 0.96, 0.74),
		"estilo": 1, "suelo": Color(0.14, 0.24, 0.06, 0.65), "resiste": "veneno", "teme": "hielo", "adorno": "cajas", "aire": "burbujas",
		"aliento": 0.90, "paso": 0.95, "peligro": "veneno", "fauna": ["trampero", "magnetista", "rata", "alimana", "saqueador"],
		"aviso": "El aire pesa y el agua envenena."},
	{"nombre": "El Observatorio Roto", "niebla": Color(0.08, 0.07, 0.17), "ambiente": Color(0.40, 0.37, 0.68), "antorcha": Color(0.31, 0.25, 1.00), "luna": Color(0.78, 0.76, 0.96),
		"estilo": 5, "suelo": Color(0.14, 0.12, 0.34, 0.55), "resiste": "", "teme": "", "adorno": "espejos", "aire": "luciernagas",
		"aliento": 1.00, "paso": 1.00, "peligro": "rayos", "fauna": ["vengador", "brincador", "cuervo", "hechicero", "arquero"],
		"aviso": "El cielo abierto descarga rayos."},
	{"nombre": "Los Sembrados en Llamas", "niebla": Color(0.17, 0.09, 0.03), "ambiente": Color(0.68, 0.45, 0.25), "antorcha": Color(1.00, 0.47, 0.00), "luna": Color(0.96, 0.81, 0.67),
		"estilo": 3, "suelo": Color(0.46, 0.24, 0.05, 0.60), "resiste": "fuego", "teme": "hielo", "adorno": "juncos", "aire": "humo",
		"aliento": 0.90, "paso": 1.00, "peligro": "fuego", "fauna": ["vengador", "lanzallamas", "jabali", "furioso", "portabrasas"],
		"aviso": "El campo arde."},
	{"nombre": "El Glaciar de los Muertos", "niebla": Color(0.09, 0.16, 0.17), "ambiente": Color(0.45, 0.66, 0.68), "antorcha": Color(0.40, 0.95, 1.00), "luna": Color(0.81, 0.95, 0.96),
		"estilo": 4, "suelo": Color(0.70, 0.86, 0.94, 0.72), "resiste": "hielo", "teme": "fuego", "adorno": "tumbas", "aire": "destellos",
		"aliento": 1.00, "paso": 0.95, "peligro": "escarcha", "fauna": ["centinela", "artillero", "espectro", "criomante", "oso"],
		"aviso": "La escarcha sube desde las tumbas."},
	{"nombre": "La Bóveda Real", "niebla": Color(0.17, 0.09, 0.13), "ambiente": Color(0.68, 0.43, 0.55), "antorcha": Color(1.00, 0.35, 0.68), "luna": Color(0.96, 0.79, 0.88),
		"estilo": 5, "suelo": Color(0.40, 0.12, 0.28, 0.55), "resiste": "", "teme": "", "adorno": "oro", "aire": "polvo",
		"aliento": 1.00, "paso": 1.00, "peligro": "", "fauna": ["centinela", "trampero", "caballero", "abanderado", "coloso"],
		"aviso": ""},
	{"nombre": "El Umbral Vivo", "niebla": Color(0.17, 0.05, 0.06), "ambiente": Color(0.68, 0.32, 0.35), "antorcha": Color(1.00, 0.15, 0.22), "luna": Color(0.96, 0.72, 0.74),
		"estilo": 3, "suelo": Color(0.38, 0.06, 0.10, 0.62), "resiste": "veneno", "teme": "fuego", "adorno": "huevos", "aire": "ceniza",
		"aliento": 1.00, "paso": 1.05, "peligro": "veneno", "fauna": ["eco", "magnetista", "desangrador", "arana", "verdugo"],
		"aviso": "La fortaleza respira: todo se mueve más rápido."},
	{"nombre": "El Corazón de la Fortaleza", "niebla": Color(0.17, 0.07, 0.03), "ambiente": Color(0.68, 0.37, 0.27), "antorcha": Color(1.00, 0.27, 0.05), "luna": Color(0.96, 0.75, 0.69),
		"estilo": 5, "suelo": Color(0.22, 0.06, 0.03, 0.65), "resiste": "", "teme": "", "adorno": "velas", "aire": "ceniza",
		"aliento": 1.00, "paso": 1.00, "peligro": "fuego", "fauna": ["eco", "vengador", "caballero", "segador", "coloso", "abanderado"],
		"aviso": "El último lugar. Todo arde."},
]

const BossForms = preload("res://src/actors/boss_forms.gd")

## Ataques del comandante y desde qué nivel los conoce. "marca" solo sale con compañeros.
const BOSS_ATTACKS := {"barrido": 1, "salto": 1, "embestida": 2, "lluvia": 3, "ola": 5, "mazazos": 7,
	"cruz": 11, "tormenta": 16, "vortice": 21}
const BOSS_NAMES := {"barrido": "Torbellino", "salto": "Aplastamiento", "embestida": "Embestida", "lluvia": "Lluvia de ceniza",
	"ola": "Ola de ceniza", "mazazos": "Tres mazazos", "cruz": "Cruz de fuego", "tormenta": "Tormenta de ceniza", "vortice": "Vórtice"}

## Bestias legendarias que se cazan en su guarida cada cinco niveles.
const HUNTS := {5: "oso", 10: "jabali", 15: "arana", 20: "lobo", 25: "serpiente", 30: "cuervo", 35: "oso", 40: "arana", 45: "lobo", 50: "serpiente"}
const HUNT_NAMES := {"oso": "El Viejo Oso", "jabali": "Colmillo de Hierro", "arana": "La Tejedora", "lobo": "El Alfa Gris",
	"serpiente": "La Sierpe Ancestral", "cuervo": "El Cuervo de Ceniza"}


## Los primeros niveles perdonan: 0 en el primero, 1 (sin ayuda) desde el sexto.
static func settled(level: int) -> float:
	return clampf((level - 1) / 5.0, 0.0, 1.0)


## Descuento de vida y de golpes a los enemigos mientras se aprende.
static func early_hp(level: int) -> float:
	return lerpf(0.94, 1.1, settled(level))


static func early_damage(level: int) -> float:
	return lerpf(0.9, 1.12, settled(level))


static func hp(level: int) -> float:
	return 1.0 + 0.12 * minf(level - 1, 9) + 0.08 * maxf(level - 10, 0)


static func damage(level: int) -> float:
	return 1.0 + 0.08 * minf(level - 1, 9) + 0.045 * maxf(level - 10, 0)


static func speed(level: int) -> float:
	return 1.0 + minf(0.015 * (level - 1), 0.16)


static func aggression(level: int) -> float:
	return 1.05 + minf(0.045 * (level - 1), 0.8)


## Cuánto avisa en rojo un soldado antes de pegar (cada vez menos).
static func warning(level: int) -> float:
	return maxf(1.35 - 0.035 * (level - 1), 1.02)


## Cuántos enemigos pueden atacar a la vez, además de uno por jugador.
static func attackers(level: int) -> int:
	if level < 5:
		return 1
	return 2 if level < 14 else 3


## Guardias por sala: [mínimo, máximo].
static func guards(level: int) -> Array:
	if level <= 1:
		return [2, 2]
	if level <= 8:
		return [2, 3]
	return [3, 4]


static func captains(level: int, players := 1) -> int:
	return clampi(1 + level / 3, 1, 7) + [0, 0, 1, 1, 2][clampi(players, 1, 4)]


## Cuántos capitanes vivos guarda la crónica.
static func roster(level: int) -> int:
	return clampi(6 + level / 2, 6, 18)


static func affix_chance(level: int, players := 1) -> float:
	if level < 3:
		return 0.0
	return minf(0.08 + 0.022 * (level - 3), 0.45) + 0.06 * (players - 1)


static func affix_count(level: int) -> int:
	if level < 10:
		return 1
	return 2 if level < 24 else 3


## Salas del camino principal: [mínimo, máximo].
static func path_rooms(level: int) -> Array:
	if level <= 1:
		return [6, 7]
	if level <= 3:
		return [7, 8]
	if level <= 7:
		return [8, 9]
	return [9, 11] if level <= 15 else [10, 12]


static func branches(level: int) -> Array:
	if level <= 1:
		return [3, 4]
	if level <= 5:
		return [4, 5]
	return [5, 6] if level <= 15 else [6, 8]


static func theme_index(level: int) -> int:
	return posmod(level - 1, THEMES.size())


static func theme(level: int) -> Dictionary:
	return THEMES[theme_index(level)]


## Cada tres niveles hay un lugarteniente a mitad de la fortaleza.
static func has_sub(level: int) -> bool:
	return level >= 3 and level % 3 == 0


static func boss_attacks(level: int, players := 1) -> Array:
	var out: Array = BossForms.of(level)["ataques"].duplicate()
	if players < 2 and out.size() > 1:
		out.erase("marca")
	return out


## El primer comandante es para aprender: algo menos de vida y golpes.
static func boss_strength(level: int) -> float:
	return minf(1.0 + 0.06 * (level - 1), 1.18)


static func boss_warning(level: int) -> float:
	return maxf(1.0 - 0.025 * (level - 1), 0.72)


static func boss_pause(level: int, players := 1) -> float:
	return maxf(1.0 - 0.035 * (level - 1), 0.62) * (1.0 - 0.07 * (players - 1))


## Con compañeros, la fortaleza se pone más brava: vida y daño de todos.
static func crowd_hp(players: int, level := FINAL) -> float:
	return 1.0 + lerpf(0.6, 0.8, settled(level)) * (players - 1)


static func crowd_damage(players: int, level := FINAL) -> float:
	return 1.0 + 0.11 * (players - 1) * lerpf(0.5, 1.0, settled(level))


## Comandante y lugarteniente aguantan todavía más: todos pegan al mismo a la vez.
static func crowd_boss(players: int) -> float:
	return 1.0 + 0.15 * (players - 1)


## La bestia legendaria de este nivel ("" si no hay): fija cada cinco niveles y,
## desde el seis, a veces aparece otra ya conocida.
static func hunt(level: int, roll: float) -> String:
	if HUNTS.has(level):
		return HUNTS[level]
	var beasts: Array = HUNTS.values()
	if level > FINAL:
		return beasts[level % beasts.size()] if roll < 0.6 else ""
	var seen: Array = HUNTS.keys().filter(func(l): return l < level)
	if level >= 6 and not seen.is_empty() and roll < 0.18:
		return HUNTS[seen[int(roll * 1000.0) % seen.size()]]
	return ""


## Lo que se estrena en un nivel, en frases cortas.
static func news(level: int) -> Array:
	var out: Array = []
	if level <= 1:
		return out
	if has_sub(level):
		out.append("Un lugarteniente ronda la fortaleza")
	if level == 2:
		out.append("Herido, el comandante usa un ataque mayor")
	if theme_index(level) != theme_index(level - 1):
		out.append("Nueva zona: %s" % theme(level)["nombre"])
	for id in Foes.DATA:
		if Foes.DATA[id]["nivel"] == level:
			out.append("Nuevo enemigo: %s" % Foes.DATA[id]["nombre"])
	if HUNTS.has(level):
		out.append("Cacería: %s" % HUNT_NAMES[HUNTS[level]])
	for id in Foes.AFFIXES:
		if Foes.AFFIXES[id]["nivel"] == level:
			out.append("Nueva rareza: %s" % Foes.AFFIXES[id]["nombre"])
	for id in EnemyGen.DONES:
		if EnemyGen.DONES[id][2] == level:
			out.append("Capitanes con don nuevo: %s" % EnemyGen.DONES[id][0])
	for id in Weapons.ORDER:
		if Weapons.DATA[id]["nivel"] == level:
			out.append("Nueva arma: %s" % Weapons.DATA[id]["nombre"])
	for id in Abilities.ORDER:
		if Abilities.DATA[id]["nivel"] == level:
			out.append("Nueva habilidad: %s" % Abilities.DATA[id]["nombre"])
	var boons: Array = []
	for id in Boons.DATA:
		if Boons.DATA[id][2] == level:
			boons.append(Boons.DATA[id][0])
	if not boons.is_empty():
		out.append("Nuevas mejoras de asalto: %s" % ", ".join(boons))
	for id in BOSS_ATTACKS:
		if BOSS_ATTACKS[id] == level:
			out.append("El comandante aprende: %s" % BOSS_NAMES[id])
	match level:
		2:
			out.append("Llega el mercader. Y ojo con los cofres")
		3:
			out.append("Salas de desafío y pactos de ceniza")
	return out
