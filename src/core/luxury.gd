## En qué gastar la ceniza cuando ya lo tienes todo: lujos que solo se ven (para siempre)
## y bendiciones que sí ayudan, pero se gastan en un asalto.
extends RefCounted

const SLOTS := {"aura": "Auras", "estela": "Estelas de tus armas", "mascota": "Mascotas", "titulo": "Títulos",
	"cabeza_t": "Trofeos de cabeza", "espalda_t": "Trofeos de espalda",
	"adorno_t": "Adornos"}
## Rareza de lo que sueltan: [nombre, color]. Lo de la tienda no tiene.
const RARITY := {"normal": ["Normal", Color(0.85, 0.87, 0.9)], "epico": ["Épico", Color(0.78, 0.45, 1.0)],
	"legendario": ["Legendario", Color(1.0, 0.62, 0.15)]}
## Lo que suelta cada lugarteniente, por orden (nivel 3, 6, 9...).
const SUB_DROPS := ["aura_musgo", "mascota_luciernaga", "estela_plata", "titulo_cazador", "aura_sangre", "mascota_cuervo_blanco", "estela_glacial", "titulo_implacable", "aura_tormenta", "mascota_calavera_verde", "estela_rosa", "titulo_verdugo", "aura_abismo", "mascota_fuego_azul", "estela_negra", "titulo_invicto"]

## id: [tipo, nombre, precio, color, pieza]. Precio 0: no se compra, lo sueltan los jefes.
const ITEMS := {
	"aura_brasas": ["aura", "Aura de brasas", 600, Color(1.0, 0.45, 0.1)],
	"aura_escarcha": ["aura", "Aura de escarcha", 600, Color(0.5, 0.85, 1.0)],
	"aura_sombras": ["aura", "Aura de sombras", 900, Color(0.6, 0.25, 1.0)],
	"aura_oro": ["aura", "Aura dorada", 1500, Color(1.0, 0.82, 0.25)],
	"estela_carmesi": ["estela", "Estela carmesí", 500, Color(1.0, 0.15, 0.2)],
	"estela_esmeralda": ["estela", "Estela esmeralda", 500, Color(0.25, 1.0, 0.5)],
	"estela_violeta": ["estela", "Estela violeta", 700, Color(0.75, 0.35, 1.0)],
	"estela_oro": ["estela", "Estela dorada", 1200, Color(1.0, 0.8, 0.2)],
	"mascota_chispa": ["mascota", "Chispa errante", 1500, Color(1.0, 0.75, 0.3)],
	"mascota_cuervo": ["mascota", "Cuervo", 2000, Color(0.1, 0.08, 0.14)],
	"mascota_calavera": ["mascota", "Calavera flotante", 2500, Color(0.9, 0.86, 0.74)],
	"mascota_espiritu": ["mascota", "Espíritu", 2500, Color(0.55, 0.9, 1.0)],
	"titulo_tenaz": ["titulo", "el Tenaz", 300, Color(0.8, 0.8, 0.85)],
	"titulo_gigantes": ["titulo", "Matagigantes", 800, Color(0.5, 0.9, 0.55)],
	"titulo_leyenda": ["titulo", "Leyenda de Ceniza", 2500, Color(1.0, 0.6, 0.2)],
	"titulo_senor": ["titulo", "Señor de la Fortaleza", 5000, Color(1.0, 0.82, 0.3)],
	# Trofeos: uno por comandante (su pieza más llamativa) y uno por lugarteniente.
	"jefe_0": ["cabeza_t", "Yelmo almenado del Señor de las Murallas", 0, Color(1.0, 0.72, 0.35), "almenas"],
	"jefe_1": ["cabeza_t", "Turbante del Rey de las Dunas", 0, Color(1.0, 0.72, 0.35), "turbante"],
	"jefe_2": ["cabeza_t", "Astas de la Madre del Bosque", 0, Color(1.0, 0.72, 0.35), "astas"],
	"jefe_3": ["cabeza_t", "Carámbanos del Heraldo del Hielo", 0, Color(1.0, 0.72, 0.35), "carambanos"],
	"jefe_4": ["cabeza_t", "Máscara de pico del Portapeste", 0, Color(1.0, 0.72, 0.35), "mascara_pico"],
	"jefe_5": ["cabeza_t", "Penacho del Capitán Desertor", 0, Color(1.0, 0.72, 0.35), "penacho"],
	"jefe_6": ["cabeza_t", "Escafandra del Guardián Ahogado", 0, Color(1.0, 0.72, 0.35), "casco_buzo"],
	"jefe_7": ["espalda_t", "Yunque del Maestro Herrero", 0, Color(1.0, 0.72, 0.35), "yunque"],
	"jefe_8": ["cabeza_t", "Sombrero de la Rosa Sangrienta", 0, Color("5a0a18"), "sombrero"],
	"jefe_9": ["espalda_t", "Cráneos del Señor de los Huesos", 0, Color(1.0, 0.72, 0.35), "craneos"],
	"jefe_10": ["espalda_t", "Patas de araña de la Araña de Cristal", 0, Color(1.0, 0.72, 0.35), "patas"],
	"jefe_11": ["cabeza_t", "Halo de la Voz de la Tormenta", 0, Color("b9a6ff"), "halo"],
	"jefe_12": ["cabeza_t", "Gran seta del Gran Hongo", 0, Color(1.0, 0.72, 0.35), "hongo"],
	"jefe_13": ["cabeza_t", "Capucha de sierpe de la Sierpe del Oasis", 0, Color(1.0, 0.72, 0.35), "capucha_sierpe"],
	"jefe_14": ["espalda_t", "Ataúd del Enterrador", 0, Color(1.0, 0.72, 0.35), "ataud"],
	"jefe_15": ["cabeza_t", "Corona del Rey de los Ladrones", 0, Color("ffc830"), "corona"],
	"jefe_16": ["espalda_t", "Núcleo del Corazón de la Caldera", 0, Color(1.0, 0.72, 0.35), "nucleo"],
	"jefe_17": ["espalda_t", "Libros flotantes del Bibliotecario Hundido", 0, Color(1.0, 0.72, 0.35), "libros"],
	"jefe_18": ["cabeza_t", "Antenas de la Reina de la Colmena", 0, Color(1.0, 0.72, 0.35), "antenas"],
	"jefe_19": ["espalda_t", "Alas del Arcángel Caído", 0, Color("f4ecd0"), "alas"],
	"jefe_20": ["espalda_t", "Cristales del Titán del Glaciar", 0, Color(1.0, 0.72, 0.35), "cristales"],
	"jefe_21": ["espalda_t", "Taladro del Topo de Hierro", 0, Color(1.0, 0.72, 0.35), "taladro"],
	"jefe_22": ["cabeza_t", "Laurel del Campeón del Coliseo", 0, Color(1.0, 0.72, 0.35), "laurel"],
	"jefe_23": ["espalda_t", "Ramas del Árbol Viejo", 0, Color(1.0, 0.72, 0.35), "ramas"],
	"jefe_24": ["espalda_t", "Rayos del Señor del Rayo", 0, Color(1.0, 0.72, 0.35), "rayos"],
	"jefe_25": ["cabeza_t", "Capucha del Segador de Sal", 0, Color("e8e4da"), "capucha"],
	"jefe_26": ["cabeza_t", "Antifaz del Carnicero", 0, Color(1.0, 0.72, 0.35), "antifaz"],
	"jefe_27": ["cabeza_t", "Ojos ardientes de la Sombra", 0, Color("c060ff"), "ojos"],
	"jefe_28": ["espalda_t", "Estandartes del General en Llamas", 0, Color("c22a08"), "estandarte"],
	"jefe_29": ["espalda_t", "Llamas del Soberano de Ceniza", 0, Color(1.0, 0.72, 0.35), "llamas"],
	"jefe_30": ["espalda_t", "Botín del Avaro Dorado", 0, Color(1.0, 0.72, 0.35), "saco"],
	"jefe_31": ["espalda_t", "Engranajes del Relojero", 0, Color(1.0, 0.72, 0.35), "engranajes"],
	"jefe_32": ["espalda_t", "Coral de la Marea Viva", 0, Color(1.0, 0.72, 0.35), "coral"],
	"jefe_33": ["cabeza_t", "Jaula del Alcaide", 0, Color(1.0, 0.72, 0.35), "jaula"],
	"jefe_34": ["cabeza_t", "Halo de la Suma Sacerdotisa", 0, Color("ff9040"), "halo"],
	"jefe_35": ["espalda_t", "Patas de araña de la Matriarca", 0, Color(1.0, 0.72, 0.35), "patas"],
	"jefe_36": ["espalda_t", "Espadas a la espalda del Maestro de Armas", 0, Color(1.0, 0.72, 0.35), "espaldar_espadas"],
	"jefe_37": ["espalda_t", "Espejos del Reflejo", 0, Color(1.0, 0.72, 0.35), "espejo"],
	"jefe_38": ["espalda_t", "Hombreras del Gigante de Obsidiana", 0, Color(1.0, 0.72, 0.35), "hombreras"],
	"jefe_39": ["espalda_t", "Coral de la Reina de las Mareas", 0, Color(1.0, 0.72, 0.35), "coral"],
	"jefe_40": ["espalda_t", "Frascos del Soplador de Vidrio", 0, Color(1.0, 0.72, 0.35), "frascos"],
	"jefe_41": ["cabeza_t", "Sombrero del Hortelano de Huesos", 0, Color("6a5a24"), "sombrero"],
	"jefe_42": ["cabeza_t", "Lámpara del Capataz Congelado", 0, Color(1.0, 0.72, 0.35), "lampara"],
	"jefe_43": ["espalda_t", "Cola del Rey de las Ratas", 0, Color(1.0, 0.72, 0.35), "cola"],
	"jefe_44": ["espalda_t", "Órbitas del Astrónomo Ciego", 0, Color(1.0, 0.72, 0.35), "orbitas"],
	"jefe_45": ["espalda_t", "Llamas del Espantapájaros Ardiente", 0, Color(1.0, 0.72, 0.35), "llamas"],
	"jefe_46": ["cabeza_t", "Carámbanos de la Dama de la Escarcha", 0, Color(1.0, 0.72, 0.35), "carambanos"],
	"jefe_47": ["cabeza_t", "Corona del Emperador Hueco", 0, Color("ff50b0"), "corona"],
	"jefe_48": ["cabeza_t", "Cuernos del Latido", 0, Color("5a0408"), "cuernos"],
	"jefe_49": ["espalda_t", "Alas de la Primera Ceniza", 0, Color("160806"), "alas"],
	"aura_musgo": ["aura", "Aura de musgo", 0, Color(0.4, 0.9, 0.3)],
	"mascota_luciernaga": ["mascota", "Luciérnaga", 0, Color(0.7, 1.0, 0.3)],
	"estela_plata": ["estela", "Estela de plata", 0, Color(0.85, 0.9, 1.0)],
	"titulo_cazador": ["titulo", "Cazador de lugartenientes", 0, Color(0.7, 0.9, 0.6)],
	"aura_sangre": ["aura", "Aura de sangre", 0, Color(0.9, 0.05, 0.1)],
	"mascota_cuervo_blanco": ["mascota", "Cuervo blanco", 0, Color(0.9, 0.92, 0.95)],
	"estela_glacial": ["estela", "Estela glacial", 0, Color(0.4, 0.85, 1.0)],
	"titulo_implacable": ["titulo", "el Implacable", 0, Color(1.0, 0.5, 0.4)],
	"aura_tormenta": ["aura", "Aura de tormenta", 0, Color(0.55, 0.65, 1.0)],
	"mascota_calavera_verde": ["mascota", "Calavera maldita", 0, Color(0.5, 0.95, 0.45)],
	"estela_rosa": ["estela", "Estela de rosas", 0, Color(1.0, 0.45, 0.7)],
	"titulo_verdugo": ["titulo", "Verdugo de campeones", 0, Color(0.85, 0.4, 1.0)],
	"aura_abismo": ["aura", "Aura del abismo", 0, Color(0.15, 0.9, 0.8)],
	"mascota_fuego_azul": ["mascota", "Fuego azul", 0, Color(0.25, 0.55, 1.0)],
	"estela_negra": ["estela", "Estela de sombra", 0, Color(0.18, 0.08, 0.25)],
	"titulo_invicto": ["titulo", "el Invicto", 0, Color(1.0, 0.9, 0.5)],
	# Por tipo de enemigo: dos normales (título y adorno) y uno épico (de sus capitanes y élites).
	"n_soldado_t": ["titulo", "Cazador de soldados", 0, Color(0.82, 0.84, 0.86)],
	"n_soldado_a": ["adorno_t", "Vincha del soldado", 0, Color(0.95, 0.29, 0.29), "vincha"],
	"e_soldado": ["aura", "Aura del soldado", 0, Color(0.17, 1.00, 0.15)],
	"n_ballestero_t": ["titulo", "Cazador de ballesteros", 0, Color(0.82, 0.84, 0.86)],
	"n_ballestero_a": ["adorno_t", "Pluma del ballestero", 0, Color(0.29, 0.48, 0.95), "pluma"],
	"e_ballestero": ["estela", "Estela del ballestero", 0, Color(1.00, 0.15, 0.42)],
	"n_lobo_t": ["titulo", "Cazador de lobos", 0, Color(0.82, 0.84, 0.86)],
	"n_lobo_a": ["adorno_t", "Orejas de lobo", 0, Color(0.67, 0.95, 0.29), "orejas_c"],
	"e_lobo": ["mascota", "Espíritu de lobo", 0, Color(0.15, 0.66, 1.00)],
	"n_escudero_t": ["titulo", "Cazador de escuderos", 0, Color(0.82, 0.84, 0.86)],
	"n_escudero_a": ["adorno_t", "Insignia del escudero", 0, Color(0.95, 0.29, 0.87), "insignia"],
	"e_escudero": ["aura", "Aura del escudero", 0, Color(0.91, 1.00, 0.15)],
	"n_oso_t": ["titulo", "Cazador de osos", 0, Color(0.82, 0.84, 0.86)],
	"n_oso_a": ["adorno_t", "Orejas de oso", 0, Color(0.29, 0.95, 0.84), "orejas_c"],
	"e_oso": ["estela", "Estela de oso", 0, Color(0.84, 0.15, 1.00)],
	"n_alimana_t": ["titulo", "Cazador de alimañas", 0, Color(0.82, 0.84, 0.86)],
	"n_alimana_a": ["adorno_t", "Antifaz de alimaña", 0, Color(0.95, 0.64, 0.29), "antifaz"],
	"e_alimana": ["mascota", "Espíritu de alimaña", 0, Color(0.15, 1.00, 0.59)],
	"n_asesino_t": ["titulo", "Cazador de asesinos", 0, Color(0.82, 0.84, 0.86)],
	"n_asesino_a": ["adorno_t", "Bufanda del asesino", 0, Color(0.45, 0.29, 0.95), "bufanda"],
	"e_asesino": ["aura", "Aura del asesino", 0, Color(1.00, 0.34, 0.15)],
	"n_lancero_t": ["titulo", "Cazador de lanceros", 0, Color(0.82, 0.84, 0.86)],
	"n_lancero_a": ["adorno_t", "Penacho del lancero", 0, Color(0.31, 0.95, 0.29), "penacho"],
	"e_lancero": ["estela", "Estela del lancero", 0, Color(0.15, 0.20, 1.00)],
	"n_rata_t": ["titulo", "Cazador de ratas", 0, Color(0.82, 0.84, 0.86)],
	"n_rata_a": ["adorno_t", "Orejas de rata", 0, Color(0.95, 0.29, 0.51), "orejas_c"],
	"e_rata": ["mascota", "Espíritu de rata", 0, Color(0.45, 1.00, 0.15)],
	"n_portabrasas_t": ["titulo", "Cazador de portabrasas", 0, Color(0.82, 0.84, 0.86)],
	"n_portabrasas_a": ["adorno_t", "Velas del portabrasas", 0, Color(0.29, 0.70, 0.95), "velas"],
	"e_portabrasas": ["aura", "Aura del portabrasas", 0, Color(1.00, 0.15, 0.70)],
	"n_jabali_t": ["titulo", "Cazador de jabalíes", 0, Color(0.82, 0.84, 0.86)],
	"n_jabali_a": ["adorno_t", "Colmillos de jabalí", 0, Color(0.90, 0.95, 0.29), "colmillos"],
	"e_jabali": ["estela", "Estela de jabalí", 0, Color(0.15, 0.95, 1.00)],
	"n_bombardero_t": ["titulo", "Cazador de bombarderos", 0, Color(0.82, 0.84, 0.86)],
	"n_bombardero_a": ["adorno_t", "Frascos del bombardero", 0, Color(0.81, 0.29, 0.95), "frascos"],
	"e_bombardero": ["mascota", "Espíritu del bombardero", 0, Color(1.00, 0.80, 0.15)],
	"n_bruto_t": ["titulo", "Cazador de verdugos", 0, Color(0.82, 0.84, 0.86)],
	"n_bruto_a": ["adorno_t", "Delantal del verdugo", 0, Color(0.29, 0.95, 0.61), "delantal"],
	"e_bruto": ["aura", "Aura del verdugo", 0, Color(0.55, 0.15, 1.00)],
	"n_arana_t": ["titulo", "Cazador de arañas", 0, Color(0.82, 0.84, 0.86)],
	"n_arana_a": ["adorno_t", "Ojo de araña", 0, Color(0.95, 0.42, 0.29), "amuleto"],
	"e_arana": ["estela", "Estela de araña", 0, Color(0.15, 1.00, 0.31)],
	"n_furioso_t": ["titulo", "Cazador de berserkers", 0, Color(0.82, 0.84, 0.86)],
	"n_furioso_a": ["adorno_t", "Cintas del berserker", 0, Color(0.29, 0.34, 0.95), "cintas"],
	"e_furioso": ["mascota", "Espíritu del berserker", 0, Color(1.00, 0.15, 0.24)],
	"n_hechicero_t": ["titulo", "Cazador de hechiceros", 0, Color(0.82, 0.84, 0.86)],
	"n_hechicero_a": ["adorno_t", "Gema del hechicero", 0, Color(0.54, 0.95, 0.29), "gema"],
	"e_hechicero": ["aura", "Aura del hechicero", 0, Color(0.15, 0.49, 1.00)],
	"n_saqueador_t": ["titulo", "Cazador de saqueadores", 0, Color(0.82, 0.84, 0.86)],
	"n_saqueador_a": ["adorno_t", "Mochila del saqueador", 0, Color(0.95, 0.29, 0.73), "mochila"],
	"e_saqueador": ["estela", "Estela del saqueador", 0, Color(0.74, 1.00, 0.15)],
	"n_chaman_t": ["titulo", "Cazador de chamanes", 0, Color(0.82, 0.84, 0.86)],
	"n_chaman_a": ["adorno_t", "Flor del chamán", 0, Color(0.29, 0.93, 0.95), "flor"],
	"e_chaman": ["mascota", "Espíritu del chamán", 0, Color(1.00, 0.15, 0.99)],
	"n_cuervo_t": ["titulo", "Cazador de cuervos", 0, Color(0.82, 0.84, 0.86)],
	"n_cuervo_a": ["adorno_t", "Pluma de cuervo", 0, Color(0.95, 0.78, 0.29), "pluma"],
	"e_cuervo": ["aura", "Aura de cuervo", 0, Color(0.15, 1.00, 0.77)],
	"n_abanderado_t": ["titulo", "Cazador de abanderados", 0, Color(0.82, 0.84, 0.86)],
	"n_abanderado_a": ["adorno_t", "Lazos del abanderado", 0, Color(0.59, 0.29, 0.95), "cintas"],
	"e_abanderado": ["estela", "Estela del abanderado", 0, Color(1.00, 0.52, 0.15)],
	"n_nigromante_t": ["titulo", "Cazador de nigromantes", 0, Color(0.82, 0.84, 0.86)],
	"n_nigromante_a": ["adorno_t", "Cráneos del nigromante", 0, Color(0.29, 0.95, 0.39), "craneos"],
	"e_nigromante": ["mascota", "Espíritu del nigromante", 0, Color(0.27, 0.15, 1.00)],
	"n_gargola_t": ["titulo", "Cazador de gárgolas", 0, Color(0.82, 0.84, 0.86)],
	"n_gargola_a": ["adorno_t", "Colmillos de gárgola", 0, Color(0.95, 0.29, 0.37), "colmillos"],
	"e_gargola": ["aura", "Aura de gárgola", 0, Color(0.28, 1.00, 0.15)],
	"n_serpiente_t": ["titulo", "Cazador de serpientes", 0, Color(0.82, 0.84, 0.86)],
	"n_serpiente_a": ["adorno_t", "Piel de serpiente", 0, Color(0.29, 0.57, 0.95), "bufanda"],
	"e_serpiente": ["estela", "Estela de serpiente", 0, Color(1.00, 0.15, 0.53)],
	"n_caballero_t": ["titulo", "Cazador de caballeros oscuros", 0, Color(0.82, 0.84, 0.86)],
	"n_caballero_a": ["adorno_t", "Blasón del caballero oscuro", 0, Color(0.76, 0.95, 0.29), "insignia"],
	"e_caballero": ["mascota", "Espíritu del caballero oscuro", 0, Color(0.15, 0.78, 1.00)],
	"n_carcelero_t": ["titulo", "Cazador de carceleros", 0, Color(0.82, 0.84, 0.86)],
	"n_carcelero_a": ["adorno_t", "Cadenas del carcelero", 0, Color(0.94, 0.29, 0.95), "cadenas"],
	"e_carcelero": ["aura", "Aura del carcelero", 0, Color(1.00, 0.98, 0.15)],
	"n_arquero_t": ["titulo", "Cazador de arqueros negros", 0, Color(0.82, 0.84, 0.86)],
	"n_arquero_a": ["adorno_t", "Pluma del arquero negro", 0, Color(0.29, 0.95, 0.75), "pluma"],
	"e_arquero": ["estela", "Estela del arquero negro", 0, Color(0.73, 0.15, 1.00)],
	"n_custodio_t": ["titulo", "Cazador de custodios", 0, Color(0.82, 0.84, 0.86)],
	"n_custodio_a": ["adorno_t", "Runa del custodio", 0, Color(0.95, 0.56, 0.29), "amuleto"],
	"e_custodio": ["mascota", "Espíritu del custodio", 0, Color(0.15, 1.00, 0.48)],
	"n_segador_t": ["titulo", "Cazador de segadores", 0, Color(0.82, 0.84, 0.86)],
	"n_segador_a": ["adorno_t", "Sudario del segador", 0, Color(0.36, 0.29, 0.95), "bufanda"],
	"e_segador": ["aura", "Aura del segador", 0, Color(1.00, 0.23, 0.15)],
	"n_criomante_t": ["titulo", "Cazador de criomantes", 0, Color(0.82, 0.84, 0.86)],
	"n_criomante_a": ["adorno_t", "Flor de escarcha del criomante", 0, Color(0.40, 0.95, 0.29), "flor"],
	"e_criomante": ["estela", "Estela del criomante", 0, Color(0.15, 0.32, 1.00)],
	"n_desangrador_t": ["titulo", "Cazador de desangradores", 0, Color(0.82, 0.84, 0.86)],
	"n_desangrador_a": ["adorno_t", "Gota del desangrador", 0, Color(0.95, 0.29, 0.60), "amuleto"],
	"e_desangrador": ["mascota", "Espíritu del desangrador", 0, Color(0.56, 1.00, 0.15)],
	"n_coloso_t": ["titulo", "Cazador de colosos", 0, Color(0.82, 0.84, 0.86)],
	"n_coloso_a": ["adorno_t", "Ganchos del coloso", 0, Color(0.29, 0.79, 0.95), "ganchos"],
	"e_coloso": ["aura", "Aura del coloso", 0, Color(1.00, 0.15, 0.81)],
	"n_espectro_t": ["titulo", "Cazador de espectros", 0, Color(0.82, 0.84, 0.86)],
	"n_espectro_a": ["adorno_t", "Jirones del espectro", 0, Color(0.95, 0.92, 0.29), "cintas"],
	"e_espectro": ["estela", "Estela del espectro", 0, Color(0.15, 1.00, 0.94)],
	"n_duelista_t": ["titulo", "Cazador de duelistas", 0, Color(0.82, 0.84, 0.86)],
	"n_duelista_a": ["adorno_t", "Rosa del duelista", 0, Color(0.72, 0.29, 0.95), "rosa"],
	"e_duelista": ["mascota", "Espíritu del duelista", 0, Color(1.00, 0.69, 0.15)],
	"n_zapador_t": ["titulo", "Cazador de zapadores", 0, Color(0.82, 0.84, 0.86)],
	"n_zapador_a": ["adorno_t", "Mochila del zapador", 0, Color(0.29, 0.95, 0.53), "mochila"],
	"e_zapador": ["aura", "Aura del zapador", 0, Color(0.44, 0.15, 1.00)],
	"n_brincador_t": ["titulo", "Cazador de brincadores", 0, Color(0.82, 0.84, 0.86)],
	"n_brincador_a": ["adorno_t", "Orejas del brincador", 0, Color(0.95, 0.33, 0.29), "orejas_c"],
	"e_brincador": ["estela", "Estela del brincador", 0, Color(0.15, 1.00, 0.19)],
	"n_artillero_t": ["titulo", "Cazador de artilleros", 0, Color(0.82, 0.84, 0.86)],
	"n_artillero_a": ["adorno_t", "Anteojeras del artillero", 0, Color(0.29, 0.43, 0.95), "vincha"],
	"e_artillero": ["mascota", "Espíritu del artillero", 0, Color(1.00, 0.15, 0.35)],
	"n_magnetista_t": ["titulo", "Cazador de magnetistas", 0, Color(0.82, 0.84, 0.86)],
	"n_magnetista_a": ["adorno_t", "Imán del magnetista", 0, Color(0.63, 0.95, 0.29), "amuleto"],
	"e_magnetista": ["aura", "Aura del magnetista", 0, Color(0.15, 0.60, 1.00)],
	"n_lanzallamas_t": ["titulo", "Cazador de lanzallamas", 0, Color(0.82, 0.84, 0.86)],
	"n_lanzallamas_a": ["adorno_t", "Tanque del lanzallamas", 0, Color(0.95, 0.29, 0.82), "mochila"],
	"e_lanzallamas": ["estela", "Estela del lanzallamas", 0, Color(0.85, 1.00, 0.15)],
	"n_trampero_t": ["titulo", "Cazador de tramperos", 0, Color(0.82, 0.84, 0.86)],
	"n_trampero_a": ["adorno_t", "Cepo del trampero", 0, Color(0.29, 0.95, 0.89), "colmillos"],
	"e_trampero": ["mascota", "Espíritu del trampero", 0, Color(0.90, 0.15, 1.00)],
	"n_vengador_t": ["titulo", "Cazador de vengadores", 0, Color(0.82, 0.84, 0.86)],
	"n_vengador_a": ["adorno_t", "Bufanda del vengador", 0, Color(0.95, 0.69, 0.29), "bufanda"],
	"e_vengador": ["aura", "Aura del vengador", 0, Color(0.15, 1.00, 0.65)],
	"n_centinela_t": ["titulo", "Cazador de centinelas", 0, Color(0.82, 0.84, 0.86)],
	"n_centinela_a": ["adorno_t", "Laurel del centinela", 0, Color(0.50, 0.29, 0.95), "laurel"],
	"e_centinela": ["estela", "Estela del centinela", 0, Color(1.00, 0.40, 0.15)],
	"n_eco_t": ["titulo", "Cazador de ecos", 0, Color(0.82, 0.84, 0.86)],
	"n_eco_a": ["adorno_t", "Gema del eco", 0, Color(0.29, 0.95, 0.30), "gema"],
	"e_eco": ["mascota", "Espíritu del eco", 0, Color(0.16, 0.15, 1.00)],
	"n_mimico_t": ["titulo", "Cazador de cofres mímicos", 0, Color(0.82, 0.84, 0.86)],
	"n_mimico_a": ["adorno_t", "Dientes de mímico", 0, Color(0.95, 0.29, 0.46), "colmillos"],
	"e_mimico": ["aura", "Aura de mímico", 0, Color(0.39, 1.00, 0.15)],
}

## id: [nombre, qué hace, precio, dibujo]
const BLESSINGS := {
	"reliquia": ["Reliquia prestada", "Empiezas eligiendo una mejora rara", 250, "herencia"],
	"fenix": ["Pluma de fénix", "Un golpe mortal no te mata, una vez más", 400, "fenix"],
	"cantimplora": ["Frascos de sobra", "+2 frascos de cura", 200, "frasco"],
	"aceite": ["Aceite de guerra", "+10% de daño", 300, "filo"],
}


static func trophies() -> Array:
	return ITEMS.keys().filter(func(id): return ITEMS[id][2] == 0)


## El trofeo que suelta el comandante de ese nivel.
static func boss_drop(level: int) -> String:
	return "jefe_%d" % posmod(level - 1, 50)


## El que suelta su lugarteniente, o "" si en ese nivel ya no queda ninguno nuevo.
static func sub_drop(level: int) -> String:
	var index := level / 3 - 1
	return SUB_DROPS[index] if level % 3 == 0 and index >= 0 and index < SUB_DROPS.size() else ""


static func rarity(id: String) -> String:
	if not ITEMS.has(id) or ITEMS[id][2] > 0:
		return ""
	if id.begins_with("jefe_"):
		return "legendario"
	return "normal" if id.begins_with("n_") else "epico"


## Lo que puede soltar un enemigo de ese tipo: "n" normal, "e" épico.
static func drops(kind: String, tier: String) -> Array:
	var ids: Array = ["n_%s_t" % kind, "n_%s_a" % kind] if tier == "n" else ["e_%s" % kind]
	return ids.filter(func(id): return ITEMS.has(id))


## El color de lo que lleva puesto en ese hueco, o `null`.
static func color(worn: Dictionary, slot: String):
	var id: String = worn.get(slot, "")
	return ITEMS[id][3] if ITEMS.has(id) else null


static func bless(p, ids: Array) -> void:
	for id in ids:
		match id:
			"reliquia":
				p.pending += 1
				p.premium += 1
			"fenix":
				p.rebirth += 1
			"cantimplora":
				p.abilities.max_flasks += 2
				p.abilities.flasks += 2
			"aceite":
				p.damage_mult += 0.10
