## Detalles de aspecto que comparten el mundo, los personajes y la pantalla. Solo dibujan.
extends RefCounted

const Settings = preload("res://src/core/settings.gd")

static var _outline: StandardMaterial3D
static var _shadow: QuadMesh
static var _ring: QuadMesh
static var _shade: QuadMesh
static var _flame: QuadMesh
static var _halo: QuadMesh


## Contorno oscuro fino, para que los personajes no se confundan con el suelo.
static func outline(node: Node3D) -> void:
	if Settings.get_value("calidad") != "alta":  # en equipos flojos, cada dibujo cuenta
		return
	if not _outline:
		_outline = StandardMaterial3D.new()
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.albedo_color = Color(0.06, 0.03, 0.05)
		_outline.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline.grow = true
		_outline.grow_amount = 0.022
	for found in node.find_children("*", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		if not mi.mesh:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat == null or mat.next_pass != null or (mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
				continue
			mat.next_pass = _outline


## Textura redonda: opaca en el centro y transparente en el borde.
static func _round(color: Color, solid := 0.0) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([solid, 1.0])
	gradient.colors = PackedColorArray([color, Color(color, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


static func _flat(texture: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = texture
	return m


static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Sombra redonda bajo los pies.
static func shadow(parent: Node3D, width := 1.5) -> void:
	if not _shadow:
		_shadow = QuadMesh.new()
		_shadow.orientation = PlaneMesh.FACE_Y
		_shadow.size = Vector2.ONE
		_shadow.material = _flat(_round(Color(0, 0, 0, 0.6), 0.35))
		_shadow.material.render_priority = -1
	_mesh(parent, _shadow, Vector3(0, 0.09, 0)).scale = Vector3(width, 1.0, width)


## Aro tenue bajo un jugador, para encontrarse de un vistazo en medio del lío.
static func ring(parent: Node3D) -> void:
	if not _ring:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.6, 0.78, 0.86, 1.0])
		gradient.colors = PackedColorArray([Color(1, 0.85, 0.45, 0), Color(1, 0.85, 0.45, 0.55), Color(1, 0.85, 0.45, 0.4), Color(1, 0.85, 0.45, 0)])
		var texture := _round(Color.WHITE)
		texture.gradient = gradient
		_ring = QuadMesh.new()
		_ring.orientation = PlaneMesh.FACE_Y
		_ring.size = Vector2.ONE * 2.0
		_ring.material = _flat(texture)
	_mesh(parent, _ring, Vector3(0, 0.1, 0))


## Oscurece el suelo junto a los muros de una sala.
static func edges(parent: Node3D, at: Vector3, size: float) -> MeshInstance3D:
	if not _shade:
		var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var edge := mini(mini(x, 127 - x), mini(y, 127 - y)) / 127.0 * size
				var near := clampf(1.0 - edge / 3.2, 0.0, 1.0)
				image.set_pixel(x, y, Color(0.03, 0.02, 0.06, near * near * 0.7))
		_shade = QuadMesh.new()
		_shade.orientation = PlaneMesh.FACE_Y
		_shade.size = Vector2.ONE * size
		_shade.material = _flat(ImageTexture.create_from_image(image))
		_shade.material.render_priority = -2
	return _mesh(parent, _shade, at + Vector3(0, 0.075, 0))


## Llama de una antorcha: un núcleo, su resplandor y chispas que suben.
static func flame(parent: Node3D, at: Vector3, color: Color, seen: float) -> void:
	if not _flame:
		_flame = _glow_quad(Vector2(0.38, 0.6), Color(1.0, 0.85, 0.45, 1.0), 0.25)
		_halo = _glow_quad(Vector2(2.2, 2.2), Color(1.0, 0.5, 0.15, 0.28), 0.0)
	var core := _mesh(parent, _flame, at)
	var halo := _mesh(parent, _halo, at)
	var embers := CPUParticles3D.new()
	embers.amount = 7
	embers.lifetime = 0.8
	embers.preprocess = 0.8
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.1
	embers.direction = Vector3.UP
	embers.spread = 20.0
	embers.gravity = Vector3(0, 1.2, 0)
	embers.initial_velocity_min = 0.2
	embers.initial_velocity_max = 0.6
	embers.scale_amount_min = 0.4
	embers.scale_amount_max = 1.0
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.07
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = color.lerp(Color(1.0, 0.55, 0.15), 0.6)
	bit.material = glow
	embers.mesh = bit
	embers.position = at
	parent.add_child(embers)
	for node in [core, halo, embers]:
		node.visibility_range_end = seen


static func _glow_quad(size: Vector2, color: Color, solid: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	var m := _flat(_round(color, solid))
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = m
	return quad


## Bordes de la pantalla un poco oscuros, para llevar la vista al centro.
static func frame() -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.55, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.0, 0.05, 0.6)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.1, 0.5)
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
