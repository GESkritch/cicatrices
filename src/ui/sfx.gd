## Sonidos generados por el propio juego (sin archivos).
extends Node

const Settings = preload("res://src/core/settings.gd")
const RATE := 22050

var streams := {}
var players: Array = []
var turn := 0
var relay: Callable


func _ready() -> void:
	# nombre: [duración, tono inicial, tono final, ruido 0-1, volumen]
	var specs := {"golpe": [0.16, 160.0, 50.0, 0.5, 0.8], "tajo": [0.14, 600.0, 200.0, 0.95, 0.25],
		"bloqueo": [0.18, 520.0, 480.0, 0.25, 0.5], "desvio": [0.35, 1400.0, 1380.0, 0.05, 0.45],
		"muerte": [0.7, 220.0, 40.0, 0.25, 0.7], "golpazo": [0.45, 90.0, 30.0, 0.6, 1.0],
		"aviso": [0.3, 300.0, 700.0, 0.0, 0.35]}
	for name in specs:
		streams[name] = _make(specs[name])
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = Settings.db("vol_efectos", -8.0)
		add_child(p)
		players.append(p)


func _make(s: Array) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var count := int(RATE * float(s[0]))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	var noise := 0.0
	for i in count:
		var k := float(i) / count
		phase += TAU * lerpf(s[1], s[2], k) / RATE
		noise = lerpf(noise, r.randf_range(-1.0, 1.0), 0.55)
		var v: float = lerpf(sin(phase), noise, s[3]) * pow(1.0 - k, 2.0) * float(s[4])
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


func play(name: String) -> void:
	if relay.is_valid():
		relay.call("sonido", [name])
	play_local(name)


func play_local(name: String) -> void:
	if players.is_empty() or not streams.has(name):
		return
	turn = (turn + 1) % players.size()
	players[turn].stream = streams[name]
	players[turn].play()
