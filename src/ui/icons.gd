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
		_:
			dot.call(50, 50, 24)
