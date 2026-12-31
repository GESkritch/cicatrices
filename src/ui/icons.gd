## Dibujos sencillos de armas, habilidades y mejoras. Todo vectorial, sin archivos.
extends RefCounted

## Mejoras y cosas que comparten dibujo.
const SAME := {"vigor": "corazon", "coraza": "manto", "furia": "ira", "frascos": "frasco", "alquimia": "sangre",
	"presteza": "memoria", "ejecutor": "remate", "codicia": "ceniza", "alforja": "frasco", "espinas": "estallido",
	"cazador": "saeta", "sangre_fria": "sangre", "ceniza_viva": "meteoro", "fenix": "ceniza"}


## Dibuja `id` dentro de `rect` (se piensa en una cuadrícula de 100 x 100).
static func draw(on: CanvasItem, id: String, rect: Rect2, color: Color) -> void:
	var k := rect.size.x / 100.0
	var o := rect.position
	var w := maxf(2.0, 7.0 * k)
	var at := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * k
	var line := func(points: Array, width := -1.0):
		var out := PackedVector2Array()
		for i in range(0, points.size(), 2):
			out.append(at.call(points[i], points[i + 1]))
		on.draw_polyline(out, color, w if width < 0.0 else width, true)
	var shape := func(points: Array):
		var out := PackedVector2Array()
		for i in range(0, points.size(), 2):
			out.append(at.call(points[i], points[i + 1]))
		on.draw_colored_polygon(out, color)
	var ring := func(x: float, y: float, r: float, from := 0.0, to := TAU, width := -1.0):
		on.draw_arc(at.call(x, y), r * k, from, to, 32, color, w if width < 0.0 else width, true)
	var dot := func(x: float, y: float, r: float):
		on.draw_circle(at.call(x, y), r * k, color)
	match SAME.get(id, id):
		"espada":
			shape.call([82, 8, 92, 8, 92, 18, 44, 66, 34, 56])
			line.call([24, 56, 44, 76])
			line.call([34, 66, 14, 86])
			dot.call(13, 87, 6)
		"martillo":
			shape.call([46, 8, 92, 54, 74, 72, 28, 26])
			line.call([54, 46, 14, 86], w * 1.5)
		"lanza":
			shape.call([92, 8, 86, 42, 74, 30, 58, 14])
			line.call([66, 34, 10, 90])
		"dagas":
			for s in [false, true]:
				var x := func(v: float) -> float: return 100.0 - v if s else v
				shape.call([x.call(14.0), 10, x.call(30.0), 14, x.call(62.0), 56, x.call(52.0), 66])
				line.call([x.call(44.0), 70, x.call(68.0), 50])
				line.call([x.call(58.0), 62, x.call(78.0), 88])
		"hacha":
			line.call([30, 92, 66, 16])
			shape.call([58, 14, 90, 16, 96, 46, 82, 60, 72, 40, 52, 30])
		"guadana":
			line.call([74, 92, 62, 14])
			shape.call([62, 10, 30, 14, 8, 46, 28, 30, 62, 28])
		"onda":
			dot.call(50, 50, 10)
			ring.call(50, 50, 26)
			ring.call(50, 50, 43, 0.0, TAU, w * 0.6)
		"remate":
			line.call([14, 16, 86, 84], w * 1.4)
			line.call([86, 16, 14, 84], w * 1.4)
			dot.call(50, 50, 13)
		"embate":
			shape.call([92, 50, 58, 20, 58, 38, 34, 38, 34, 62, 58, 62, 58, 80])
			line.call([8, 30, 30, 30])
			line.call([4, 50, 24, 50])
			line.call([8, 70, 30, 70])
		"saeta":
			line.call([10, 90, 70, 30])
			shape.call([92, 8, 82, 44, 56, 18])
			line.call([10, 90, 10, 70])
			line.call([10, 90, 30, 90])
		"manto":
			shape.call([50, 6, 86, 20, 82, 60, 50, 94, 18, 60, 14, 20])
		"torbellino":
			ring.call(50, 50, 38, -0.4, 3.6)
			ring.call(50, 50, 22, 2.4, 6.4)
			shape.call([90, 30, 96, 58, 72, 46])
			dot.call(50, 50, 8)
		"grito":
			shape.call([10, 40, 30, 40, 54, 18, 54, 82, 30, 60, 10, 60])
			ring.call(54, 50, 22, -0.8, 0.8)
			ring.call(54, 50, 38, -0.8, 0.8)
		"sombra":
			ring.call(50, 32, 17)
			shape.call([20, 92, 32, 56, 68, 56, 80, 92, 62, 80, 50, 94, 38, 80])
		"meteoro":
			dot.call(66, 66, 22)
			line.call([12, 12, 52, 52], w * 1.4)
			line.call([36, 6, 62, 40], w * 0.7)
			line.call([6, 36, 40, 62], w * 0.7)
		"frasco":
			line.call([40, 10, 60, 10])
			line.call([44, 12, 44, 34])
			line.call([56, 12, 56, 34])
			ring.call(50, 62, 29)
			shape.call([26, 62, 74, 62, 68, 80, 50, 89, 32, 80])
		"ceniza":
			shape.call([52, 6, 74, 38, 82, 62, 70, 86, 50, 94, 30, 86, 18, 62, 30, 40, 40, 52, 40, 28])
		"corazon":
			dot.call(32, 36, 20)
			dot.call(68, 36, 20)
			shape.call([13, 43, 87, 43, 50, 90])
		"filo":
			shape.call([50, 6, 66, 40, 56, 40, 56, 70, 44, 70, 44, 40, 34, 40])
			line.call([28, 72, 72, 72])
			line.call([50, 72, 50, 94])
		"sangre":
			shape.call([50, 8, 74, 52, 50, 40, 26, 52])
			dot.call(50, 64, 27)
		"aliento":
			line.call([10, 34, 66, 34, 76, 24, 66, 14])
			line.call([10, 52, 82, 52, 92, 62, 80, 72])
			line.call([10, 70, 52, 70, 60, 80, 50, 88])
		"ira":
			shape.call([58, 6, 24, 56, 46, 56, 38, 94, 78, 40, 54, 40])
		"reflejos":
			ring.call(50, 50, 42, 0.5, 2.64)
			ring.call(50, 50, 42, 3.64, 5.78)
			dot.call(50, 50, 15)
		"pies":
			line.call([36, 8, 40, 60, 24, 82, 74, 86, 72, 72, 58, 62, 62, 8, 36, 8])
			line.call([8, 30, 24, 30])
			line.call([6, 48, 24, 48])
		"memoria":
			ring.call(50, 50, 40)
			line.call([50, 24, 50, 52, 70, 62])
		"trueno":
			shape.call([60, 4, 20, 54, 44, 54, 36, 96, 82, 40, 56, 40, 72, 4])
		"estallido":
			for i in 8:
				var a := TAU * i / 8.0
				line.call([50 + cos(a) * 18, 50 + sin(a) * 18, 50 + cos(a) * 44, 50 + sin(a) * 44])
			dot.call(50, 50, 12)
		"danza":
			ring.call(50, 50, 36, 0.3, 4.4)
			shape.call([20, 8, 40, 26, 16, 36])
			line.call([42, 66, 78, 30])
		"candado":
			ring.call(50, 38, 20, PI, TAU)
			line.call([30, 38, 30, 50])
			line.call([70, 38, 70, 50])
			shape.call([20, 48, 80, 48, 80, 90, 20, 90])
		"mandoble":
			shape.call([50, 4, 62, 18, 60, 66, 40, 66, 38, 18])
			line.call([22, 66, 78, 66], w * 1.3)
			line.call([50, 66, 50, 90], w * 1.1)
			dot.call(50, 92, 6)
		"ballesta":
			line.call([10, 50, 84, 50], w * 1.1)
			ring.call(46, 50, 32, -1.2, 1.2)
			line.call([58, 20, 26, 50, 58, 80], w * 0.7)
			shape.call([94, 50, 74, 38, 74, 62])
		"mayal":
			line.call([14, 86, 34, 34], w * 1.4)
			line.call([34, 34, 52, 18, 70, 42], w * 0.7)
			dot.call(52, 18, 5)
			dot.call(70, 64, 15)
			for i in 6:
				var a := TAU * i / 6.0
				line.call([70 + cos(a) * 12, 64 + sin(a) * 12, 70 + cos(a) * 24, 64 + sin(a) * 24], w * 0.8)
		"estoque":
			line.call([34, 66, 92, 8], w * 0.65)
			shape.call([22, 54, 46, 78, 32, 80, 20, 68])
			line.call([25, 75, 13, 87], w * 0.9)
			dot.call(12, 88, 5)
		"guanteletes":
			shape.call([28, 68, 72, 68, 78, 92, 22, 92])
			shape.call([30, 48, 70, 48, 68, 62, 32, 62])
			shape.call([26, 20, 74, 20, 72, 42, 28, 42])
			for x in [32, 44, 56, 68]:
				dot.call(x, 20, 5.5)
			shape.call([14, 34, 26, 30, 26, 52, 16, 48])
		"alabarda":
			line.call([46, 94, 46, 26], w * 1.1)
			shape.call([46, 4, 56, 26, 36, 26])
			shape.call([48, 28, 84, 20, 90, 44, 80, 62, 48, 48])
			shape.call([44, 34, 20, 38, 44, 46])
		"baculo":
			line.call([50, 94, 50, 52], w * 1.2)
			ring.call(50, 36, 16, 0.3, PI - 0.3)
			shape.call([52, 6, 66, 24, 62, 38, 50, 42, 38, 38, 34, 24, 44, 30, 44, 18])
		"sable":
			shape.call([86, 12, 76, 46, 52, 68, 32, 74, 26, 64, 46, 56, 66, 38, 76, 18])
			line.call([20, 58, 38, 78])
			line.call([29, 68, 12, 86])
			ring.call(22, 80, 11, 0.8, 3.8, w * 0.65)
		"gancho":
			ring.call(66, 36, 20, -1.41, 2.36, w * 1.2)
			shape.call([52, 18, 72, 8, 70, 26])
			ring.call(43, 59, 7, 0.0, TAU, w * 0.75)
			ring.call(29, 73, 7, 0.0, TAU, w * 0.75)
			line.call([12, 90, 23, 79])
		"llamarada":
			shape.call([10, 50, 44, 22, 78, 14, 62, 32, 36, 42])
			shape.call([10, 50, 56, 40, 92, 50, 56, 60])
			shape.call([10, 50, 36, 58, 62, 68, 78, 86, 44, 78])
		"escarcha":
			for i in 3:
				var a := PI * i / 3.0
				var p := Vector2(cos(a), sin(a))
				line.call([50 - p.x * 42, 50 - p.y * 42, 50 + p.x * 42, 50 + p.y * 42], w * 0.85)
			for i in 6:
				var a := TAU * i / 6.0
				var bx := 50 + cos(a) * 24
				var by := 50 + sin(a) * 24
				line.call([50 + cos(a - 0.42) * 36, 50 + sin(a - 0.42) * 36, bx, by, 50 + cos(a + 0.42) * 36, 50 + sin(a + 0.42) * 36], w * 0.75)
		"cuervos":
			for i in 3:
				var a := TAU * i / 3.0 - PI / 2.0
				var c := Vector2(50, 50) + Vector2(cos(a), sin(a)) * 27.0
				var f := Vector2(-sin(a), cos(a))
				var u := Vector2(cos(a), sin(a))
				var b := c + f * 13.0
				var rs := c + f * 2.0 + u * 5.0
				var rw := c - f * 10.0 + u * 14.0
				var t := c - f * 4.0
				var lw := c - f * 10.0 - u * 14.0
				var ls := c + f * 2.0 - u * 5.0
				shape.call([b.x, b.y, rs.x, rs.y, rw.x, rw.y, t.x, t.y, lw.x, lw.y, ls.x, ls.y])
		"salto":
			line.call([10, 86, 90, 86], w * 1.1)
			ring.call(46, 56, 34, PI - 0.35, TAU)
			shape.call([80, 78, 68, 56, 92, 56])
		"rayo":
			dot.call(16, 78, 8)
			dot.call(48, 24, 8)
			dot.call(84, 72, 8)
			line.call([16, 78, 24, 48, 36, 54, 48, 24])
			line.call([48, 24, 60, 52, 72, 44, 84, 72])
		"sed":
			ring.call(50, 64, 26, -0.45, PI + 0.45, w * 0.95)
			line.call([26, 54, 50, 10, 74, 54], w * 0.95)
			shape.call([50, 44, 60, 60, 50, 54, 40, 60])
			dot.call(50, 66, 11)
		"juicio":
			dot.call(50, 50, 18)
			for i in 8:
				var a := TAU * i / 8.0
				var p := Vector2(cos(a), sin(a))
				var t := Vector2(-p.y, p.x)
				var tip := Vector2(50, 50) + p * 46.0
				var b1 := Vector2(50, 50) + p * 23.0 + t * 7.0
				var b2 := Vector2(50, 50) + p * 23.0 - t * 7.0
				shape.call([tip.x, tip.y, b1.x, b1.y, b2.x, b2.y])
		"piel":
			line.call([50, 10, 84, 22, 80, 60, 50, 90, 20, 60, 16, 22, 50, 10])
			dot.call(32, 32, 5.5)
			dot.call(68, 32, 5.5)
			dot.call(34, 58, 5.5)
			dot.call(66, 58, 5.5)
			dot.call(50, 76, 5.5)
		"furor":
			shape.call([12, 44, 36, 22, 58, 10, 40, 30])
			shape.call([22, 70, 50, 42, 78, 22, 56, 52])
			shape.call([44, 88, 66, 62, 90, 44, 70, 72])
		"cosecha":
			line.call([18, 88, 34, 64], w * 1.4)
			shape.call([32, 68, 68, 66, 84, 42, 70, 14, 34, 12, 18, 26, 42, 22, 62, 30, 68, 44, 56, 56, 36, 58])
		"vampiro":
			line.call([14, 24, 50, 18, 86, 24], w * 1.1)
			shape.call([20, 24, 42, 22, 28, 86])
			shape.call([58, 22, 80, 24, 72, 86])
			shape.call([44, 20, 56, 20, 54, 34, 46, 34])
		"brazo":
			dot.call(14, 50, 9)
			line.call([14, 84, 14, 50, 74, 50], w * 1.4)
			shape.call([94, 50, 66, 28, 66, 72])
		"remachador":
			line.call([28, 34, 72, 34], w * 1.4)
			shape.call([44, 36, 56, 36, 50, 92])
			line.call([50, 6, 50, 22], w * 0.9)
			line.call([24, 12, 36, 24], w * 0.9)
			line.call([76, 12, 64, 24], w * 0.9)
		"primera":
			ring.call(50, 64, 26, -0.45, PI + 0.45, w * 0.95)
			line.call([26, 54, 50, 10, 74, 54], w * 0.95)
			line.call([42, 50, 50, 42, 50, 76], w * 0.9)
			line.call([40, 76, 60, 76], w * 0.8)
		"verdugo":
			line.call([20, 12, 62, 62], w * 1.1)
			shape.call([44, 22, 84, 34, 82, 66, 56, 74, 58, 50, 42, 36])
			line.call([68, 8, 68, 22], w * 0.7)
			line.call([82, 12, 82, 26], w * 0.7)
			line.call([30, 86, 90, 86], w * 1.4)
		"critico":
			ring.call(50, 50, 34)
			line.call([50, 4, 50, 26])
			line.call([50, 74, 50, 96])
			line.call([4, 50, 26, 50])
			line.call([74, 50, 96, 50])
			dot.call(50, 50, 9)
		"filo_fuego", "brasa_filo":
			shape.call([34, 8, 48, 30, 48, 68, 20, 68, 20, 30])
			line.call([14, 68, 54, 68])
			line.call([34, 68, 34, 92])
			shape.call([68, 14, 84, 38, 82, 58, 68, 66, 54, 56, 56, 36, 64, 44])
		"veneno", "filo_veneno":
			shape.call([44, 18, 66, 56, 44, 46, 22, 56])
			dot.call(44, 66, 23)
			ring.call(76, 38, 10, 0.0, TAU, w * 0.8)
			ring.call(68, 16, 7, 0.0, TAU, w * 0.7)
			ring.call(84, 64, 6, 0.0, TAU, w * 0.7)
		"hielo", "filo_hielo":
			shape.call([34, 8, 46, 28, 46, 68, 22, 68, 22, 28])
			line.call([14, 68, 54, 68])
			line.call([34, 68, 34, 92])
			shape.call([72, 14, 88, 36, 72, 58, 56, 36])
			shape.call([76, 62, 88, 76, 76, 90, 64, 76])
		"adrenalina":
			ring.call(32, 34, 18, PI - 0.3, TAU + 0.1, w * 0.9)
			ring.call(68, 34, 18, PI - 0.1, TAU + 0.3, w * 0.9)
			line.call([15, 40, 50, 88, 85, 40], w * 0.9)
			shape.call([56, 26, 36, 52, 50, 52, 42, 74, 66, 44, 52, 44])
		"vidrio":
			shape.call([50, 6, 16, 46, 40, 52, 56, 32])
			shape.call([64, 38, 84, 52, 50, 94, 24, 62, 46, 60])
			shape.call([78, 16, 90, 12, 84, 28])
			shape.call([10, 74, 22, 80, 14, 90])
		"titan":
			dot.call(50, 20, 12)
			shape.call([10, 36, 36, 32, 50, 40, 64, 32, 90, 36, 84, 64, 68, 66, 64, 92, 36, 92, 32, 66, 16, 64])
		"raices":
			line.call([50, 10, 50, 42], w * 1.6)
			line.call([46, 38, 28, 56, 12, 88], w * 1.1)
			line.call([28, 56, 34, 84], w * 0.7)
			line.call([50, 40, 48, 68, 54, 92])
			line.call([54, 38, 72, 56, 88, 88], w * 1.1)
			line.call([72, 56, 66, 84], w * 0.7)
		"guardian":
			var halo := []
			for i in 25:
				var a := TAU * i / 24.0
				halo.append(50.0 + cos(a) * 28.0)
				halo.append(16.0 + sin(a) * 8.0)
			line.call(halo, w * 0.85)
			shape.call([50, 32, 82, 42, 78, 68, 50, 94, 22, 68, 18, 42])
		"voluntad":
			line.call([38, 94, 38, 64])
			line.call([62, 94, 62, 64])
			line.call([26, 64, 24, 28, 34, 18, 68, 18, 76, 28, 74, 64, 26, 64])
			line.call([26, 48, 58, 48, 62, 58])
			line.call([42, 20, 42, 36])
			line.call([58, 20, 58, 36])
		"venganza":
			line.call([10, 50, 30, 26, 50, 22, 70, 26, 90, 50])
			line.call([10, 50, 30, 74, 50, 78, 70, 74, 90, 50])
			ring.call(50, 50, 19, 0.0, TAU, w * 0.75)
			shape.call([58, 10, 36, 50, 50, 50, 40, 90, 66, 46, 52, 46])
		"contra":
			line.call([12, 66, 74, 40])
			shape.call([92, 32, 64, 30, 74, 54])
			line.call([68, 12, 40, 74])
			shape.call([32, 92, 30, 64, 54, 74])
		"desvio_cura":
			line.call([50, 8, 86, 20, 82, 60, 50, 92, 18, 60, 14, 20, 50, 8], w * 0.95)
			line.call([50, 28, 50, 68], w * 1.2)
			line.call([30, 48, 70, 48], w * 1.2)
		"sombra_veloz":
			dot.call(68, 28, 12)
			shape.call([48, 88, 56, 46, 80, 46, 88, 88, 76, 78, 68, 90, 60, 78])
			line.call([12, 30, 46, 30], w * 0.9)
			line.call([6, 52, 44, 52])
			line.call([14, 74, 42, 74], w * 0.9)
		"rastro":
			shape.call([14, 84, 24, 66, 34, 72, 24, 90])
			shape.call([36, 56, 46, 38, 56, 44, 46, 62])
			shape.call([76, 12, 92, 38, 86, 62, 72, 68, 58, 56, 62, 34, 70, 44])
		"descanso":
			ring.call(50, 50, 34, 0.5, 5.2, w * 1.2)
			shape.call([84, 30, 56, 34, 64, 6])
		"alquimia_negra":
			line.call([36, 10, 64, 10])
			line.call([42, 12, 42, 34])
			line.call([58, 12, 58, 34])
			line.call([42, 34, 14, 86, 86, 86, 58, 34])
			shape.call([28, 62, 72, 62, 82, 84, 18, 84])
		"trago":
			line.call([22, 24, 22, 88, 68, 88, 68, 24])
			ring.call(68, 56, 18, -PI / 2.0, PI / 2.0)
			dot.call(32, 22, 10)
			dot.call(46, 18, 11)
			dot.call(58, 22, 10)
			shape.call([24, 54, 66, 54, 66, 86, 24, 86])
		"concentracion":
			line.call([10, 50, 30, 26, 50, 22, 70, 26, 90, 50])
			line.call([10, 50, 30, 74, 50, 78, 70, 74, 90, 50])
			ring.call(50, 50, 19, 0.0, TAU, w * 0.7)
			dot.call(50, 50, 9)
		"eco":
			dot.call(16, 50, 8)
			ring.call(18, 50, 24, -0.65, 0.65, w * 0.9)
			ring.call(18, 50, 46, -0.65, 0.65, w * 0.9)
			ring.call(18, 50, 68, -0.65, 0.65, w * 0.9)
		"replica":
			ring.call(50, 50, 40, 0.35, PI - 0.35)
			ring.call(50, 50, 40, PI + 0.35, TAU - 0.35)
			ring.call(50, 50, 22, -PI / 2.0 + 0.4, PI / 2.0 - 0.4)
			ring.call(50, 50, 22, PI / 2.0 + 0.4, 1.5 * PI - 0.4)
		"saetas":
			line.call([42, 86, 20, 30], w * 0.9)
			shape.call([14, 14, 34, 28, 12, 38])
			line.call([50, 90, 50, 22], w * 0.9)
			shape.call([50, 6, 62, 26, 38, 26])
			line.call([58, 86, 80, 30], w * 0.9)
			shape.call([86, 14, 88, 38, 66, 28])
		"carga_doble":
			shape.call([50, 50, 14, 14, 14, 34, 32, 50, 14, 66, 14, 86])
			shape.call([90, 50, 54, 14, 54, 34, 72, 50, 54, 66, 54, 86])
		"remate_fuego":
			line.call([16, 30, 84, 92], w * 1.2)
			line.call([84, 30, 16, 92], w * 1.2)
			shape.call([50, 4, 66, 26, 60, 44, 50, 48, 40, 44, 34, 26, 44, 32, 44, 18])
		"grito_vital":
			shape.call([10, 40, 28, 40, 50, 18, 50, 82, 28, 60, 10, 60])
			line.call([74, 32, 74, 68], w * 1.2)
			line.call([56, 50, 92, 50], w * 1.2)
		"lluvia":
			line.call([12, 12, 34, 34], w * 0.9)
			dot.call(36, 36, 9)
			line.call([52, 8, 76, 32], w * 0.9)
			dot.call(78, 34, 9)
			line.call([30, 52, 60, 82])
			dot.call(64, 84, 10)
		"manto_volatil":
			shape.call([46, 22, 22, 30, 26, 62, 46, 82])
			shape.call([54, 22, 78, 30, 74, 62, 54, 82])
			line.call([10, 12, 24, 24], w * 0.9)
			line.call([90, 12, 76, 24], w * 0.9)
			line.call([8, 52, 20, 52], w * 0.9)
			line.call([92, 52, 80, 52], w * 0.9)
			line.call([14, 84, 28, 72], w * 0.9)
			line.call([86, 84, 72, 72], w * 0.9)
		"relevo":
			line.call([28, 72, 72, 28], w * 0.95)
			line.call([30, 56, 44, 70], w * 0.7)
			line.call([72, 72, 28, 28], w * 0.95)
			line.call([70, 56, 56, 70], w * 0.7)
			ring.call(50, 50, 41, PI + 0.5, TAU - 0.5, w * 0.8)
			shape.call([90, 38, 74, 30, 88, 18])
			ring.call(50, 50, 41, 0.5, PI - 0.5, w * 0.8)
			shape.call([10, 62, 26, 70, 12, 82])
		"matagigantes":
			ring.call(40, 60, 26)
			line.call([22, 42, 14, 26])
			line.call([58, 42, 66, 26])
			line.call([92, 12, 48, 54])
			shape.call([36, 64, 44, 42, 58, 56])
		"botin":
			shape.call([26, 28, 44, 28, 38, 40, 56, 52, 58, 82, 40, 90, 18, 82, 16, 54, 32, 40])
			dot.call(78, 80, 11)
			dot.call(80, 54, 10)
			dot.call(68, 30, 9)
		"suerte":
			dot.call(34, 34, 15)
			dot.call(66, 34, 15)
			dot.call(34, 62, 15)
			dot.call(66, 62, 15)
			dot.call(50, 48, 8)
			line.call([50, 54, 48, 78, 36, 92], w * 1.1)
		"chispa", "filo_rayo":
			shape.call([50, 6, 60, 40, 94, 50, 60, 60, 50, 94, 40, 60, 6, 50, 40, 40])
			dot.call(22, 22, 5)
			dot.call(78, 78, 5)
		"herencia":
			line.call([22, 16, 78, 16], w * 1.1)
			line.call([22, 28, 78, 28], w * 1.1)
			dot.call(22, 22, 6)
			dot.call(78, 22, 6)
			line.call([28, 28, 28, 74], w * 0.9)
			line.call([72, 28, 72, 74], w * 0.9)
			line.call([38, 44, 62, 44], w * 0.75)
			line.call([38, 58, 56, 58], w * 0.75)
			line.call([22, 74, 78, 74], w * 1.1)
			line.call([22, 86, 78, 86], w * 1.1)
			dot.call(22, 80, 6)
			dot.call(78, 80, 6)
		"bolsa":
			line.call([34, 16, 44, 32, 56, 32, 66, 16], w * 0.9)
			line.call([42, 32, 20, 54, 20, 82, 50, 90, 80, 82, 80, 54, 58, 32])
			line.call([36, 32, 64, 32])
			dot.call(50, 62, 11)
		"copa":
			shape.call([24, 14, 76, 14, 70, 48, 50, 58, 30, 48])
			ring.call(26, 30, 12, PI * 0.5, PI * 1.5, w * 0.9)
			ring.call(74, 30, 12, -PI * 0.5, PI * 0.5, w * 0.9)
			line.call([50, 54, 50, 84], w * 1.3)
			shape.call([28, 80, 72, 80, 78, 92, 22, 92])
		"pacto":
			ring.call(50, 46, 32)
			shape.call([50, 24, 62, 48, 50, 40, 38, 48])
			dot.call(50, 54, 13)
			shape.call([32, 72, 46, 74, 38, 94, 24, 88])
			shape.call([54, 74, 68, 72, 76, 88, 62, 94])
		"estrella":
			var pts := []
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				var r := 44.0 if i % 2 == 0 else 18.0
				pts.append(50.0 + cos(a) * r)
				pts.append(52.0 + sin(a) * r)
			shape.call(pts)
		"cofre":
			shape.call([14, 42, 22, 20, 78, 20, 86, 42])
			line.call([16, 50, 16, 86, 84, 86, 84, 50, 16, 50])
			line.call([32, 50, 32, 86], w * 0.8)
			line.call([68, 50, 68, 86], w * 0.8)
			shape.call([42, 36, 58, 36, 58, 60, 42, 60])
		_:
			dot.call(50, 50, 24)
