## Cincuenta comandantes, uno por nivel. Cada uno tiene su ataque propio ("firma") que nadie más usa, su mezcla
## de ataques, arma, vida, daño, velocidad y mañas. Algunos se sirven del mapa (columnas, braseros, el peligro
## de la zona o sus propias trampas). Cada cinco niveles hay un jefe de planta, más duro.
extends RefCounted

const Fortress = preload("res://src/world/fortress.gd")
const Levels = preload("res://src/core/levels.gd")

const PLANTA := 5

const FORMS := [
	{"titulo": "Señor de las Murallas", "color": Color(1.00, 0.48, 0.10), "tamano": 1.15, "velocidad": 1.08,
		"ataques": ["barrido", "salto"], "arma": "espada", "vida": 1.0, "dano": 1.0, "paso": 1.0, "calma": 1.0,
		"firma": "anillo", "manas": [], "mapa": [], "planta": false,
		"aviso": "Marca un anillo de fuego y una llamarada bajo tus pies."},
	{"titulo": "el Rey de las Dunas", "color": Color(1.00, 0.70, 0.10), "tamano": 1.15, "velocidad": 1.08,
		"ataques": ["embestida", "salto"], "arma": "sable", "vida": 0.95, "dano": 1.0, "paso": 1.1, "calma": 1.0,
		"firma": "arenas", "manas": ["parpadeo"], "mapa": [], "planta": false,
		"aviso": "La arena te atrapa, y cuando lo hieres mucho desaparece."},
	{"titulo": "la Madre del Bosque", "color": Color(0.53, 1.00, 0.30), "tamano": 1.25, "velocidad": 1.08,
		"ataques": ["barrido", "embestida"], "arma": "hacha", "vida": 1.15, "dano": 0.95, "paso": 0.95, "calma": 1.0,
		"firma": "tablero", "manas": ["regen"], "mapa": ["cataclismo"], "planta": false,
		"aviso": "Las raíces brotan por casillas. Se cura si lo dejas en paz."},
	{"titulo": "Heraldo del Hielo", "color": Color(0.50, 0.75, 1.00), "tamano": 1.15, "velocidad": 1.08,
		"ataques": ["ola", "barrido"], "arma": "lanza", "vida": 1.2, "dano": 0.9, "paso": 0.85, "calma": 1.0,
		"firma": "hileras", "manas": ["escarcha"], "mapa": [], "planta": false,
		"aviso": "Su escarcha te frena si te acercas: entra, pega y sal."},
	{"titulo": "el Portapeste", "color": Color(0.53, 1.00, 0.20), "tamano": 1.25, "velocidad": 1.08,
		"ataques": ["lluvia", "vortice"], "arma": "mayal", "vida": 2.44, "dano": 1.11, "paso": 0.9, "calma": 0.75,
		"firma": "charcos", "manas": ["regen", "escolta", "peligro"], "mapa": ["sellos", "cataclismo"], "planta": true,
		"aviso": "Aviva los venenos del pantano, llama ayuda y se cura solo."},
	{"titulo": "el Capitán Desertor", "color": Color(1.00, 0.73, 0.60), "tamano": 1.1, "velocidad": 1.08,
		"ataques": ["embestida", "barrido"], "arma": "alabarda", "vida": 1.1, "dano": 1.05, "paso": 1.05, "calma": 1.0,
		"firma": "paredes", "manas": ["escolta"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Lanza dos líneas que cruzan la sala y llama a sus soldados."},
	{"titulo": "el Guardián Ahogado", "color": Color(0.20, 0.80, 1.00), "tamano": 1.25, "velocidad": 1.08,
		"ataques": ["vortice", "ola"], "arma": "guadana", "vida": 1.25, "dano": 0.95, "paso": 0.85, "calma": 1.0,
		"firma": "mareas", "manas": ["columnas"], "mapa": [], "planta": false,
		"aviso": "Su coraza solo cede junto a una columna: llévalo hasta ellas."},
	{"titulo": "el Maestro Herrero", "color": Color(1.00, 0.32, 0.10), "tamano": 1.35, "velocidad": 1.08,
		"ataques": ["mazazos", "cruz"], "arma": "martillo", "vida": 1.4, "dano": 1.15, "paso": 0.75, "calma": 1.0,
		"firma": "fraguas", "manas": ["coraza"], "mapa": ["cataclismo"], "planta": false,
		"aviso": "Coraza de hierro: pégale justo después de que ataque."},
	{"titulo": "la Rosa Sangrienta", "color": Color(1.00, 0.20, 0.40), "tamano": 1.1, "velocidad": 1.2,
		"ataques": ["embestida", "cruz"], "arma": "estoque", "vida": 0.85, "dano": 1.15, "paso": 1.35, "calma": 1.0,
		"firma": "petalos", "manas": ["vampiro"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Cada golpe que te da lo cura: no cambies golpes."},
	{"titulo": "el Señor de los Huesos", "color": Color(0.40, 1.00, 0.60), "tamano": 1.3, "velocidad": 1.08,
		"ataques": ["mazazos", "lluvia"], "arma": "guadana", "vida": 2.44, "dano": 1.24, "paso": 0.9, "calma": 0.75,
		"firma": "cercos", "manas": ["escolta", "coraza", "trampa"], "mapa": ["sellos", "cataclismo", "ceniza"], "planta": true,
		"aviso": "Te encierra en cercos. Sus propios cercos lo hieren: arrástralo dentro."},
	{"titulo": "la Araña de Cristal", "color": Color(0.85, 0.40, 1.00), "tamano": 1.15, "velocidad": 1.2,
		"ataques": ["salto", "lluvia"], "arma": "dagas", "vida": 0.8, "dano": 1.1, "paso": 1.35, "calma": 1.0,
		"firma": "estrella", "manas": ["esquivo"], "mapa": ["sellos"], "planta": false,
		"aviso": "Muy escurridiza: pega cuando esté recuperándose."},
	{"titulo": "la Voz de la Tormenta", "color": Color(0.70, 0.60, 1.00), "tamano": 1.12, "velocidad": 1.2,
		"ataques": ["tormenta", "salto"], "arma": "estoque", "vida": 0.8, "dano": 0.95, "paso": 1.3, "calma": 1.0,
		"firma": "rayos", "manas": ["escudo", "peligro"], "mapa": ["cadena"], "planta": false,
		"aviso": "Rompe su escudo de estática. La tormenta cae más seguido."},
	{"titulo": "el Gran Hongo", "color": Color(1.00, 0.40, 1.00), "tamano": 1.4, "velocidad": 1.08,
		"ataques": ["lluvia", "ola"], "arma": "martillo", "vida": 1.55, "dano": 0.9, "paso": 0.65, "calma": 1.0,
		"firma": "esporas", "manas": ["regen"], "mapa": [], "planta": false,
		"aviso": "Llena la sala de esporas y se cura: no te alejes mucho."},
	{"titulo": "la Sierpe del Oasis", "color": Color(0.87, 1.00, 0.20), "tamano": 1.15, "velocidad": 1.2,
		"ataques": ["embestida", "lluvia"], "arma": "lanza", "vida": 1.0, "dano": 1.05, "paso": 1.2, "calma": 1.0,
		"firma": "serpiente", "manas": ["estela"], "mapa": ["cadena"], "planta": false,
		"aviso": "Deja veneno por donde pasa y te persigue con estallidos."},
	{"titulo": "el Enterrador", "color": Color(0.80, 0.93, 1.00), "tamano": 1.4, "velocidad": 1.08,
		"ataques": ["mazazos", "vortice"], "arma": "hacha", "vida": 2.62, "dano": 1.36, "paso": 0.8, "calma": 0.75,
		"firma": "tumbas", "manas": ["brasero", "escolta", "vampiro"], "mapa": ["cataclismo", "ceniza", "sellos"], "planta": true,
		"aviso": "Solo el fuego atraviesa su hielo: enciende tu arma en un brasero."},
	{"titulo": "el Rey de los Ladrones", "color": Color(1.00, 0.67, 0.20), "tamano": 1.05, "velocidad": 1.2,
		"ataques": ["salto", "cruz"], "arma": "dagas", "vida": 0.75, "dano": 1.2, "paso": 1.45, "calma": 1.0,
		"firma": "meteoro", "manas": ["parpadeo", "esquivo"], "mapa": ["sellos"], "planta": false,
		"aviso": "Veloz y resbaladizo: esquiva tus golpes y cambia de sitio."},
	{"titulo": "el Corazón de la Caldera", "color": Color(1.00, 0.13, 0.00), "tamano": 1.35, "velocidad": 1.08,
		"ataques": ["ola", "cruz"], "arma": "baculo", "vida": 1.2, "dano": 1.1, "paso": 0.85, "calma": 1.0,
		"firma": "bordes", "manas": ["estela", "furia"], "mapa": [], "planta": false,
		"aviso": "Arden las orillas: pelea en el centro. Cuanto menos vida, más rápido."},
	{"titulo": "el Bibliotecario Hundido", "color": Color(0.30, 0.94, 1.00), "tamano": 1.1, "velocidad": 1.08,
		"ataques": ["tormenta", "marca"], "arma": "baculo", "vida": 0.9, "dano": 1.0, "paso": 1.0, "calma": 1.0,
		"firma": "cuadrantes", "manas": ["brasero"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Solo el rayo atraviesa su sello: busca el brasero."},
	{"titulo": "la Reina de la Colmena", "color": Color(1.00, 0.76, 0.05), "tamano": 1.2, "velocidad": 1.2,
		"ataques": ["embestida", "vortice"], "arma": "estoque", "vida": 1.0, "dano": 1.0, "paso": 1.25, "calma": 1.0,
		"firma": "enjambre", "manas": ["escolta", "furia"], "mapa": ["cataclismo"], "planta": false,
		"aviso": "Nunca está sola y se enfurece al perder vida."},
	{"titulo": "el Arcángel Caído", "color": Color(1.00, 0.96, 0.80), "tamano": 1.4, "velocidad": 1.08,
		"ataques": ["cruz", "salto"], "arma": "mandoble", "vida": 2.54, "dano": 1.36, "paso": 1.0, "calma": 0.75,
		"firma": "refugio", "manas": ["escudo", "coraza", "columnas"], "mapa": ["sellos", "cataclismo", "ceniza", "cadena"], "planta": true,
		"aviso": "Todo estalla menos un círculo: entra en él. Solo cede junto a las columnas."},
	{"titulo": "el Titán del Glaciar", "color": Color(0.30, 0.88, 1.00), "tamano": 1.5, "velocidad": 1.08,
		"ataques": ["mazazos", "salto"], "arma": "martillo", "vida": 1.6, "dano": 1.2, "paso": 0.7, "calma": 1.0,
		"firma": "temblor", "manas": ["escarcha", "coraza"], "mapa": ["cadena"], "planta": false,
		"aviso": "Hace temblar la tierra en anillos: esquiva hacia él."},
	{"titulo": "el Topo de Hierro", "color": Color(1.00, 0.70, 0.40), "tamano": 1.3, "velocidad": 1.08,
		"ataques": ["embestida", "mazazos"], "arma": "guanteletes", "vida": 1.25, "dano": 1.1, "paso": 0.9, "calma": 1.0,
		"firma": "derrumbe", "manas": ["trampa", "coraza"], "mapa": [], "planta": false,
		"aviso": "Sus derrumbes también lo aplastan: mételo debajo."},
	{"titulo": "el Campeón del Coliseo", "color": Color(1.00, 0.67, 0.20), "tamano": 1.15, "velocidad": 1.2,
		"ataques": ["barrido", "cruz"], "arma": "espada", "vida": 1.1, "dano": 1.2, "paso": 1.2, "calma": 1.0,
		"firma": "duelo", "manas": ["furia", "esquivo"], "mapa": ["cataclismo"], "planta": false,
		"aviso": "Un duelista: cuanto más herido, más rápido."},
	{"titulo": "el Árbol Viejo", "color": Color(0.30, 1.00, 0.42), "tamano": 1.45, "velocidad": 1.08,
		"ataques": ["ola", "salto"], "arma": "mayal", "vida": 1.55, "dano": 1.0, "paso": 0.7, "calma": 1.0,
		"firma": "raices", "manas": ["regen", "columnas"], "mapa": [], "planta": false,
		"aviso": "Se cura y su corteza solo cede junto a las columnas."},
	{"titulo": "el Señor del Rayo", "color": Color(0.20, 0.20, 1.00), "tamano": 1.25, "velocidad": 1.2,
		"ataques": ["tormenta", "cruz"], "arma": "alabarda", "vida": 2.15, "dano": 1.49, "paso": 1.15, "calma": 0.75,
		"firma": "reloj", "manas": ["escudo", "peligro", "trampa"], "mapa": ["sellos", "cataclismo", "ceniza", "cadena"], "planta": true,
		"aviso": "Un haz de rayos gira por la sala y también lo hiere a él."},
	{"titulo": "el Segador de Sal", "color": Color(0.90, 1.00, 1.00), "tamano": 1.15, "velocidad": 1.08,
		"ataques": ["barrido", "vortice"], "arma": "guadana", "vida": 1.0, "dano": 1.2, "paso": 1.05, "calma": 1.0,
		"firma": "equis", "manas": ["vampiro", "brasero"], "mapa": [], "planta": false,
		"aviso": "Solo el fuego rompe su costra de sal."},
	{"titulo": "el Carnicero", "color": Color(1.00, 0.05, 0.05), "tamano": 1.4, "velocidad": 1.08,
		"ataques": ["mazazos", "barrido"], "arma": "hacha", "vida": 1.5, "dano": 1.25, "paso": 0.85, "calma": 1.0,
		"firma": "cadenas", "manas": ["vampiro", "furia"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Cada golpe lo alimenta: esquiva y castiga."},
	{"titulo": "la Sombra", "color": Color(0.60, 0.20, 1.00), "tamano": 1.05, "velocidad": 1.2,
		"ataques": ["embestida", "marca"], "arma": "sable", "vida": 0.72, "dano": 1.25, "paso": 1.45, "calma": 1.0,
		"firma": "sombra", "manas": ["parpadeo", "esquivo"], "mapa": [], "planta": false,
		"aviso": "Desaparece y sale a tu espalda."},
	{"titulo": "el General en Llamas", "color": Color(1.00, 0.37, 0.05), "tamano": 1.3, "velocidad": 1.08,
		"ataques": ["cruz", "lluvia"], "arma": "mandoble", "vida": 1.3, "dano": 1.2, "paso": 1.0, "calma": 1.0,
		"firma": "carga", "manas": ["estela", "escolta"], "mapa": ["cadena"], "planta": false,
		"aviso": "Carga dejando fuego y manda a sus guardias."},
	{"titulo": "el Soberano de Ceniza", "color": Color(0.62, 0.40, 1.00), "tamano": 1.5, "velocidad": 1.08,
		"ataques": ["tormenta", "vortice"], "arma": "mandoble", "vida": 2.81, "dano": 1.49, "paso": 1.05, "calma": 0.75,
		"firma": "sentencia", "manas": ["escudo", "furia", "trampa"], "mapa": ["sellos", "cataclismo", "ceniza", "cadena"], "planta": true,
		"aviso": "El último: sus sentencias caen en cadena y también lo hieren."},
	{"titulo": "el Avaro Dorado", "color": Color(1.00, 0.84, 0.20), "tamano": 1.2, "velocidad": 1.08,
		"ataques": ["lluvia", "barrido"], "arma": "mayal", "vida": 1.25, "dano": 1.1, "paso": 0.9, "calma": 1.0,
		"firma": "espiral", "manas": ["coraza", "trampa"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Lanza oro en espiral. Su propia lluvia también lo golpea."},
	{"titulo": "el Relojero", "color": Color(0.90, 0.62, 0.30), "tamano": 1.15, "velocidad": 1.08,
		"ataques": ["cruz", "mazazos"], "arma": "martillo", "vida": 1.2, "dano": 1.15, "paso": 0.9, "calma": 1.0,
		"firma": "engranajes", "manas": ["escudo"], "mapa": ["sellos"], "planta": false,
		"aviso": "Dos ruedas giran en contra: busca el hueco."},
	{"titulo": "la Marea Viva", "color": Color(0.20, 0.95, 0.85), "tamano": 1.3, "velocidad": 1.08,
		"ataques": ["ola", "vortice"], "arma": "alabarda", "vida": 1.3, "dano": 1.05, "paso": 0.95, "calma": 1.0,
		"firma": "ondas", "manas": ["regen", "brasero"], "mapa": [], "planta": false,
		"aviso": "Olas que se abren desde ella. Solo el rayo atraviesa su concha."},
	{"titulo": "el Alcaide", "color": Color(0.65, 0.60, 0.80), "tamano": 1.35, "velocidad": 1.08,
		"ataques": ["embestida", "mazazos"], "arma": "hacha", "vida": 1.35, "dano": 1.2, "paso": 0.85, "calma": 1.0,
		"firma": "jaula", "manas": ["escolta"], "mapa": ["cadena"], "planta": false,
		"aviso": "Te encierra en una jaula: sal antes de que se cierre."},
	{"titulo": "la Suma Sacerdotisa", "color": Color(1.00, 0.42, 0.25), "tamano": 1.25, "velocidad": 1.2,
		"ataques": ["marca", "cruz"], "arma": "baculo", "vida": 2.2, "dano": 1.4, "paso": 1.0, "calma": 0.75,
		"firma": "candelabro", "manas": ["vampiro", "escolta", "furia"], "mapa": ["sellos", "cataclismo", "ceniza"], "planta": true,
		"aviso": "Enciende ocho brazos de fuego: párate entre dos."},
	{"titulo": "la Matriarca", "color": Color(0.60, 1.00, 0.15), "tamano": 1.45, "velocidad": 1.08,
		"ataques": ["salto", "lluvia"], "arma": "guanteletes", "vida": 1.4, "dano": 1.1, "paso": 0.9, "calma": 1.0,
		"firma": "huevos", "manas": ["escolta", "peligro"], "mapa": ["cataclismo"], "planta": false,
		"aviso": "Siembra huevos donde pisas: no dejes de moverte."},
	{"titulo": "el Maestro de Armas", "color": Color(1.00, 0.55, 0.40), "tamano": 1.15, "velocidad": 1.2,
		"ataques": ["barrido", "embestida"], "arma": "mandoble", "vida": 1.15, "dano": 1.25, "paso": 1.2, "calma": 1.0,
		"firma": "espadas", "manas": ["esquivo", "coraza"], "mapa": [], "planta": false,
		"aviso": "Hileras de espadas caen del cielo: pasa entre ellas."},
	{"titulo": "el Reflejo", "color": Color(0.75, 0.90, 1.00), "tamano": 1.1, "velocidad": 1.2,
		"ataques": ["cruz", "embestida"], "arma": "estoque", "vida": 1.0, "dano": 1.15, "paso": 1.3, "calma": 1.0,
		"firma": "reflejo", "manas": ["parpadeo", "vampiro"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Golpea donde estás y donde estaría tu reflejo."},
	{"titulo": "el Gigante de Obsidiana", "color": Color(0.70, 0.25, 0.90), "tamano": 1.55, "velocidad": 1.08,
		"ataques": ["mazazos", "ola"], "arma": "martillo", "vida": 1.65, "dano": 1.25, "paso": 0.7, "calma": 1.0,
		"firma": "grietas", "manas": ["coraza", "estela"], "mapa": ["cadena"], "planta": false,
		"aviso": "La tierra se raja en líneas torcidas desde sus pies."},
	{"titulo": "la Reina de las Mareas", "color": Color(0.25, 0.45, 1.00), "tamano": 1.45, "velocidad": 1.08,
		"ataques": ["vortice", "tormenta"], "arma": "lanza", "vida": 2.5, "dano": 1.4, "paso": 1.0, "calma": 0.75,
		"firma": "tridente", "manas": ["escudo", "brasero", "regen"], "mapa": ["sellos", "cataclismo", "ceniza", "cadena"], "planta": true,
		"aviso": "Tres lanzas de agua a la vez para cada uno. Rompe su escudo y usa el rayo."},
	{"titulo": "el Soplador de Vidrio", "color": Color(0.60, 1.00, 0.85), "tamano": 1.15, "velocidad": 1.08,
		"ataques": ["tormenta", "embestida"], "arma": "baculo", "vida": 1.1, "dano": 1.15, "paso": 1.1, "calma": 1.0,
		"firma": "prisma", "manas": ["escudo", "peligro"], "mapa": ["sellos"], "planta": false,
		"aviso": "Dibuja triángulos a tu alrededor: el centro es seguro, al principio."},
	{"titulo": "el Hortelano de Huesos", "color": Color(0.85, 0.90, 0.55), "tamano": 1.3, "velocidad": 1.08,
		"ataques": ["barrido", "lluvia"], "arma": "guadana", "vida": 1.35, "dano": 1.2, "paso": 0.95, "calma": 1.0,
		"firma": "cosecha", "manas": ["regen", "trampa"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Siega por delante y luego por detrás. Sus cortes también lo hieren."},
	{"titulo": "el Capataz Congelado", "color": Color(0.55, 0.80, 1.00), "tamano": 1.4, "velocidad": 1.08,
		"ataques": ["mazazos", "embestida"], "arma": "mayal", "vida": 1.45, "dano": 1.2, "paso": 0.8, "calma": 1.0,
		"firma": "pistones", "manas": ["escarcha", "coraza"], "mapa": ["cataclismo"], "planta": false,
		"aviso": "Franjas alternas que golpean como pistones."},
	{"titulo": "el Rey de las Ratas", "color": Color(0.45, 0.75, 0.20), "tamano": 1.05, "velocidad": 1.2,
		"ataques": ["salto", "vortice"], "arma": "dagas", "vida": 1.0, "dano": 1.15, "paso": 1.4, "calma": 1.0,
		"firma": "remolino", "manas": ["escolta", "parpadeo"], "mapa": ["ceniza"], "planta": false,
		"aviso": "Un remolino que se cierra: sal antes de quedar en el centro."},
	{"titulo": "el Astrónomo Ciego", "color": Color(0.60, 0.50, 1.00), "tamano": 1.3, "velocidad": 1.08,
		"ataques": ["tormenta", "marca"], "arma": "baculo", "vida": 2.3, "dano": 1.45, "paso": 1.05, "calma": 0.75,
		"firma": "constelacion", "manas": ["escudo", "peligro", "parpadeo"], "mapa": ["sellos", "ceniza", "cadena"], "planta": true,
		"aviso": "Une estrellas con líneas de luz: mira dónde caen antes de moverte."},
	{"titulo": "el Espantapájaros Ardiente", "color": Color(1.00, 0.55, 0.05), "tamano": 1.25, "velocidad": 1.08,
		"ataques": ["lluvia", "cruz"], "arma": "guadana", "vida": 1.2, "dano": 1.25, "paso": 1.0, "calma": 1.0,
		"firma": "incendio", "manas": ["furia", "estela"], "mapa": ["cadena"], "planta": false,
		"aviso": "El fuego se propaga desde una esquina: huye hacia la otra."},
	{"titulo": "la Dama de la Escarcha", "color": Color(0.80, 0.97, 1.00), "tamano": 1.2, "velocidad": 1.2,
		"ataques": ["ola", "embestida"], "arma": "sable", "vida": 1.15, "dano": 1.2, "paso": 1.15, "calma": 1.0,
		"firma": "ventisca", "manas": ["escarcha", "parpadeo"], "mapa": ["cataclismo"], "planta": false,
		"aviso": "La ventisca frena: apártate de los parches antes de que estallen."},
	{"titulo": "el Emperador Hueco", "color": Color(1.00, 0.35, 0.70), "tamano": 1.45, "velocidad": 1.08,
		"ataques": ["cruz", "tormenta"], "arma": "alabarda", "vida": 1.6, "dano": 1.3, "paso": 0.95, "calma": 1.0,
		"firma": "corona", "manas": ["escudo", "furia"], "mapa": ["ceniza", "sellos"], "planta": false,
		"aviso": "Anillos con una sola puerta: encuéntrala."},
	{"titulo": "el Latido", "color": Color(1.00, 0.10, 0.20), "tamano": 1.5, "velocidad": 1.08,
		"ataques": ["salto", "vortice"], "arma": "guanteletes", "vida": 1.6, "dano": 1.3, "paso": 0.95, "calma": 1.0,
		"firma": "latido", "manas": ["vampiro", "regen"], "mapa": ["cadena"], "planta": false,
		"aviso": "Late: primero cerca, después lejos."},
	{"titulo": "la Primera Ceniza", "color": Color(1.00, 0.25, 0.05), "tamano": 1.6, "velocidad": 1.2,
		"ataques": ["tormenta", "marca"], "arma": "mandoble", "vida": 3.1, "dano": 1.55, "paso": 1.1, "calma": 0.75,
		"firma": "apocalipsis", "manas": ["escudo", "coraza", "furia", "escolta"], "mapa": ["sellos", "cataclismo", "ceniza", "cadena"], "planta": true,
		"aviso": "Quien fundó la fortaleza. Lo usa todo contra ti."},
]


static func of(level: int) -> Dictionary:
	return FORMS[index(level)]


static func index(level: int) -> int:
	return posmod(level - 1, FORMS.size())


## El ataque propio del comandante `form`. `turn` cuenta las veces que ya lo ha usado.
static func signature(boss, form: int, turn: int) -> void:
	var world = boss.world
	var alive: Array = world.players.filter(func(p): return p.is_alive())
	if alive.is_empty():
		return
	var info: Dictionary = FORMS[form]
	var warn: float = Levels.warning(boss.stage)
	var here: Vector3 = boss.global_position
	var mid := Fortress.center(world.map["boss"])
	var color: Color = info["color"]
	var trap: bool = "trampa" in info["manas"]
	world.sound("aviso")
	world.sparks(here + Vector3(0, 1.6, 0), color, 34, 6.0)
	# Un aviso en rojo que estalla. Las trampas dañan también al propio comandante.
	var hit := func(at: Vector3, radius: float, delay: float, damage: float, effect := "") -> void:
		world.zone(at, radius, delay, boss._amount(damage), trap, "" if trap else boss.net_id, effect)
	var turned := turn * 0.4
	var aim := func(p) -> Vector3:
		var dir: Vector3 = p.global_position - here
		dir.y = 0
		return dir.normalized() if dir.length() > 0.5 else boss.forward()
	var around := func(from: Vector3, reach: float, count: int, i: int, spin := 0.0) -> Vector3:
		return from + Vector3(reach, 0, 0).rotated(Vector3.UP, TAU * i / count + spin)
	match info["firma"]:
		"anillo":
			for i in 8:
				hit.call(around.call(here, 5.0, 8, i, turned), 1.7, warn + 0.35, 18.0, "fuego")
			for p in alive:
				hit.call(p.global_position, 2.2, warn + 0.1, 20.0, "fuego")
		"arenas":  # pozos que frenan y luego revientan
			for p in alive:
				world.patch(p.global_position, 2.6, 5.0, boss._amount(3.0), "lento", 1)
				hit.call(p.global_position, 2.0, warn + 0.7, 26.0)
		"tablero":  # casillas alternas, luego las otras
			for x in range(-3, 4):
				for z in range(-3, 4):
					hit.call(mid + Vector3(x * 2.6, 0, z * 2.6), 1.15, warn + (0.2 if posmod(x + z + turn, 2) == 0 else 1.3), 20.0)
		"hileras":
			for p in alive:
				for i in 5:
					hit.call(here + aim.call(p) * (2.4 + i * 2.3), 1.6, warn * 0.6 + i * 0.2, 20.0, "lento")
		"charcos":
			for i in 5:
				world.patch(around.call(here, 4.0, 5, i, boss.rng.randf()), 2.0, 8.0, boss._amount(6.0), "veneno", 1)
			for p in alive:
				hit.call(p.global_position, 2.2, warn + 0.2, 16.0, "veneno")
		"paredes":  # dos líneas que avanzan desde lados opuestos
			for step in 6:
				for z in range(-3, 4):
					if z == posmod(turn, 5) - 2:
						continue  # el hueco por donde pasar
					hit.call(mid + Vector3(-8.0 + step * 2.4, 0, z * 2.4), 1.3, warn + step * 0.4, 20.0)
		"mareas":  # media sala se inunda y revienta, y después la otra media
			var side := 1.0 if turn % 2 == 0 else -1.0
			for half in [[side, 0.3], [-side, 1.7]]:
				for x in 2:
					for z in range(-2, 3):
						hit.call(mid + Vector3(half[0] * (2.5 + x * 3.8), 0, z * 3.6), 2.1, warn + half[1], 22.0, "lento")
		"fraguas":  # las cuatro fraguas de las esquinas y quien esté junto a él
			for corner in [Vector3(-5, 0, -5), Vector3(5, 0, -5), Vector3(-5, 0, 5), Vector3(5, 0, 5)]:
				hit.call(mid + corner, 4.0, warn + 0.8, 26.0, "fuego")
			hit.call(here, 3.2, warn + 0.4, 30.0)
		"petalos":  # una flor que se abre
			for ring in 3:
				for i in 6:
					hit.call(around.call(here, 2.4 + ring * 2.2, 6, i, turned + ring * 0.5), 1.3, warn + ring * 0.4, 18.0)
		"cercos":  # un cerco alrededor de cada uno, con una sola salida
			for p in alive:
				var gap: int = boss.rng.randi_range(0, 9)
				for i in 10:
					if i != gap and i != (gap + 1) % 10:
						hit.call(around.call(p.global_position, 3.2, 10, i), 1.1, warn + 0.5, 20.0)
				hit.call(p.global_position, 1.8, warn + 1.3, 24.0)
		"estrella":
			for arm in 5:
				for i in 4:
					hit.call(around.call(here, 2.2 + i * 2.2, 5, arm, turned), 1.3, warn * 0.8 + i * 0.16, 20.0)
		"rayos":
			for i in 7:
				var p = alive[i % alive.size()]
				var at: Vector3 = p.global_position
				if i >= alive.size():
					at += Vector3(boss.rng.randf_range(1.5, 4.0), 0, 0).rotated(Vector3.UP, boss.rng.randf() * TAU)
				hit.call(at, 1.6, warn * 0.8 + i * 0.2, 16.0, "rayo")
		"esporas":  # muchas esporas pequeñas por toda la sala
			for i in 22:
				var at := mid + Vector3(boss.rng.randf_range(-8, 8), 0, boss.rng.randf_range(-8, 8))
				hit.call(at, 1.3, warn + boss.rng.randf() * 1.4, 14.0, "veneno")
		"serpiente":  # estallidos que serpentean hacia cada uno
			for p in alive:
				var dir: Vector3 = aim.call(p)
				for i in 7:
					hit.call(here + dir * (1.5 + i * 1.7) + dir.cross(Vector3.UP) * sin(i * 1.4) * 2.0, 1.2, warn * 0.6 + i * 0.16, 18.0, "veneno")
		"tumbas":  # manos que salen bajo tus pies una y otra vez
			for p in alive:
				var back: Vector3 = p.global_position
				for i in 4:
					hit.call(back - p.forward() * 1.6 * i, 1.5, warn * 0.7 + i * 0.35, 19.0, "lento")
		"meteoro":  # una sola bomba enorme
			var prey = alive[boss.rng.randi_range(0, alive.size() - 1)]
			hit.call(prey.global_position, 5.5, warn + 1.1, 36.0, "fuego")
		"bordes":  # arden las orillas: hay que ir al centro
			for i in range(-3, 4):
				for edge in [Vector3(i * 2.6, 0, -7.4), Vector3(i * 2.6, 0, 7.4), Vector3(-7.4, 0, i * 2.6), Vector3(7.4, 0, i * 2.6)]:
					hit.call(mid + edge, 2.1, warn + 0.8, 24.0, "fuego")
		"cuadrantes":  # los cuatro cuartos de la sala, uno detrás de otro
			var order := [Vector3(-4, 0, -4), Vector3(4, 0, -4), Vector3(4, 0, 4), Vector3(-4, 0, 4)]
			for i in 4:
				hit.call(mid + order[(i + turn) % 4], 4.6, warn + i * 0.75, 24.0, "rayo")
		"enjambre":  # picotazos seguidos y guardias
			for i in 10:
				var p = alive[i % alive.size()]
				hit.call(p.global_position + Vector3(boss.rng.randf_range(-2, 2), 0, boss.rng.randf_range(-2, 2)), 1.0, warn * 0.5 + i * 0.12, 11.0)
			if turn % 3 == 2:
				world.summon_help(boss)
		"refugio":  # todo estalla menos un círculo
			var safe: Vector3 = around.call(mid, 5.0, 4, turn)
			world.patch(safe, 2.4, warn + 1.9, 0.0, "lento", 0)
			for x in range(-3, 4):
				for z in range(-3, 4):
					var at := mid + Vector3(x * 2.6, 0, z * 2.6)
					if at.distance_to(safe) > 3.6:
						hit.call(at, 1.75, warn + 1.6, 30.0)
		"temblor":
			for ring in [[4.0, 7, 0.0], [7.6, 12, 0.55]]:
				for i in ring[1]:
					hit.call(around.call(here, ring[0], ring[1], i), 1.5, warn + ring[2], 20.0)
		"derrumbe":  # piedras sobre cada uno y sobre él mismo
			for p in alive:
				hit.call(p.global_position, 2.4, warn + 0.5, 24.0)
			for i in 3:
				hit.call(around.call(here, 2.0, 3, i, turned), 2.6, warn + 1.0, 24.0)
		"duelo":  # tres estocadas rectas, una tras otra
			var p = alive[boss.rng.randi_range(0, alive.size() - 1)]
			for lunge in 3:
				var dir: Vector3 = aim.call(p).rotated(Vector3.UP, (lunge - 1) * 0.35)
				for i in 4:
					hit.call(here + dir * (2.0 + i * 1.9), 1.1, warn * 0.6 + lunge * 0.4 + i * 0.05, 22.0)
		"raices":  # raíces desde cada columna
			for pillar in world.arena.pillar_positions:
				var dir: Vector3 = (mid - pillar).normalized()
				for i in 3:
					hit.call(pillar + dir * (1.8 + i * 1.8), 1.5, warn + i * 0.3, 20.0, "lento")
		"reloj":  # un haz que gira como una aguja
			for tick in 12:
				var dir := Vector3.RIGHT.rotated(Vector3.UP, tick * TAU / 12.0 + turned)
				for i in 4:
					hit.call(mid + dir * (1.6 + i * 2.2), 1.2, warn * 0.6 + tick * 0.22, 18.0, "rayo")
		"equis":
			for p in alive:
				for i in range(-3, 4):
					hit.call(p.global_position + Vector3(i * 1.6, 0, i * 1.6), 1.1, warn + 0.4, 22.0)
					if i != 0:
						hit.call(p.global_position + Vector3(i * 1.6, 0, -i * 1.6), 1.1, warn + 0.4, 22.0)
		"cadenas":  # tira de todos hacia él y golpea a su alrededor
			for p in alive:
				var pull: Vector3 = here - p.global_position
				pull.y = 0
				world.beam(here + Vector3(0, 1.2, 0), p.global_position + Vector3(0, 1.0, 0), color)
				p.knock = pull.limit_length(1.0) * 11.0
			hit.call(here, 4.2, warn + 0.6, 30.0)
		"sombra":  # salta a la espalda de alguien
			var prey = alive[boss.rng.randi_range(0, alive.size() - 1)]
			var behind: Vector3 = world.safe_point(prey.global_position, prey.global_position - prey.forward() * 2.8)
			world.sparks(here + Vector3(0, 0.6, 0), color, 40, 5.0)
			boss.global_position = behind
			boss.reset_physics_interpolation()
			boss.face(prey.global_position - behind)
			world.sparks(behind + Vector3(0, 0.6, 0), color, 40, 5.0)
			hit.call(behind, 2.8, warn * 0.75, 28.0)
		"carga":  # una franja de fuego hasta cada jugador, que se queda ardiendo
			for p in alive:
				var dir: Vector3 = aim.call(p)
				for i in 5:
					var at := here + dir * (2.0 + i * 2.2)
					hit.call(at, 1.4, warn * 0.8, 22.0, "fuego")
					world.patch(at, 1.2, 4.5, boss._amount(5.0), "fuego", 1)
		"sentencia":  # círculos en cadena sobre cada uno y un anillo final
			for p in alive:
				for i in 3:
					hit.call(p.global_position, 1.8 + i * 0.7, warn + i * 0.65, 20.0, "rayo")
			for i in 14:
				hit.call(around.call(mid, 7.2, 14, i, turned), 1.7, warn + 2.2, 22.0, "fuego")
		"espiral":  # monedas que salen girando
			for i in 18:
				hit.call(around.call(here, 1.8 + i * 0.42, 9, i, turned), 1.35, warn * 0.7 + i * 0.11, 18.0, "fuego")
		"engranajes":  # dos ruedas, una tras otra y en sentido contrario
			for i in 8:
				hit.call(around.call(mid, 3.4, 8, i, turned), 1.2, warn + 0.3, 20.0)
			for i in 14:
				hit.call(around.call(mid, 6.8, 14, i, -turned), 1.35, warn + 1.2, 22.0)
		"ondas":
			for ring in 3:
				var count := 6 + ring * 5
				for i in count:
					hit.call(around.call(here, 2.6 + ring * 2.6, count, i, ring * 0.3), 1.15, warn + ring * 0.6, 20.0, "lento")
		"jaula":  # un cuadrado alrededor y después el centro
			for p in alive:
				var at: Vector3 = p.global_position
				for i in range(-2, 3):
					for side in [Vector3(i * 1.5, 0, -3.2), Vector3(i * 1.5, 0, 3.2), Vector3(-3.2, 0, i * 1.5), Vector3(3.2, 0, i * 1.5)]:
						hit.call(at + side, 0.9, warn + 0.5, 18.0)
				hit.call(at, 2.0, warn + 1.5, 26.0)
		"candelabro":  # ocho brazos: primero las cruces y luego las diagonales
			for arm in 8:
				for i in 4:
					hit.call(around.call(here, 2.4 + i * 2.2, 8, arm), 1.15, warn + (0.2 if posmod(arm + turn, 2) == 0 else 1.3), 22.0, "fuego")
		"huevos":  # caen donde estás y tardan en reventar
			for p in alive:
				for i in 4:
					var at: Vector3 = p.global_position + Vector3(boss.rng.randf_range(-3, 3), 0, boss.rng.randf_range(-3, 3))
					hit.call(at, 1.5, warn + 1.2 + i * 0.25, 20.0, "veneno")
			if turn % 3 == 1:
				world.summon_help(boss)
		"espadas":  # hileras que caen, dejando pasillos
			var flip := turn % 2 == 0
			for lane in range(-2, 3):
				for i in range(-3, 4):
					var off := Vector3(lane * 3.4, 0, i * 2.3)
					if not flip:
						off = Vector3(off.z, 0, off.x)
					hit.call(mid + off, 1.05, warn + 0.4 + absi(lane) * 0.25, 22.0)
		"reflejo":
			for p in alive:
				var mirrored: Vector3 = mid * 2.0 - p.global_position
				mirrored.y = p.global_position.y
				for i in 3:
					hit.call(p.global_position, 1.7, warn + i * 0.7, 18.0)
					hit.call(mirrored, 2.4, warn + 0.35 + i * 0.7, 18.0)
		"grietas":  # líneas quebradas desde sus pies
			for crack in 5:
				var at := here
				var dir := Vector3.RIGHT.rotated(Vector3.UP, crack * TAU / 5.0 + turned)
				for i in 5:
					dir = dir.rotated(Vector3.UP, boss.rng.randf_range(-0.5, 0.5))
					at += dir * 1.8
					hit.call(at, 1.05, warn * 0.8 + i * 0.18, 22.0, "fuego")
		"tridente":  # tres líneas a la vez hacia cada uno
			for p in alive:
				for prong in [-0.42, 0.0, 0.42]:
					var dir: Vector3 = aim.call(p).rotated(Vector3.UP, prong)
					for i in 5:
						hit.call(here + dir * (2.4 + i * 2.1), 0.95, warn + i * 0.08, 21.0, "lento")
		"prisma":  # un triángulo alrededor de cada uno y luego su centro
			for p in alive:
				var at: Vector3 = p.global_position
				for corner in 3:
					var a: Vector3 = around.call(at, 4.2, 3, corner, turned)
					var b: Vector3 = around.call(at, 4.2, 3, corner + 1, turned)
					for i in 5:
						hit.call(a.lerp(b, i / 5.0), 0.85, warn + 0.4, 18.0, "rayo")
				hit.call(at, 1.6, warn + 1.5, 24.0, "rayo")
		"cosecha":  # medio círculo delante y después detrás
			var facing: Vector3 = aim.call(alive[0])
			for half in [[1.0, 0.2], [-1.0, 1.3]]:
				for i in 5:
					var dir: Vector3 = (facing * half[0]).rotated(Vector3.UP, (i - 2) * 0.62)
					for reach in [2.4, 4.6, 6.8]:
						hit.call(here + dir * reach, 1.25, warn + half[1], 22.0)
		"pistones":  # franjas alternas de lado a lado
			for x in range(-3, 4):
				var delay := warn + (0.3 if posmod(x + turn, 2) == 0 else 1.4)
				for z in range(-3, 4):
					hit.call(mid + Vector3(x * 2.4, 0, z * 2.4), 1.15, delay, 21.0, "lento")
		"remolino":  # se cierra desde las orillas
			for i in 22:
				hit.call(around.call(mid, 8.0 - i * 0.33, 10, i, turned), 1.3, warn * 0.7 + i * 0.13, 18.0, "veneno")
		"constelacion":  # estrellas al azar unidas por líneas
			var last := mid + Vector3(boss.rng.randf_range(-7, 7), 0, boss.rng.randf_range(-7, 7))
			for star in 5:
				var next := mid + Vector3(boss.rng.randf_range(-7, 7), 0, boss.rng.randf_range(-7, 7))
				if star == 2:
					next = alive[0].global_position
				for i in 6:
					hit.call(last.lerp(next, i / 5.0), 0.9, warn + star * 0.35, 20.0, "rayo")
				last = next
		"incendio":  # el fuego avanza desde una esquina
			var from: Vector3 = [Vector3(-7, 0, -7), Vector3(7, 0, -7), Vector3(7, 0, 7), Vector3(-7, 0, 7)][turn % 4]
			for x in range(-3, 4):
				for z in range(-3, 4):
					var at := mid + Vector3(x * 2.4, 0, z * 2.4)
					var far: float = at.distance_to(mid + from)
					if far < 13.0:
						hit.call(at, 1.35, warn + far * 0.17, 20.0, "fuego")
		"ventisca":  # parches que frenan y luego estallan
			for i in 7:
				var at := mid + Vector3(boss.rng.randf_range(-7, 7), 0, boss.rng.randf_range(-7, 7))
				if i < alive.size():
					at = alive[i].global_position
				world.patch(at, 2.2, warn + 1.0, boss._amount(2.0), "lento", 1)
				hit.call(at, 2.2, warn + 1.0, 22.0, "lento")
		"corona":  # dos anillos, cada uno con una sola puerta
			for ring in [[4.2, 12, 0.3], [7.4, 20, 1.2]]:
				var gate: int = boss.rng.randi_range(0, ring[1] - 1)
				for i in ring[1]:
					if posmod(i - gate, ring[1]) > 1:
						hit.call(around.call(mid, ring[0], ring[1], i), 1.15, warn + ring[2], 22.0)
		"latido":  # cerca, lejos, cerca
			for beat in 3:
				if beat % 2 == 0:
					hit.call(here, 3.8, warn + beat * 0.9, 24.0)
				else:
					for i in 14:
						hit.call(around.call(here, 6.2, 14, i), 1.7, warn + beat * 0.9, 24.0)
		"apocalipsis":  # cielo, suelo y sala, en tres tiempos
			for p in alive:
				for i in 3:
					hit.call(p.global_position, 2.0, warn + i * 0.6, 22.0, "fuego")
			for arm in 4:
				for i in 4:
					hit.call(around.call(here, 2.4 + i * 2.2, 4, arm, turned), 1.25, warn + 1.0 + i * 0.12, 22.0, "rayo")
			for i in 16:
				hit.call(around.call(mid, 7.4, 16, i, turned), 1.6, warn + 2.3, 24.0, "fuego")
