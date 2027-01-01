## El portal que se abre al caer el comandante, y los efectos de llegar y de irse. Solo dibujo y luz.
extends Node3D

const Body = preload("res://src/actors/body.gd")

const COLOR := Color(0.55, 0.4, 1.0)
const GLOW := Color(0.45, 0.9, 1.0)
const HEART := 1.45  # altura del centro del aro

var clock := 0.0
var rings: Array = []
var motes: Array = []
var light: OmniLight3D


static func _bright(color: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _torus(parent: Node3D, radius: float, thick: float, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thick
	mesh.outer_radius = radius + thick
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _ready() -> void:
	# Aros de pie, uno dentro de otro, que giran en sentidos contrarios.
	for i in 3:
		var spin := Node3D.new()
		spin.position.y = HEART
		add_child(spin)
		var ring := _torus(spin, 1.3 - i * 0.32, 0.09 - i * 0.02, _bright(COLOR.lerp(GLOW, i * 0.5)))
		ring.rotation.x = PI / 2
		# Cuentas en el aro para que el giro se vea.
		for j in 5 - i:
			var bead := Body.box(spin, Vector3.ONE * (0.2 - i * 0.04), Vector3.ZERO, _bright(GLOW))
			var turn := TAU * j / (5 - i)
			bead.position = Vector3(cos(turn), sin(turn), 0) * (1.3 - i * 0.32)
		rings.append(spin)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.22
	disc.bottom_radius = 1.22
	disc.height = 0.04
	var veil := MeshInstance3D.new()
	veil.mesh = disc
	veil.material_override = _bright(COLOR, 0.42)
	veil.position.y = HEART
	veil.rotation.x = PI / 2
	add_child(veil)
	_torus(self, 1.7, 0.06, _bright(COLOR)).position.y = 0.1
	for i in 16:
		var mote := Body.box(self, Vector3.ONE * 0.09, Vector3.ZERO, _bright(GLOW))
		motes.append(mote)
	light = OmniLight3D.new()
	light.position = Vector3(0, HEART, 0.6)
	light.light_color = COLOR
	light.light_energy = 2.4
	light.omni_range = 9.0
	add_child(light)
	scale = Vector3.ONE * 0.02
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst(get_parent(), position)


func _process(delta: float) -> void:
	clock += delta
	for i in rings.size():
		rings[i].rotation.z = clock * (0.7 + i * 0.6) * (1.0 if i % 2 == 0 else -1.0)
	for i in motes.size():
		# Motas que suben en espiral hacia el centro.
		var k := fmod(clock * 0.45 + i / float(motes.size()), 1.0)
		var turn := clock * 1.6 + i * 2.4
		var reach := 1.7 * (1.0 - k)
		motes[i].position = Vector3(cos(turn) * reach, 0.1 + k * 2.2, sin(turn) * reach * 0.6)
		motes[i].scale = Vector3.ONE * (1.0 - k * 0.7)
	light.light_energy = 1.6 + 0.25 * sin(clock * 3.0)


## Dos ondas de luz que se abren desde un punto: al llegar a un sitio o al aparecer algo.
static func burst(world: Node, at: Vector3, color := COLOR) -> void:
	for i in 2:
		var holder := Node3D.new()
		var material := _bright(color if i == 0 else GLOW, 0.9)
		world.add_child(holder)
		holder.position = at + Vector3(0, 0.15 + i * 0.5, 0)
		holder.scale = Vector3.ONE * 0.2
		_torus(holder, 1.0, 0.07, material)
		var tween := holder.create_tween().set_parallel()
		tween.tween_property(holder, "scale", Vector3.ONE * (3.4 - i), 0.7).set_delay(i * 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(material, "albedo_color:a", 0.0, 0.7).set_delay(i * 0.12)
		tween.chain().tween_callback(holder.queue_free)


## Cruzar: el aro se hincha y la pantalla se apaga en violeta oscuro (sin destellos que cieguen).
func swallow() -> void:
	create_tween().tween_property(self, "scale", Vector3.ONE * 1.35, 1.2).set_trans(Tween.TRANS_SINE)
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var glow := ColorRect.new()
	glow.color = Color(0.09, 0.05, 0.18, 0.0)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(glow)
	create_tween().tween_property(glow, "color:a", 1.0, 1.0).set_delay(0.45).set_trans(Tween.TRANS_SINE)
