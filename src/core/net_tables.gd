## Palabras que viajan por la red: el juego y la red comparten estas listas.
extends RefCounted

const STATES := ["libre", "ataque", "esquiva", "aturdido", "especial", "muerto"]
## Movimientos especiales de los enemigos y del comandante.
const SPECIALS := ["", "barrido", "salto", "embestida", "lluvia", "ola", "mazazos",
	"disparo", "escudazo", "acecho", "explosion", "carga", "golpazo", "hechizo", "parpadeo", "curar", "invocar"]
