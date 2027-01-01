## Golpes fuertes y cargados de cada arma: las rutas de combo. Datos puros.
## Fuerte según cuántos golpes normales llevas (0 = de salida); "carga" = mantener el botón de atacar.
extends RefCounted

## [nombre, animación, dónde pega, daño×, alcance×, arco, preparar, golpe, recuperar, avance, empuje, extras]
## extras: golpes = impactos seguidos; onda = radio de la onda al pegar; aturde = segundos;
## disparo = "saeta" / "brasa" / "jabalina"; abanico = saetas; robo = vida al acertar; tira = atrae;
## firme = no te cortan; ejecuta = remata a los que estén por debajo de esa parte de la vida.
const DATA := {
	"espada": {"fuerte": [
		["Tajo pesado", "1H_Melee_Attack_Chop", 0.56, 1.9, 1.05, 110.0, 0.34, 0.12, 0.40, 3.0, 6.0, {}],
		["Tajo ascendente", "1H_Melee_Attack_Slice_Diagonal", 0.43, 1.7, 1.0, 120.0, 0.24, 0.12, 0.32, 4.0, 3.0, {"aturde": 0.9}],
		["Estocada perforante", "1H_Melee_Attack_Stab", 0.26, 2.2, 1.35, 45.0, 0.26, 0.16, 0.36, 12.0, 7.0, {}],
		["Remolino de acero", "2H_Melee_Attack_Spin", 0.48, 2.5, 1.15, 360.0, 0.28, 0.22, 0.42, 2.0, 8.0, {}],
	], "carga": ["Tajo de brasas", "2H_Melee_Attack_Chop", 0.51, 4.2, 1.2, 150.0, 0.18, 0.14, 0.52, 5.0, 10.0, {"onda": 3.0, "firme": true}]},
	"martillo": {"fuerte": [
		["Golpe de abajo", "2H_Melee_Attack_Slice", 0.36, 1.3, 1.0, 140.0, 0.45, 0.14, 0.48, 3.0, 4.0, {"aturde": 1.0, "firme": true}],
		["Molinete", "2H_Melee_Attack_Spin", 0.48, 1.25, 1.15, 360.0, 0.5, 0.3, 0.6, 2.0, 11.0, {"golpes": 2, "firme": true}],
	], "carga": ["Terremoto", "1H_Melee_Attack_Jump_Chop", 0.55, 3.0, 1.1, 180.0, 0.35, 0.14, 0.7, 6.0, 12.0, {"onda": 4.6, "aturde": 1.4, "firme": true}]},
	"lanza": {"fuerte": [
		["Barrido de asta", "2H_Melee_Attack_Slice", 0.36, 1.2, 0.9, 210.0, 0.28, 0.14, 0.38, 2.0, 9.0, {}],
		["Triple punzada", "2H_Melee_Attack_Stab", 0.26, 0.85, 1.05, 40.0, 0.22, 0.42, 0.34, 3.0, 2.0, {"golpes": 3}],
		["Embestida", "2H_Melee_Attack_Stab", 0.26, 2.3, 1.1, 50.0, 0.3, 0.28, 0.42, 15.0, 10.0, {"firme": true}],
	], "carga": ["Jabalina", "Throw", 0.45, 3.4, 1.0, 30.0, 0.22, 0.05, 0.5, 0.0, 9.0, {"disparo": "jabalina"}]},
	"dagas": {"fuerte": [
		["Corte cruzado", "Dualwield_Melee_Attack_Chop", 0.4, 2.0, 1.0, 110.0, 0.2, 0.1, 0.28, 3.0, 4.0, {}],
		["Puñalada doble", "Dualwield_Melee_Attack_Stab", 0.25, 1.4, 1.1, 60.0, 0.16, 0.24, 0.26, 4.0, 2.0, {"golpes": 2}],
		["Danza de filos", "2H_Melee_Attack_Spinning", 0.5, 0.85, 1.15, 360.0, 0.16, 0.56, 0.3, 5.0, 1.0, {"golpes": 4}],
		["Salto del halcón", "1H_Melee_Attack_Jump_Chop", 0.55, 3.2, 1.2, 80.0, 0.3, 0.16, 0.36, 11.0, 6.0, {"aturde": 0.5}],
	], "carga": ["Mil cortes", "Dualwield_Melee_Attack_Slice", 0.5, 0.8, 1.2, 130.0, 0.14, 0.72, 0.4, 2.5, 0.5, {"golpes": 7}]},
	"mandoble": {"fuerte": [
		["Tajo descomunal", "2H_Melee_Attack_Chop", 0.51, 1.8, 1.05, 100.0, 0.46, 0.14, 0.48, 3.0, 9.0, {"firme": true}],
		["Placaje", "Dodge_Forward", 0.5, 0.6, 0.8, 90.0, 0.12, 0.2, 0.18, 10.0, 12.0, {"firme": true, "aturde": 0.7}],
		["Barrido colosal", "2H_Melee_Attack_Slice", 0.36, 2.3, 1.2, 270.0, 0.36, 0.18, 0.46, 3.0, 10.0, {"firme": true}],
	], "carga": ["Golpe verdadero", "2H_Melee_Attack_Chop", 0.51, 3.6, 1.15, 90.0, 0.24, 0.14, 0.72, 5.0, 12.0, {"firme": true, "onda": 2.4}]},
	"hacha": {"fuerte": [
		["Hachazo partidor", "2H_Melee_Attack_Chop", 0.45, 1.8, 1.05, 90.0, 0.44, 0.14, 0.44, 3.0, 7.0, {"firme": true, "aturde": 0.6}],
		["Torbellino de hacha", "2H_Melee_Attack_Spin", 0.48, 1.4, 1.1, 360.0, 0.34, 0.4, 0.46, 3.0, 8.0, {"golpes": 2, "firme": true}],
	], "carga": ["Ejecución", "2H_Melee_Attack_Chop", 0.45, 3.8, 1.1, 130.0, 0.28, 0.14, 0.6, 4.0, 10.0, {"ejecuta": 0.22, "firme": true}]},
	"ballesta": {"fuerte": [
		["Saeta perforante", "2H_Ranged_Shoot", 0.3, 2.0, 1.0, 20.0, 0.45, 0.05, 0.5, 0.0, 8.0, {"disparo": "saeta", "atraviesa": true}],
		["Ráfaga", "2H_Ranged_Shoot", 0.3, 0.8, 1.0, 30.0, 0.3, 0.05, 0.55, 0.0, 3.0, {"disparo": "saeta", "abanico": 3}],
	], "carga": ["Saeta explosiva", "2H_Ranged_Aiming", 0.5, 2.6, 1.0, 20.0, 0.2, 0.05, 0.6, 0.0, 9.0, {"disparo": "brasa"}]},
	"guadana": {"fuerte": [
		["Siega", "2H_Melee_Attack_Slice", 0.35, 1.7, 1.15, 300.0, 0.34, 0.16, 0.4, 2.0, 5.0, {"robo": 4.0}],
		["Guadañazo", "1H_Melee_Attack_Slice_Horizontal", 0.27, 1.6, 1.25, 200.0, 0.24, 0.12, 0.34, 4.0, 4.0, {"tira": true}],
		["Cosecha roja", "2H_Melee_Attack_Spinning", 0.5, 1.0, 1.15, 360.0, 0.24, 0.6, 0.42, 3.5, 2.0, {"golpes": 3, "robo": 3.0}],
	], "carga": ["Luna de sangre", "2H_Melee_Attack_Spin", 0.48, 3.4, 1.35, 360.0, 0.26, 0.18, 0.55, 2.0, 9.0, {"robo": 10.0, "firme": true}]},
	"mayal": {"fuerte": [
		["Latigazo", "1H_Melee_Attack_Slice_Horizontal", 0.27, 1.5, 1.45, 80.0, 0.36, 0.14, 0.42, 2.0, 7.0, {}],
		["Molino de hierro", "2H_Melee_Attack_Spinning", 0.5, 0.8, 1.2, 360.0, 0.3, 0.7, 0.44, 4.0, 4.0, {"golpes": 4}],
		["Cráneo partido", "2H_Melee_Attack_Chop", 0.51, 2.4, 1.1, 100.0, 0.42, 0.14, 0.48, 3.0, 6.0, {"aturde": 1.3}],
	], "carga": ["Cometa", "Throw", 0.45, 2.8, 1.0, 40.0, 0.3, 0.1, 0.6, 0.0, 10.0, {"onda": 3.2, "lejos": 4.5}]},
	"estoque": {"fuerte": [
		["Estocada doble", "1H_Melee_Attack_Stab", 0.26, 1.2, 1.1, 40.0, 0.18, 0.24, 0.28, 5.0, 2.0, {"golpes": 2}],
		["Fondo", "2H_Melee_Attack_Stab", 0.26, 2.1, 1.35, 35.0, 0.22, 0.14, 0.34, 12.0, 6.0, {}],
		["Relámpago", "Dodge_Forward", 0.5, 1.8, 1.0, 90.0, 0.1, 0.22, 0.24, 18.0, 3.0, {}],
	], "carga": ["Punzada mortal", "1H_Melee_Attack_Stab", 0.26, 4.0, 1.5, 30.0, 0.16, 0.12, 0.44, 14.0, 9.0, {}]},
	"guanteletes": {"fuerte": [
		["Gancho al mentón", "Unarmed_Melee_Attack_Punch_B", 0.45, 2.2, 1.05, 90.0, 0.2, 0.1, 0.26, 3.0, 4.0, {"aturde": 1.0}],
		["Patada", "Unarmed_Melee_Attack_Kick", 0.45, 2.0, 1.25, 120.0, 0.18, 0.12, 0.28, 2.0, 14.0, {}],
		["Lluvia de puños", "Unarmed_Melee_Attack_Punch_A", 0.45, 0.8, 1.05, 100.0, 0.12, 0.6, 0.3, 3.0, 0.5, {"golpes": 6}],
		["Puño sísmico", "1H_Melee_Attack_Jump_Chop", 0.55, 2.6, 1.0, 120.0, 0.34, 0.12, 0.4, 7.0, 10.0, {"onda": 3.4}],
	], "carga": ["Golpe del coloso", "Unarmed_Melee_Attack_Punch_B", 0.45, 6.0, 1.2, 90.0, 0.2, 0.12, 0.6, 12.0, 20.0, {"firme": true, "aturde": 1.5}]},
	"alabarda": {"fuerte": [
		["Enganche", "2H_Melee_Attack_Slice", 0.36, 1.3, 1.05, 90.0, 0.34, 0.14, 0.38, 0.0, 14.0, {"tira": true}],
		["Molino de alabarda", "2H_Melee_Attack_Spin", 0.48, 1.8, 1.05, 360.0, 0.4, 0.24, 0.5, 2.0, 9.0, {"firme": true}],
		["Carga del portaestandarte", "2H_Melee_Attack_Stab", 0.26, 2.4, 1.0, 45.0, 0.36, 0.34, 0.46, 14.0, 11.0, {"firme": true}],
	], "carga": ["Tajo del verdugo", "2H_Melee_Attack_Chop", 0.51, 4.2, 1.2, 160.0, 0.3, 0.14, 0.6, 3.0, 11.0, {"firme": true}]},
	"baculo": {"fuerte": [
		["Llama viva", "Spellcast_Shoot", 0.4, 1.2, 0.34, 80.0, 0.3, 0.2, 0.4, 0.0, 5.0, {"golpes": 2, "quema": 3.0}],
		["Tres brasas", "Spellcast_Shoot", 0.4, 0.7, 1.0, 30.0, 0.34, 0.05, 0.6, 0.0, 3.0, {"disparo": "brasa", "abanico": 3}],
	], "carga": ["Sol pequeño", "Spellcast_Raise", 0.5, 3.4, 1.0, 20.0, 0.25, 0.05, 0.65, 0.0, 10.0, {"disparo": "sol"}]},
	"sable": {"fuerte": [
		["Tajo giratorio", "2H_Melee_Attack_Spin", 0.48, 1.8, 1.1, 360.0, 0.24, 0.18, 0.32, 3.0, 5.0, {}],
		["Media luna", "1H_Melee_Attack_Slice_Diagonal", 0.43, 1.9, 1.15, 160.0, 0.2, 0.12, 0.3, 8.0, 5.0, {}],
		["Paso de luna", "Dodge_Forward", 0.5, 2.2, 1.0, 120.0, 0.12, 0.24, 0.24, 17.0, 3.0, {"atraviesa": true}],
	], "carga": ["Cien lunas", "2H_Melee_Attack_Spinning", 0.5, 1.1, 1.25, 360.0, 0.2, 0.7, 0.36, 6.0, 1.0, {"golpes": 5, "firme": true}]},
}

## Combos sencillos de todas las armas, con el botón de atacar: corriendo, al salir de una esquiva
## y justo después de bloquear. Mismo formato que arriba; "ligero" = no cuenta como golpe fuerte.
const QUICK := {
	"espada": {"carrera": ["Tajo a la carrera", "1H_Melee_Attack_Slice_Horizontal", 0.27, 1.5, 1.05, 130.0, 0.16, 0.14, 0.32, 10.0, 6.0, {"ligero": true}],
		"esquiva": ["Corte rodado", "1H_Melee_Attack_Slice_Diagonal", 0.43, 1.3, 1.0, 120.0, 0.1, 0.12, 0.26, 4.0, 3.0, {"ligero": true}],
		"contra": ["Respuesta de escudo", "1H_Melee_Attack_Stab", 0.26, 1.7, 1.15, 70.0, 0.12, 0.12, 0.3, 6.0, 11.0, {}]},
	"martillo": {"carrera": ["Mazazo en carrera", "1H_Melee_Attack_Jump_Chop", 0.55, 1.5, 1.0, 130.0, 0.3, 0.14, 0.48, 9.0, 9.0, {"ligero": true}],
		"esquiva": ["Barrido bajo", "2H_Melee_Attack_Slice", 0.36, 1.15, 1.05, 160.0, 0.22, 0.14, 0.36, 3.0, 7.0, {"ligero": true}],
		"contra": ["Golpe de réplica", "2H_Melee_Attack_Chop", 0.51, 1.6, 1.0, 110.0, 0.22, 0.12, 0.44, 4.0, 12.0, {}]},
	"lanza": {"carrera": ["Carga de lanza", "2H_Melee_Attack_Stab", 0.26, 1.6, 1.1, 45.0, 0.18, 0.24, 0.34, 13.0, 8.0, {"ligero": true}],
		"esquiva": ["Punzada rodada", "2H_Melee_Attack_Stab", 0.26, 1.3, 1.05, 50.0, 0.1, 0.12, 0.26, 5.0, 3.0, {"ligero": true}],
		"contra": ["Barrido de defensa", "2H_Melee_Attack_Slice", 0.36, 1.5, 0.95, 200.0, 0.16, 0.14, 0.32, 1.0, 13.0, {}]},
	"dagas": {"carrera": ["Pasada veloz", "Dualwield_Melee_Attack_Slice", 0.5, 1.4, 1.1, 110.0, 0.1, 0.2, 0.24, 12.0, 2.0, {"ligero": true}],
		"esquiva": ["Puñalada al salir", "Dualwield_Melee_Attack_Stab", 0.25, 1.35, 1.1, 60.0, 0.08, 0.1, 0.2, 5.0, 2.0, {"ligero": true}],
		"contra": ["Doble réplica", "Dualwield_Melee_Attack_Chop", 0.4, 0.95, 1.05, 100.0, 0.1, 0.28, 0.24, 4.0, 3.0, {"golpes": 2}]},
	"mandoble": {"carrera": ["Tajo en carrera", "2H_Melee_Attack_Slice", 0.36, 1.5, 1.1, 170.0, 0.26, 0.16, 0.42, 10.0, 9.0, {"ligero": true}],
		"esquiva": ["Giro de salida", "2H_Melee_Attack_Spin", 0.48, 1.15, 1.0, 360.0, 0.22, 0.2, 0.38, 2.0, 6.0, {"ligero": true}],
		"contra": ["Contratajo", "2H_Melee_Attack_Chop", 0.51, 1.7, 1.1, 100.0, 0.22, 0.12, 0.44, 4.0, 11.0, {}]},
	"hacha": {"carrera": ["Hachazo al vuelo", "1H_Melee_Attack_Jump_Chop", 0.55, 1.5, 1.05, 100.0, 0.28, 0.14, 0.44, 10.0, 7.0, {"ligero": true}],
		"esquiva": ["Revés rodado", "2H_Melee_Attack_Slice", 0.36, 1.2, 1.05, 150.0, 0.18, 0.14, 0.34, 3.0, 5.0, {"ligero": true}],
		"contra": ["Hachazo de réplica", "2H_Melee_Attack_Chop", 0.45, 1.7, 1.05, 90.0, 0.22, 0.12, 0.4, 4.0, 9.0, {}]},
	"ballesta": {"carrera": ["Disparo en marcha", "2H_Ranged_Shoot", 0.3, 1.3, 1.0, 25.0, 0.16, 0.05, 0.4, 6.0, 4.0, {"disparo": "saeta", "ligero": true}],
		"esquiva": ["Disparo al rodar", "2H_Ranged_Shoot", 0.3, 1.2, 1.0, 25.0, 0.1, 0.05, 0.34, 0.0, 4.0, {"disparo": "saeta", "ligero": true}],
		"contra": ["Tres a quemarropa", "2H_Ranged_Shoot", 0.3, 0.65, 1.0, 40.0, 0.16, 0.05, 0.44, 0.0, 9.0, {"disparo": "saeta", "abanico": 3}]},
	"guadana": {"carrera": ["Siega a la carrera", "1H_Melee_Attack_Slice_Horizontal", 0.27, 1.45, 1.2, 200.0, 0.2, 0.14, 0.36, 10.0, 4.0, {"ligero": true}],
		"esquiva": ["Guadaña rodante", "2H_Melee_Attack_Spin", 0.48, 1.1, 1.1, 360.0, 0.18, 0.2, 0.34, 3.0, 3.0, {"ligero": true}],
		"contra": ["Sombra vengadora", "2H_Melee_Attack_Slice", 0.35, 1.6, 1.15, 240.0, 0.18, 0.14, 0.36, 3.0, 7.0, {"robo": 3.0}]},
	"mayal": {"carrera": ["Latigazo en carrera", "1H_Melee_Attack_Slice_Horizontal", 0.27, 1.4, 1.35, 110.0, 0.24, 0.14, 0.4, 9.0, 7.0, {"ligero": true}],
		"esquiva": ["Vuelta corta", "2H_Melee_Attack_Spin", 0.48, 1.1, 1.05, 360.0, 0.22, 0.2, 0.38, 2.0, 5.0, {"ligero": true}],
		"contra": ["Bola de respuesta", "2H_Melee_Attack_Chop", 0.51, 1.6, 1.1, 100.0, 0.24, 0.14, 0.42, 3.0, 11.0, {}]},
	"estoque": {"carrera": ["Estocada corriendo", "1H_Melee_Attack_Stab", 0.26, 1.6, 1.3, 35.0, 0.12, 0.16, 0.28, 14.0, 5.0, {"ligero": true}],
		"esquiva": ["Pinchazo de salida", "1H_Melee_Attack_Stab", 0.26, 1.3, 1.15, 40.0, 0.08, 0.1, 0.22, 6.0, 2.0, {"ligero": true}],
		"contra": ["Respuesta fina", "2H_Melee_Attack_Stab", 0.26, 1.0, 1.3, 35.0, 0.1, 0.1, 0.28, 8.0, 6.0, {}]},
	"guanteletes": {"carrera": ["Puñetazo en carrera", "Unarmed_Melee_Attack_Punch_B", 0.45, 1.5, 1.1, 80.0, 0.12, 0.14, 0.26, 13.0, 10.0, {"ligero": true}],
		"esquiva": ["Patada rodada", "Unarmed_Melee_Attack_Kick", 0.45, 1.3, 1.15, 130.0, 0.1, 0.12, 0.24, 3.0, 9.0, {"ligero": true}],
		"contra": ["Uno-dos", "Unarmed_Melee_Attack_Punch_A", 0.45, 0.95, 1.05, 90.0, 0.08, 0.28, 0.24, 3.0, 3.0, {"golpes": 2}]},
	"alabarda": {"carrera": ["Carga corta", "2H_Melee_Attack_Stab", 0.26, 1.5, 1.05, 50.0, 0.22, 0.22, 0.38, 12.0, 9.0, {"ligero": true}],
		"esquiva": ["Media vuelta", "2H_Melee_Attack_Slice", 0.36, 1.15, 1.05, 180.0, 0.18, 0.14, 0.34, 2.0, 7.0, {"ligero": true}],
		"contra": ["Rechazo", "2H_Melee_Attack_Chop", 0.51, 1.6, 1.1, 110.0, 0.2, 0.12, 0.42, 2.0, 13.0, {}]},
	"baculo": {"carrera": ["Brasa en marcha", "Spellcast_Shoot", 0.4, 1.25, 1.0, 30.0, 0.18, 0.05, 0.4, 6.0, 3.0, {"disparo": "brasa", "ligero": true}],
		"esquiva": ["Chispa al rodar", "Spellcast_Shoot", 0.4, 1.15, 1.0, 30.0, 0.12, 0.05, 0.34, 0.0, 3.0, {"disparo": "brasa", "ligero": true}],
		"contra": ["Abanico de réplica", "Spellcast_Shoot", 0.4, 0.6, 1.0, 40.0, 0.18, 0.05, 0.46, 0.0, 8.0, {"disparo": "brasa", "abanico": 3}]},
	"sable": {"carrera": ["Corte al galope", "1H_Melee_Attack_Slice_Diagonal", 0.43, 1.5, 1.15, 150.0, 0.12, 0.14, 0.28, 14.0, 4.0, {"ligero": true}],
		"esquiva": ["Vuelta del sable", "1H_Melee_Attack_Slice_Horizontal", 0.27, 1.0, 1.1, 200.0, 0.1, 0.12, 0.24, 4.0, 4.0, {"ligero": true}],
		"contra": ["Devolución", "2H_Melee_Attack_Spin", 0.48, 1.6, 1.05, 360.0, 0.16, 0.16, 0.32, 2.0, 8.0, {}]},
}

const KEYS := ["nombre", "anim", "pega", "dano", "alcance", "arco", "preparar", "golpe", "recuperar", "paso", "empuje"]


## El movimiento `id` ("espada/1" o "espada/carga") como diccionario; {} si no existe.
static func get_move(id: String) -> Dictionary:
	var parts := id.split("/")
	if parts.size() != 2 or not DATA.has(parts[0]):
		return {}
	var raw: Array = []
	if parts[1] == "carga":
		raw = DATA[parts[0]]["carga"]
	elif parts[1] == "herida":
		raw = _wound_move(parts[0])
	elif QUICK[parts[0]].has(parts[1]):
		raw = QUICK[parts[0]][parts[1]]
	elif parts[1].is_valid_int() and int(parts[1]) >= 0 and int(parts[1]) < DATA[parts[0]]["fuerte"].size():
		raw = DATA[parts[0]]["fuerte"][int(parts[1])]
	if raw.is_empty():
		return {}
	var out: Dictionary = raw[11].duplicate()
	for i in KEYS.size():
		out[KEYS[i]] = raw[i]
	out["id"] = id
	return out


static func quick(weapon_id: String, kind: String) -> Dictionary:
	return get_move("%s/%s" % [weapon_id if QUICK.has(weapon_id) else "espada", kind])


## El salto sobre una herida abierta. El daño es como el de un golpe fuerte (la herida ya multiplica).
static func _wound_move(weapon_id: String) -> Array:
	var extra := {"herida": true, "firme": true, "salto": 1.9}
	var raw := ["Golpe certero", "1H_Melee_Attack_Jump_Chop", 0.55, 2.0, 1.3, 80.0, 0.36, 0.16, 0.4, 0.0, 9.0, extra]
	match weapon_id:
		"lanza", "estoque":
			raw[1] = "2H_Melee_Attack_Stab"
			raw[2] = 0.26
			extra["salto"] = 0.8
		"ballesta", "baculo":
			raw[1] = "2H_Ranged_Shoot" if weapon_id == "ballesta" else "Spellcast_Shoot"
			raw[2] = 0.3 if weapon_id == "ballesta" else 0.4
			extra["disparo"] = "saeta" if weapon_id == "ballesta" else "brasa"
	return raw


static func finisher(weapon_id: String) -> Dictionary:
	return get_move("%s/herida" % (weapon_id if DATA.has(weapon_id) else "espada"))


## El golpe fuerte que sigue a `lights` golpes normales.
static func heavy(weapon_id: String, lights: int) -> Dictionary:
	var list: Array = DATA.get(weapon_id, DATA["espada"])["fuerte"]
	return get_move("%s/%d" % [weapon_id if DATA.has(weapon_id) else "espada", clampi(lights, 0, list.size() - 1)])


static func charged(weapon_id: String) -> Dictionary:
	return get_move("%s/carga" % (weapon_id if DATA.has(weapon_id) else "espada"))


## Las rutas del arma, para explicarlas en pantalla.
static func describe(weapon_id: String) -> Array:
	var out: Array = []
	if not DATA.has(weapon_id):
		return out
	var list: Array = DATA[weapon_id]["fuerte"]
	for i in list.size():
		var keys := "N · ".repeat(i) + "F"
		out.append("%s: %s" % [keys, list[i][0]])
	out.append("Mantén N: %s" % DATA[weapon_id]["carga"][0])
	for pair in [["carrera", "Corriendo, N"], ["esquiva", "Tras esquivar, N"], ["contra", "Tras bloquear, N"]]:
		out.append("%s: %s" % [pair[1], QUICK[weapon_id][pair[0]][0]])
	out.append("F junto a una herida abierta: Golpe certero")
	return out
