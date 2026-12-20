extends Node3D

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")

var spawn_points: Array[Vector3] = []
var pickup_points: Array[Vector3] = []

const PAPER := Color(0.82, 0.8, 0.74)
const INK := Color(0.1, 0.1, 0.1)
const WASH := Color(0.58, 0.56, 0.52)
const RED := Color(0.55, 0.18, 0.16)
const ROOF := Color(0.22, 0.21, 0.2)
const GRASS := Color(0.5, 0.5, 0.46)

func build() -> void:
	_environment()
	_ground()
	_square()
	_church()
	_supermarket()
	_houses()
	_alleys_and_cover()
	_signs()
	_spawns()


func _environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.62, 0.62, 0.6)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.72, 0.7)
	environment.ambient_light_energy = 0.55
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.66, 0.66, 0.64)
	environment.fog_density = 0.012
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.35
	environment.adjustment_contrast = 1.08
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_color = Color(0.95, 0.94, 0.9)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	add_child(sun)


func _ground() -> void:
	_static_box(Vector3(0, -0.5, 0), Vector3(96, 1, 96), GRASS)
	# Cracked main street running through the square.
	_static_box(Vector3(0, 0.02, 0), Vector3(10, 0.06, 70), Color(0.42, 0.41, 0.4), false)
	_static_box(Vector3(0, 0.02, 0), Vector3(70, 0.06, 10), Color(0.42, 0.41, 0.4), false)


func _square() -> void:
	_static_box(Vector3(0, 0.35, 0), Vector3(8, 0.7, 8), WASH)
	_static_cylinder(Vector3(0, 1.3, 0), 1.6, 1.4, Color(0.5, 0.5, 0.48))
	_static_cylinder(Vector3(0, 2.3, 0), 0.35, 1.2, INK)
	# Fountain that is mostly a mouth.
	_label(Vector3(0, 3.2, 0), "THE TOWN SQUARE\nSMILE FOR THE CENSUS", 28)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		_static_box(Vector3(cos(a) * 7.5, 0.45, sin(a) * 7.5), Vector3(1.6, 0.9, 0.5), INK)


func _church() -> void:
	var origin := Vector3(0, 0, -28)
	_static_box(origin + Vector3(0, 4.2, 0), Vector3(12, 8.4, 10), PAPER)
	_roof(origin + Vector3(0, 9.2, 0), Vector3(13.2, 2.4, 11))
	_static_box(origin + Vector3(0, 8.5, -1.5), Vector3(3.2, 9.0, 3.2), WASH)
	_static_box(origin + Vector3(0, 13.6, -1.5), Vector3(0.35, 2.2, 0.35), INK)
	_static_box(origin + Vector3(0, 14.4, -1.5), Vector3(1.4, 0.28, 0.28), INK)
	_label(origin + Vector3(0, 5.4, 5.2), "FIRST CHURCH OF\nPLEASE STAND BY", 26)
	# Side annex, slightly impossible.
	_static_box(origin + Vector3(8.5, 2.4, 2.0), Vector3(5, 4.8, 6), Color(0.7, 0.68, 0.64), true, Vector3(0, 12, 0))
	pickup_points.append(origin + Vector3(-4, 1.0, 8))


func _supermarket() -> void:
	var origin := Vector3(-26, 0, 2)
	_static_box(origin + Vector3(0, 2.6, 0), Vector3(16, 5.2, 12), Color(0.74, 0.73, 0.7))
	_static_box(origin + Vector3(0, 5.5, 0), Vector3(16.6, 0.5, 12.6), ROOF)
	_label(origin + Vector3(8.2, 4.4, 0), "PLEASANT MART", 32)
	_poster(origin + Vector3(8.15, 2.4, -2.4), "res://assets/art/ad-milk.jpg", Vector3(0, 90, 0))
	_poster(origin + Vector3(8.15, 2.4, 2.6), "res://assets/art/ad-boneless.jpg", Vector3(0, 90, 0))
	# Interior aisle cover, entered from the square side.
	_static_box(origin + Vector3(-2, 1.1, -2), Vector3(6, 2.2, 1.1), WASH)
	_static_box(origin + Vector3(1.5, 1.1, 2.2), Vector3(5, 2.2, 1.1), WASH)
	pickup_points.append(origin + Vector3(4, 1.0, 0))


func _houses() -> void:
	var lots := [
		Vector3(22, 0, -16), Vector3(24, 0, 2), Vector3(21, 0, 18),
		Vector3(-8, 0, 24), Vector3(10, 0, 26), Vector3(-22, 0, -20),
		Vector3(-20, 0, 20), Vector3(8, 0, -22)
	]
	var i := 0
	for lot in lots:
		_house(lot, 8.0 + float(i % 3), 7.0 + float((i + 1) % 3), float((i % 5) - 2) * 4.0)
		i += 1
	pickup_points.append(Vector3(16, 1.0, 10))
	pickup_points.append(Vector3(-12, 1.0, -10))


func _house(origin: Vector3, w: float, d: float, yaw_deg: float) -> void:
	var root := Node3D.new()
	root.position = origin
	root.rotation_degrees.y = yaw_deg
	add_child(root)
	_static_box_on(root, Vector3(0, 2.1, 0), Vector3(w, 4.2, d), PAPER)
	_roof_on(root, Vector3(0, 4.7, 0), Vector3(w + 0.8, 1.8, d + 0.8))
	_static_box_on(root, Vector3(0, 1.1, d * 0.5 + 0.05), Vector3(1.1, 2.2, 0.12), INK)
	_static_box_on(root, Vector3(-w * 0.28, 2.5, d * 0.5 + 0.04), Vector3(1.1, 1.0, 0.08), Color(0.2, 0.2, 0.2))
	_static_box_on(root, Vector3(w * 0.28, 2.5, d * 0.5 + 0.04), Vector3(1.1, 1.0, 0.08), Color(0.2, 0.2, 0.2))
	# A chimney that leans the wrong way.
	_static_box_on(root, Vector3(w * 0.28, 5.6, -d * 0.15), Vector3(0.7, 2.0, 0.7), ROOF, true, Vector3(0, 0, 8))


func _alleys_and_cover() -> void:
	# Fence runs and parked shapes that break sightlines without sealing flanks.
	for z in [-12.0, 12.0]:
		_static_box(Vector3(12, 0.7, z), Vector3(0.25, 1.4, 8), INK)
	for x in [-10.0, 14.0]:
		_static_box(Vector3(x, 0.55, -8), Vector3(2.4, 1.1, 1.1), Color(0.25, 0.25, 0.25))
	_static_box(Vector3(-6, 0.7, 12), Vector3(3.2, 1.4, 1.3), Color(0.3, 0.28, 0.27))
	_static_box(Vector3(6, 0.45, 14), Vector3(1.2, 0.9, 1.2), WASH)
	# Alley walls behind the supermarket.
	_static_box(Vector3(-16, 1.6, 12), Vector3(0.4, 3.2, 10), WASH)
	_static_box(Vector3(-16, 1.6, -12), Vector3(0.4, 3.2, 8), WASH)
	# Crooked lamp posts.
	for p in [Vector3(8, 0, 8), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8)]:
		_static_cylinder(p + Vector3(0, 2.2, 0), 0.08, 4.4, INK)
		_static_box(p + Vector3(0.3, 4.3, 0), Vector3(0.7, 0.15, 0.25), Color(0.85, 0.84, 0.78))
	# Boundary so the neighborhood ends, even if the sky does not.
	_static_box(Vector3(0, 2, -46), Vector3(96, 4, 1.2), Color(0.35, 0.35, 0.34))
	_static_box(Vector3(0, 2, 46), Vector3(96, 4, 1.2), Color(0.35, 0.35, 0.34))
	_static_box(Vector3(-46, 2, 0), Vector3(1.2, 4, 96), Color(0.35, 0.35, 0.34))
	_static_box(Vector3(46, 2, 0), Vector3(1.2, 4, 96), Color(0.35, 0.35, 0.34))


func _signs() -> void:
	_billboard(Vector3(14, 0, -6), "NEIGHBORHOOD WATCH\nMEETING TONIGHT\nEYES ONLY")
	_billboard(Vector3(-12, 0, 16), "DIVORCE COURT\nFOR DOGS\nTUESDAYS")
	_billboard(Vector3(18, 0, 12), "FORTUNE TELLER\nMINOR INCONVENIENCES\nONLY")
	_billboard(Vector3(-4, 0, -16), "RESPAWN CO.\nYOUR PREVIOUS BODY\nSOLD SEPARATELY")
	_label(Vector3(-26, 6.4, 8.2), "WE'RE LEGALLY NOT A HOSPITAL", 22)
	_label(Vector3(0, 2.2, -22.2), "BONELESS TUESDAYS THIS WAY", 20)


func _spawns() -> void:
	spawn_points = [
		Vector3(0, 0.2, 15),
		Vector3(0, 0.2, -15),
		Vector3(15, 0.2, 0),
		Vector3(-14, 0.2, 8),
		Vector3(14, 0.2, 10),
		Vector3(-12, 0.2, -10),
	]


func _billboard(at: Vector3, text: String) -> void:
	_static_cylinder(at + Vector3(0, 1.3, 0), 0.08, 2.6, INK)
	_static_box(at + Vector3(0, 2.7, 0), Vector3(3.4, 1.8, 0.12), Color(0.86, 0.84, 0.78))
	_label(at + Vector3(0, 2.7, 0.1), text, 18)


func _poster(at: Vector3, path: String, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.2, 2.9)
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = load(path)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = rot
	add_child(mi)


func _label(at: Vector3, text: String, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.modulate = Color(0.08, 0.08, 0.08)
	label.outline_modulate = Color(0.9, 0.88, 0.82)
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	var font: Font = load("res://assets/fonts/SpecialElite-Regular.ttf")
	if font:
		label.font = font
	add_child(label)


func _roof(at: Vector3, size: Vector3) -> void:
	_static_box(at, size, ROOF)


func _roof_on(parent: Node3D, at: Vector3, size: Vector3) -> void:
	_static_box_on(parent, at, size, ROOF)


func _static_cylinder(at: Vector3, radius: float, height: float, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	FigureBuilder.mesh_instance(mesh, color, body, Vector3.ZERO)
	add_child(body)


func _static_box(at: Vector3, size: Vector3, color: Color, collide := true, rot := Vector3.ZERO) -> void:
	_static_box_on(self, at, size, color, collide, rot)


func _static_box_on(parent: Node, at: Vector3, size: Vector3, color: Color, collide := true, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 if collide else 0
	body.collision_mask = 0
	body.position = at
	body.rotation_degrees = rot
	if collide:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	FigureBuilder.mesh_instance(mesh, color, body, Vector3.ZERO)
	parent.add_child(body)
