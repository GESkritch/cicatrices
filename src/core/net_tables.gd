## Palabras que viajan por la red: el juego y la red comparten estas listas.
extends RefCounted

const STATES := ["libre", "ataque", "esquiva", "aturdido", "especial", "muerto", "carga"]
## Movimientos especiales de los enemigos y del comandante.
const SPECIALS := ["", "barrido", "salto", "embestida", "lluvia", "ola", "mazazos",
	"disparo", "escudazo", "acecho", "explosion", "carga", "golpazo", "hechizo", "parpadeo", "curar", "invocar",
	"cruz", "tormenta", "vortice", "marca", "aullido", "brinco", "rugido", "zarpazo", "embiste", "telarana", "picado",
	"latigazo", "estocada", "bomba", "cadena", "apunte", "escudar", "giro", "escarcha", "drenar", "pisoton", "roca",
	"desvanecer", "robar", "estandarte",
	"caida", "cerco", "triple"]
## Estados que solo se ven: viajan como un número de banderas en la foto de cada combatiente.
const FLAG_SHIELD := 1
const FLAG_BUFF := 2
const FLAG_WOUND := 4  # herida abierta: un golpe fuerte la castiga
const FLAG_FRENZY := 8
const FLAG_GHOST := 16
const FLAG_BURN := 32
const FLAG_POISON := 64
const FLAG_SLOW := 128
const FLAG_CROWS := 256
const FLAG_DRAIN := 512
const FLAG_READY := 1024  # golpe cargado a punto
## Elemento de las armas, guardado en las banderas (tres bits).
const ELEMENTS := ["", "fuego", "hielo", "rayo", "veneno"]
const ELEMENT_SHIFT := 11
