extends Node3D

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")

var spawn_points: Array[Vector3] = []
var team_spawns: Array = [[], []]
var pickup_points: Array[Vector3] = []

func build() -> void:
	_environment()
	_ground()
	_square()
	_place_church()
	_place_market()
	_place_houses()
	_props()
	_wires()
	_boundary()
	_signs()
	_spawns()


func _environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.34, 0.36)
	sky_mat.sky_horizon_color = Color(0.76, 0.73, 0.66)
	sky_mat.ground_bottom_color = Color(0.22, 0.21, 0.19)
	sky_mat.ground_horizon_color = Color(0.62, 0.59, 0.52)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.6, 0.55)
	environment.ambient_light_energy = 0.72
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.7, 0.68, 0.62)
	environment.fog_density = 0.0007
	environment.fog_sky_affect = 0.08
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.42
	environment.adjustment_contrast = 1.08
	environment.adjustment_brightness = 1.06
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 36, 0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.05
	sun.shadow_enabled = Settings.graphics_quality > 0
	if Settings.graphics_quality <= 0:
		sun.shadow_enabled = false
	sun.shadow_opacity = 0.78
	sun.directional_shadow_max_distance = 64.0
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -150, 0)
	fill.light_color = Color(0.55, 0.58, 0.64)
	fill.light_energy = 0.22
	fill.shadow_enabled = false
	add_child(fill)


func _ground() -> void:
	_collider(Vector3(0, -0.5, 0), Vector3(110, 1, 110))
	_plane(Vector3(0, 0.0, 0), Vector2(110, 110), "res://assets/textures/sidewalk.png", Color(0.78, 0.74, 0.66), 14.0)
	_plane(Vector3(0, 0.025, 0), Vector2(10.5, 78), "res://assets/textures/asphalt.png", Color(0.62, 0.6, 0.56), 8.0)
	_plane(Vector3(0, 0.025, 0), Vector2(78, 10.5), "res://assets/textures/asphalt.png", Color(0.62, 0.6, 0.56), 8.0)
	_road_paint()
	# Raised curbs so the street reads as a street.
	_curb(Vector3(5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(-5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(0, 0.08, 5.5), Vector3(78, 0.16, 0.28))
	_curb(Vector3(0, 0.08, -5.5), Vector3(78, 0.16, 0.28))


func _plane(at: Vector3, size: Vector2, tex: String, color: Color, uv: float) -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mesh.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("albedo_tex", load(tex))
	mat.set_shader_parameter("use_texture", 1.0)
	mat.set_shader_parameter("uv_scale", uv)
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)


func _road_paint() -> void:
	for z in range(-34, 35, 4):
		if abs(z) < 6:
			continue
		_paint(Vector3(0, 0.04, float(z)), Vector3(0.16, 0.02, 1.6))
	for x in range(-34, 35, 4):
		if abs(x) < 6:
			continue
		_paint(Vector3(float(x), 0.04, 0), Vector3(1.6, 0.02, 0.16))
	for i in 6:
		var offset := -2.5 + float(i)
		_paint(Vector3(offset, 0.041, 7.4), Vector3(0.42, 0.02, 2.4))
		_paint(Vector3(offset, 0.041, -7.4), Vector3(0.42, 0.02, 2.4))
		_paint(Vector3(7.4, 0.041, offset), Vector3(2.4, 0.02, 0.42))
		_paint(Vector3(-7.4, 0.041, offset), Vector3(2.4, 0.02, 0.42))


func _paint(at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.82, 0.7)
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)


func _control_ring() -> void:
	var mesh := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 7.15
	torus.outer_radius = 7.55
	torus.rings = 24
	torus.ring_segments = 8
	mesh.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.72, 0.18, 0.14)
	mesh.material_override = mat
	mesh.position = Vector3(0, 0.06, 0)
	add_child(mesh)


func _curb(at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = FigureBuilder.material_for("Wall")
	mesh.position = at
	add_child(mesh)
	_collider(at, size)


func _square() -> void:
	_model("res://assets/models/fountain.glb", Vector3(0, 0, 0), 0.0)
	_collider(Vector3(0, 0.5, 0), Vector3(5.0, 1.0, 5.0))
	_label(Vector3(0, 3.4, 0), "THE TOWN SQUARE\nHOLD THIS GROUND", 26)
	_control_ring()
	pickup_points.append(Vector3(6.2, 0.4, 6.2))
	for p in [Vector3(4.2, 0, 3.2), Vector3(-4.2, 0, -3.2), Vector3(3.4, 0, -4.4), Vector3(-3.6, 0, 4.0)]:
		_model("res://assets/models/bench.glb", p, 0.0)


func _place_church() -> void:
	_model("res://assets/models/church.glb", Vector3(0, 0, -32), 0.0)
	_collider(Vector3(0, 4.4, -31.6), Vector3(11.8, 8.8, 10.6))
	_collider(Vector3(0, 8.0, -36.4), Vector3(3.6, 16.0, 3.6))
	_label(Vector3(0, 6.2, -25.4), "FIRST CHURCH OF\nPLEASE STAND BY", 24)
	pickup_points.append(Vector3(-7, 0.4, -22))


func _place_market() -> void:
	_model("res://assets/models/market.glb", Vector3(-28, 0, 2), 90.0)
	_collider(Vector3(-32.8, 2.7, 2), Vector3(0.45, 5.4, 9.6))
	_collider(Vector3(-28, 2.7, 9.6), Vector3(9.6, 5.4, 0.45))
	_collider(Vector3(-28, 2.7, -5.6), Vector3(9.6, 5.4, 0.45))
	_collider(Vector3(-23.2, 2.7, -0.6), Vector3(0.45, 5.4, 3.4))
	_collider(Vector3(-23.2, 2.7, 4.6), Vector3(0.45, 5.4, 3.4))
	_poster(Vector3(-23.0, 2.6, -1.8), "res://assets/art/ad-milk.jpg", Vector3(0, 90, 0))
	_poster(Vector3(-23.0, 2.6, 5.6), "res://assets/art/ad-boneless.jpg", Vector3(0, 90, 0))
	_label(Vector3(-22.6, 5.6, 2), "PLEASANT MART", 28)
	_awning(Vector3(-22.4, 3.5, 2.0))


func _awning(at: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 0.12, 8.4)
	mesh.mesh = box
	mesh.material_override = FigureBuilder.material_for("Accent")
	mesh.position = at
	mesh.rotation_degrees = Vector3(0, 0, -12)
	add_child(mesh)
	for i in 5:
		var stripe := MeshInstance3D.new()
		var stripe_box := BoxMesh.new()
		stripe_box.size = Vector3(1.55, 0.04, 0.7)
		stripe.mesh = stripe_box
		stripe.material_override = FigureBuilder.material_for("Wall" if i % 2 == 0 else "Accent")
		stripe.position = at + Vector3(0.05, -0.08, -3.2 + float(i) * 1.6)
		add_child(stripe)
	pickup_points.append(Vector3(-25, 0.4, 2))


func _place_houses() -> void:
	var lots := [
		[Vector3(22, 0, -18), 200.0, 0],
		[Vector3(26, 0, 2), 250.0, 1],
		[Vector3(22, 0, 20), 210.0, 2],
		[Vector3(-8, 0, 28), 180.0, 0],
		[Vector3(12, 0, 30), 160.0, 1],
		[Vector3(-24, 0, -22), 20.0, 2],
		[Vector3(-20, 0, 24), 140.0, 0],
		[Vector3(12, 0, -28), 10.0, 1],
		[Vector3(32, 0, -8), 260.0, 2],
		[Vector3(-32, 0, 12), 80.0, 1],
	]
	for lot in lots:
		var at: Vector3 = lot[0]
		var yaw: float = lot[1]
		var variant: int = lot[2]
		_model("res://assets/models/house_%d.glb" % variant, at, yaw)
		_collider(at + Vector3(0, 2.4, 0), Vector3(8.8, 4.8, 7.2))
		_model("res://assets/models/mailbox.glb", at + Vector3(3.4, 0, 5.0), yaw)
		_model("res://assets/models/fence.glb", at + Vector3(-4.8, 0, 4.2), yaw)
	pickup_points.append(Vector3(16, 0.4, 12))
	pickup_points.append(Vector3(-14, 0.4, -12))
	pickup_points.append(Vector3(18, 0.4, -8))
	pickup_points.append(Vector3(-8, 0.4, 16))


func _props() -> void:
	# End lamps sit off the spawn centerline. A pole two meters ahead of spawn
	# fills the death view once the view gun is hidden.
	var lamps := [Vector3(8, 0, 8), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8), Vector3(16, 0, 0), Vector3(-16, 0, -6), Vector3(8, 0, 16), Vector3(-8, 0, -16), Vector3(24, 0, 10), Vector3(-22, 0, -10)]
	for p in lamps:
		_model("res://assets/models/lamp.glb", p, 0.0)
		_collider(p + Vector3(0, 2.2, 0), Vector3(0.32, 4.4, 0.32))
		if Settings.graphics_quality > 0:
			var light := OmniLight3D.new()
			light.position = p + Vector3(0.85, 4.0, 0)
			light.light_color = Color(1.0, 0.94, 0.78)
			light.light_energy = 0.55
			light.omni_range = 7.5
			light.shadow_enabled = false
			add_child(light)
	for p in [Vector3(16, 0, -10), Vector3(-16, 0, 14), Vector3(7, 0, 20), Vector3(-12, 0, -18), Vector3(20, 0, 14), Vector3(-28, 0, -8), Vector3(28, 0, 16)]:
		_model("res://assets/models/tree.glb", p, randf() * 40.0)
		_collider(p + Vector3(0, 1.8, 0), Vector3(0.7, 3.6, 0.7))
	_model("res://assets/models/car.glb", Vector3(7.2, 0, -12), 8.0)
	_collider(Vector3(7.2, 0.7, -12), Vector3(3.8, 1.5, 1.8))
	_model("res://assets/models/car.glb", Vector3(-8.5, 0, 13), -16.0)
	_collider(Vector3(-8.5, 0.7, 13), Vector3(3.8, 1.5, 1.8))
	_model("res://assets/models/car.glb", Vector3(14, 0, 8), 92.0)
	_collider(Vector3(14, 0.7, 8), Vector3(1.8, 1.5, 3.8))
	for z in [-28.0, -14.0, 14.0, 28.0]:
		_model("res://assets/models/pole.glb", Vector3(7.4, 0, z), 0.0)
		_collider(Vector3(7.4, 4.0, z), Vector3(0.3, 8.0, 0.3))
	_bunting(Vector3(-6, 5.4, 6), Vector3(6, 5.4, 6))
	_bunting(Vector3(-6, 5.2, -6), Vector3(6, 5.2, -6))


func _wires() -> void:
	var poles := [Vector3(7.4, 7.6, -28), Vector3(7.4, 7.6, -14), Vector3(7.4, 7.6, 14), Vector3(7.4, 7.6, 28)]
	for i in poles.size() - 1:
		_cable(poles[i], poles[i + 1])


func _cable(a: Vector3, b: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var delta := b - a
	cyl.top_radius = 0.025
	cyl.bottom_radius = 0.025
	cyl.height = delta.length()
	mesh.mesh = cyl
	mesh.material_override = FigureBuilder.material_for("Trim", false)
	add_child(mesh)
	mesh.global_position = (a + b) * 0.5
	if delta.length() > 0.01:
		mesh.look_at(b, Vector3.UP)
		mesh.rotate_object_local(Vector3.RIGHT, PI * 0.5)


func _bunting(a: Vector3, b: Vector3) -> void:
	var steps := 8
	for i in steps:
		var t := float(i) / float(steps - 1)
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * 0.35
		var flag := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.28, 0.38, 0.02)
		flag.mesh = box
		flag.material_override = FigureBuilder.material_for("Accent" if i % 2 == 0 else "Trim")
		flag.position = p
		add_child(flag)


func _boundary() -> void:
	_collider(Vector3(0, 3, -52), Vector3(110, 6, 1.4))
	_collider(Vector3(0, 3, 52), Vector3(110, 6, 1.4))
	_collider(Vector3(-52, 3, 0), Vector3(1.4, 6, 110))
	_collider(Vector3(52, 3, 0), Vector3(1.4, 6, 110))
	# Distant skyline blocks, non-playable backdrop.
	for i in 9:
		var x := -36.0 + i * 9.0
		_skyline(Vector3(x, 0, -48), 6.0 + float(i % 3) * 2.0)
		_skyline(Vector3(x, 0, 48), 5.0 + float((i + 1) % 3) * 2.2)


func _skyline(at: Vector3, height: float) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(6.5, height, 4.0)
	mesh.mesh = box
	mesh.material_override = FigureBuilder.material_for("Wall")
	mesh.position = at + Vector3(0, height * 0.5, 0)
	add_child(mesh)


func _signs() -> void:
	_billboard(Vector3(14, 0, -6), "NEIGHBORHOOD WATCH\nMEETING TONIGHT\nEYES ONLY")
	_billboard(Vector3(-12, 0, 16), "DIVORCE COURT\nFOR DOGS\nTUESDAYS")
	_billboard(Vector3(18, 0, 12), "FORTUNE TELLER\nMINOR INCONVENIENCES\nONLY")
	_billboard(Vector3(-4, 0, -16), "RESPAWN CO.\nYOUR PREVIOUS BODY\nSOLD SEPARATELY")
	_label(Vector3(-22.4, 6.4, 8.4), "WE'RE LEGALLY NOT A HOSPITAL", 18)


func _spawns() -> void:
	team_spawns = [
		[Vector3(-3, 0.2, 18), Vector3(0, 0.2, 20), Vector3(3, 0.2, 18), Vector3(-6, 0.2, 16), Vector3(6, 0.2, 16), Vector3(0, 0.2, 14)],
		[Vector3(-3, 0.2, -18), Vector3(0, 0.2, -20), Vector3(3, 0.2, -18), Vector3(-6, 0.2, -16), Vector3(6, 0.2, -16), Vector3(0, 0.2, -14)],
	]
	spawn_points = [
		Vector3(0, 0.2, 18),
		Vector3(0, 0.2, -18),
		Vector3(16, 0.2, 0),
		Vector3(-16, 0.2, 8),
		Vector3(16, 0.2, 10),
		Vector3(-14, 0.2, -12),
	]


func _model(path: String, at: Vector3, yaw: float) -> Node3D:
	var node := FigureBuilder.instance_model(path)
	node.position = at
	node.rotation_degrees.y = yaw
	add_child(node)
	return node


func _collider(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _billboard(at: Vector3, text: String) -> void:
	_collider(at + Vector3(0, 1.3, 0), Vector3(0.16, 2.6, 0.16))
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.4, 1.8, 0.12)
	board.mesh = box
	board.material_override = FigureBuilder.material_for("Wood")
	board.position = at + Vector3(0, 2.7, 0)
	add_child(board)
	_label(at + Vector3(0, 2.7, 0.12), text, 16)


func _poster(at: Vector3, path: String, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.2, 2.9)
	mi.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = load(path)
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees = rot
	add_child(mi)


func _label(at: Vector3, text: String, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.modulate = Color(0.08, 0.08, 0.08)
	label.outline_modulate = Color(0.93, 0.9, 0.82)
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	var font: Font = load("res://assets/fonts/BarlowCondensed-Regular.ttf")
	if font:
		label.font = font
	add_child(label)
