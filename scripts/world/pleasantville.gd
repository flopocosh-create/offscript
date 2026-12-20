extends Node3D

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")

var spawn_points: Array[Vector3] = []
var team_spawns: Array = [[], []]
var pickup_points: Array[Vector3] = []

var _mats: Dictionary = {}
var _outline: ShaderMaterial


func build() -> void:
	_environment()
	_ground()
	_square()
	_place_church()
	_place_market()
	_place_houses()
	_place_shops()
	_props()
	_vegetation()
	_wires()
	_boundary()
	_signs()
	_spawns()


func _environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.38, 0.58, 0.82)
	sky_mat.sky_horizon_color = Color(0.92, 0.8, 0.62)
	sky_mat.ground_bottom_color = Color(0.28, 0.3, 0.24)
	sky_mat.ground_horizon_color = Color(0.72, 0.66, 0.52)
	sky_mat.sun_angle_max = 22.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.7, 0.68, 0.6)
	environment.ambient_light_energy = 0.58
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.78, 0.74, 0.64)
	environment.fog_density = 0.0011
	environment.fog_sky_affect = 0.18
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.92
	environment.adjustment_contrast = 1.1
	environment.adjustment_brightness = 1.04
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color(1.0, 0.93, 0.78)
	sun.light_energy = 1.18
	sun.shadow_enabled = Settings.graphics_quality > 0
	sun.shadow_opacity = 0.72
	sun.directional_shadow_max_distance = 72.0
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-16, -142, 0)
	fill.light_color = Color(0.52, 0.62, 0.78)
	fill.light_energy = 0.28
	fill.shadow_enabled = false
	add_child(fill)

	var bounce := DirectionalLight3D.new()
	bounce.rotation_degrees = Vector3(18, 8, 0)
	bounce.light_color = Color(0.55, 0.48, 0.36)
	bounce.light_energy = 0.12
	bounce.shadow_enabled = false
	add_child(bounce)


func _ground() -> void:
	_collider(Vector3(0, -0.5, 0), Vector3(110, 1, 110))
	_plane(Vector3(0, 0.0, 0), Vector2(110, 110), "res://assets/textures/grass.png", Color(0.42, 0.58, 0.3), 18.0)
	_plane(Vector3(0, 0.012, 0), Vector2(18.5, 86), "res://assets/textures/sidewalk.png", Color(0.78, 0.74, 0.66), 12.0)
	_plane(Vector3(0, 0.012, 0), Vector2(86, 18.5), "res://assets/textures/sidewalk.png", Color(0.78, 0.74, 0.66), 12.0)
	_plane(Vector3(0, 0.028, 0), Vector2(10.4, 78), "res://assets/textures/asphalt.png", Color(0.5, 0.48, 0.46), 8.0)
	_plane(Vector3(0, 0.028, 0), Vector2(78, 10.4), "res://assets/textures/asphalt.png", Color(0.5, 0.48, 0.46), 8.0)
	_road_paint()
	_curb(Vector3(5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(-5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(0, 0.08, 5.5), Vector3(78, 0.16, 0.28))
	_curb(Vector3(0, 0.08, -5.5), Vector3(78, 0.16, 0.28))
	# Yard dirt so houses sit on lots instead of floating on lawn paint.
	for lot in [Vector3(22, 0.01, -18), Vector3(26, 0.01, 2), Vector3(22, 0.01, 20), Vector3(-8, 0.01, 28), Vector3(12, 0.01, 30), Vector3(-24, 0.01, -22), Vector3(-20, 0.01, 24), Vector3(12, 0.01, -28), Vector3(32, 0.01, -8), Vector3(-32, 0.01, 12)]:
		_plane(lot, Vector2(12.5, 11.0), "res://assets/textures/sidewalk.png", Color(0.55, 0.46, 0.34), 4.0)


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
		_paint(Vector3(0, 0.042, float(z)), Vector3(0.16, 0.02, 1.6))
	for x in range(-34, 35, 4):
		if abs(x) < 6:
			continue
		_paint(Vector3(float(x), 0.042, 0), Vector3(1.6, 0.02, 0.16))
	for i in 6:
		var offset := -2.5 + float(i)
		_paint(Vector3(offset, 0.043, 7.4), Vector3(0.42, 0.02, 2.4))
		_paint(Vector3(offset, 0.043, -7.4), Vector3(0.42, 0.02, 2.4))
		_paint(Vector3(7.4, 0.043, offset), Vector3(2.4, 0.02, 0.42))
		_paint(Vector3(-7.4, 0.043, offset), Vector3(2.4, 0.02, 0.42))


func _paint(at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.92, 0.86, 0.7)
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
	mat.albedo_color = Color(0.78, 0.2, 0.16)
	mesh.material_override = mat
	mesh.position = Vector3(0, 0.06, 0)
	add_child(mesh)


func _curb(at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _town_mat("Stone")
	mesh.position = at
	add_child(mesh)
	_collider(at, size)


func _square() -> void:
	_model("res://assets/models/fountain.glb", Vector3(0, 0, 0), 0.0)
	_collider(Vector3(0, 0.5, 0), Vector3(5.0, 1.0, 5.0))
	_label(Vector3(0, 4.2, 0), "THE TOWN SQUARE\nHOLD THIS GROUND", 26)
	_control_ring()
	pickup_points.append(Vector3(6.2, 0.4, 6.2))
	for p in [Vector3(4.2, 0, 3.2), Vector3(-4.2, 0, -3.2), Vector3(3.4, 0, -4.4), Vector3(-3.6, 0, 4.0)]:
		_model("res://assets/models/bench.glb", p, rad_to_deg(atan2(-p.x, -p.z)))
		_collider(p + Vector3(0, 0.4, 0), Vector3(1.8, 0.8, 0.7))
	for p in [Vector3(6.6, 0, 0), Vector3(-6.6, 0, 0), Vector3(0, 0, 6.6), Vector3(0, 0, -6.6)]:
		_model("res://assets/models/planter.glb", p, 0.0 if abs(p.x) > 0.1 else 90.0)
		_collider(p + Vector3(0, 0.3, 0), Vector3(1.3, 0.6, 0.6) if abs(p.x) > 0.1 else Vector3(0.6, 0.6, 1.3))
	_model("res://assets/models/arch.glb", Vector3(0, 0, 11.2), 0.0)
	_model("res://assets/models/arch.glb", Vector3(0, 0, -11.2), 180.0)
	_collider(Vector3(-2.4, 2.3, 11.2), Vector3(0.5, 4.6, 0.5))
	_collider(Vector3(2.4, 2.3, 11.2), Vector3(0.5, 4.6, 0.5))
	_collider(Vector3(-2.4, 2.3, -11.2), Vector3(0.5, 4.6, 0.5))
	_collider(Vector3(2.4, 2.3, -11.2), Vector3(0.5, 4.6, 0.5))


func _place_church() -> void:
	_model("res://assets/models/church.glb", Vector3(0, 0, -32), 0.0)
	_collider(Vector3(0, 4.4, -31.4), Vector3(12.0, 8.8, 10.8))
	_collider(Vector3(0, 8.2, -37.0), Vector3(3.8, 16.4, 3.8))
	_label(Vector3(0, 6.4, -25.2), "FIRST CHURCH OF\nPLEASE STAND BY", 24)
	pickup_points.append(Vector3(-7, 0.4, -22))
	_model("res://assets/models/hedge.glb", Vector3(-7.4, 0, -26.5), 90.0)
	_model("res://assets/models/hedge.glb", Vector3(7.4, 0, -26.5), 90.0)


func _place_market() -> void:
	_model("res://assets/models/market.glb", Vector3(-28, 0, 2), 90.0)
	_collider(Vector3(-32.8, 2.7, 2), Vector3(0.45, 5.4, 9.6))
	_collider(Vector3(-28, 2.7, 9.6), Vector3(9.6, 5.4, 0.45))
	_collider(Vector3(-28, 2.7, -5.6), Vector3(9.6, 5.4, 0.45))
	_collider(Vector3(-23.2, 2.7, -0.6), Vector3(0.45, 5.4, 3.4))
	_collider(Vector3(-23.2, 2.7, 4.6), Vector3(0.45, 5.4, 3.4))
	_poster(Vector3(-23.0, 2.6, -1.8), "res://assets/art/ad-milk.jpg", Vector3(0, 90, 0))
	_poster(Vector3(-23.0, 2.6, 5.6), "res://assets/art/ad-boneless.jpg", Vector3(0, 90, 0))
	_label(Vector3(-22.6, 6.3, 2), "PLEASANT MART", 28)
	_awning(Vector3(-22.4, 3.55, 2.0))
	_model("res://assets/models/crate.glb", Vector3(-24.2, 0, 8.4), 18.0)
	_model("res://assets/models/barrel.glb", Vector3(-24.6, 0, -4.2), 0.0)
	_collider(Vector3(-24.2, 0.4, 8.4), Vector3(0.85, 0.85, 0.85))
	_collider(Vector3(-24.6, 0.5, -4.2), Vector3(0.75, 1.05, 0.75))


func _awning(at: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 0.12, 8.4)
	mesh.mesh = box
	mesh.material_override = _town_mat("Accent")
	mesh.position = at
	mesh.rotation_degrees = Vector3(0, 0, -12)
	add_child(mesh)
	for i in 5:
		var stripe := MeshInstance3D.new()
		var stripe_box := BoxMesh.new()
		stripe_box.size = Vector3(1.55, 0.04, 0.7)
		stripe.mesh = stripe_box
		stripe.material_override = _town_mat("Wall" if i % 2 == 0 else "Accent")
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
		_oriented_collider(at, yaw, Vector3(0, 2.55, 0.2), Vector3(8.6, 5.1, 7.2))
		_oriented_collider(at, yaw, Vector3(0, 1.3, 4.6), Vector3(4.4, 2.6, 2.4))
		if variant == 2:
			_oriented_collider(at, yaw, Vector3(5.3, 1.7, -0.4), Vector3(2.6, 3.4, 4.4))
		var mailbox_at := at + _yaw_offset(yaw, Vector3(3.4, 0, 5.0))
		_model("res://assets/models/mailbox.glb", mailbox_at, yaw)
		_model("res://assets/models/fence.glb", at + _yaw_offset(yaw, Vector3(-4.8, 0, 4.2)), yaw)
		_model("res://assets/models/bush.glb", at + _yaw_offset(yaw, Vector3(-3.6, 0, -3.4)), yaw + 20.0)
		_model("res://assets/models/bush.glb", at + _yaw_offset(yaw, Vector3(3.8, 0, -3.2)), yaw - 12.0)
	pickup_points.append(Vector3(16, 0.4, 12))
	pickup_points.append(Vector3(-14, 0.4, -12))
	pickup_points.append(Vector3(18, 0.4, -8))
	pickup_points.append(Vector3(-8, 0.4, 16))


func _place_shops() -> void:
	_model("res://assets/models/shop.glb", Vector3(28, 0, 16), 250.0)
	_oriented_collider(Vector3(28, 0, 16), 250.0, Vector3(0, 3.3, 0), Vector3(7.6, 6.6, 6.4))
	_label(Vector3(24.2, 6.4, 13.4), "CORNER TEETH\nWHILE YOU WAIT", 18)
	_model("res://assets/models/shop.glb", Vector3(-30, 0, -14), 40.0)
	_oriented_collider(Vector3(-30, 0, -14), 40.0, Vector3(0, 3.3, 0), Vector3(7.6, 6.6, 6.4))
	_label(Vector3(-26.4, 6.4, -11.2), "LOST PROPERTY\nFOR MEMORIES", 18)


func _props() -> void:
	var lamps := [Vector3(8, 0, 8), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8), Vector3(16, 0, 0), Vector3(-16, 0, -6), Vector3(0, 0, 16), Vector3(0, 0, -16), Vector3(24, 0, 10), Vector3(-22, 0, -10)]
	for p in lamps:
		_model("res://assets/models/lamp.glb", p, 0.0)
		_collider(p + Vector3(0, 2.2, 0), Vector3(0.32, 4.4, 0.32))
		if Settings.graphics_quality > 0:
			var light := OmniLight3D.new()
			light.position = p + Vector3(0.95, 4.15, 0)
			light.light_color = Color(1.0, 0.9, 0.68)
			light.light_energy = 0.7
			light.omni_range = 8.0
			light.shadow_enabled = false
			add_child(light)
	_model("res://assets/models/car.glb", Vector3(7.2, 0, -12), 8.0)
	_collider(Vector3(7.2, 0.7, -12), Vector3(3.8, 1.5, 1.8))
	_model("res://assets/models/car.glb", Vector3(-8.5, 0, 13), -16.0)
	_collider(Vector3(-8.5, 0.7, 13), Vector3(3.8, 1.5, 1.8))
	_model("res://assets/models/car.glb", Vector3(14, 0, 8), 92.0)
	_collider(Vector3(14, 0.7, 8), Vector3(1.8, 1.5, 3.8))
	for z in [-28.0, -14.0, 14.0, 28.0]:
		_model("res://assets/models/pole.glb", Vector3(7.4, 0, z), 0.0)
		_collider(Vector3(7.4, 4.0, z), Vector3(0.3, 8.0, 0.3))
	for p in [Vector3(6.4, 0, 12.4), Vector3(-6.4, 0, -12.4), Vector3(12.2, 0, 6.2), Vector3(-12.4, 0, 6.4)]:
		_model("res://assets/models/hydrant.glb", p, 0.0)
		_collider(p + Vector3(0, 0.5, 0), Vector3(0.45, 1.0, 0.45))
	_model("res://assets/models/newsbox.glb", Vector3(6.3, 0, -6.4), 10.0)
	_model("res://assets/models/trash.glb", Vector3(-6.4, 0, 6.5), 0.0)
	_model("res://assets/models/trash.glb", Vector3(18.5, 0, -2.2), 0.0)
	_model("res://assets/models/crate.glb", Vector3(-18.5, 0, 8.8), 22.0)
	_collider(Vector3(-6.4, 0.5, 6.5), Vector3(0.6, 1.0, 0.6))
	_collider(Vector3(18.5, 0.5, -2.2), Vector3(0.6, 1.0, 0.6))
	_bunting(Vector3(-6, 5.5, 6), Vector3(6, 5.5, 6))
	_bunting(Vector3(-6, 5.3, -6), Vector3(6, 5.3, -6))


func _vegetation() -> void:
	var trees := [
		[Vector3(16, 0, -10), "res://assets/models/tree.glb", 12.0],
		[Vector3(-16, 0, 14), "res://assets/models/tree_pine.glb", 40.0],
		[Vector3(7, 0, 22), "res://assets/models/tree.glb", 80.0],
		[Vector3(-12, 0, -18), "res://assets/models/tree.glb", 18.0],
		[Vector3(20, 0, 14), "res://assets/models/tree_pine.glb", 55.0],
		[Vector3(-28, 0, -8), "res://assets/models/tree.glb", 8.0],
		[Vector3(30, 0, 6), "res://assets/models/tree.glb", 22.0],
		[Vector3(-8, 0, -30), "res://assets/models/tree_pine.glb", 70.0],
		[Vector3(8, 0, 32), "res://assets/models/tree.glb", 14.0],
		[Vector3(-34, 0, 20), "res://assets/models/tree_pine.glb", 30.0],
		[Vector3(34, 0, -20), "res://assets/models/tree.glb", 48.0],
		[Vector3(-18, 0, 32), "res://assets/models/tree.glb", 6.0],
	]
	for item in trees:
		var p: Vector3 = item[0]
		_model(item[1], p, item[2])
		_collider(p + Vector3(0, 1.8, 0), Vector3(0.7, 3.6, 0.7))
	for p in [Vector3(10, 0, -22), Vector3(-10, 0, 22), Vector3(18, 0, 24), Vector3(-22, 0, 16), Vector3(14, 0, -24), Vector3(-14, 0, -26), Vector3(24, 0, -24), Vector3(-26, 0, 28)]:
		_model("res://assets/models/hedge.glb", p, 0.0 if abs(p.x) > abs(p.z) else 90.0)
		_collider(p + Vector3(0, 0.55, 0), Vector3(3.4, 1.1, 0.75) if abs(p.x) > abs(p.z) else Vector3(0.75, 1.1, 3.4))
	var tufts := [
		Vector3(9.5, 0, 9.5), Vector3(-9.5, 0, 9.2), Vector3(9.8, 0, -9.4), Vector3(-9.2, 0, -9.6),
		Vector3(13, 0, 4), Vector3(-13, 0, -3), Vector3(4, 0, 13), Vector3(-3, 0, -13),
		Vector3(19, 0, -4), Vector3(-19, 0, 5), Vector3(5, 0, -20), Vector3(-4, 0, 20),
		Vector3(27, 0, 10), Vector3(-27, 0, -18), Vector3(15, 0, 26), Vector3(-15, 0, -8),
	]
	for i in tufts.size():
		_model("res://assets/models/grass_tuft.glb", tufts[i], float(i) * 27.0)
		_model("res://assets/models/bush.glb", tufts[i] + Vector3(1.1, 0, -0.6), float(i) * 15.0)


func _wires() -> void:
	var poles := [Vector3(7.4, 7.7, -28), Vector3(7.4, 7.7, -14), Vector3(7.4, 7.7, 14), Vector3(7.4, 7.7, 28)]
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
	mesh.material_override = _town_mat("Trim", false)
	add_child(mesh)
	mesh.global_position = (a + b) * 0.5
	if delta.length() > 0.01:
		mesh.look_at(b, Vector3.UP)
		mesh.rotate_object_local(Vector3.RIGHT, PI * 0.5)


func _bunting(a: Vector3, b: Vector3) -> void:
	var steps := 10
	for i in steps:
		var t := float(i) / float(steps - 1)
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * 0.4
		var flag := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.28, 0.42, 0.02)
		flag.mesh = box
		flag.material_override = _town_mat("Accent" if i % 2 == 0 else "Wall")
		flag.position = p
		add_child(flag)


func _boundary() -> void:
	_collider(Vector3(0, 3, -52), Vector3(110, 6, 1.4))
	_collider(Vector3(0, 3, 52), Vector3(110, 6, 1.4))
	_collider(Vector3(-52, 3, 0), Vector3(1.4, 6, 110))
	_collider(Vector3(52, 3, 0), Vector3(1.4, 6, 110))
	for i in 9:
		var x := -36.0 + i * 9.0
		_model("res://assets/models/sky_house.glb", Vector3(x, 0, -46), 0.0)
		_model("res://assets/models/sky_house.glb", Vector3(x, 0, 46), 180.0)
		if i % 2 == 0:
			_model("res://assets/models/tree_pine.glb", Vector3(x + 4.2, 0, -42.5), float(i) * 20.0)
			_model("res://assets/models/tree.glb", Vector3(x - 3.8, 0, 42.5), float(i) * 16.0)


func _signs() -> void:
	_billboard(Vector3(14, 0, -6), "NEIGHBORHOOD WATCH\nMEETING TONIGHT\nEYES ONLY")
	_billboard(Vector3(-12, 0, 16), "DIVORCE COURT\nFOR DOGS\nTUESDAYS")
	_billboard(Vector3(18, 0, 12), "FORTUNE TELLER\nMINOR INCONVENIENCES\nONLY")
	_billboard(Vector3(-4, 0, -16), "RESPAWN CO.\nYOUR PREVIOUS BODY\nSOLD SEPARATELY")
	_label(Vector3(-22.4, 6.8, 8.4), "WE'RE LEGALLY NOT A HOSPITAL", 18)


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
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	node.position = at
	node.rotation_degrees.y = yaw
	add_child(node)
	_apply_town_look(node)
	return node


func _apply_town_look(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var kind := "Trim"
		if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			var src := mesh_node.mesh.surface_get_material(0)
			if src != null and src.resource_name != "":
				kind = src.resource_name
		mesh_node.material_override = _town_mat(kind)
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		_apply_town_look(child)


func _town_mat(kind: String, outlined := true) -> ShaderMaterial:
	var key := kind + ("" if outlined else "_flat")
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	if outlined:
		mat.next_pass = _outline_mat()
	match kind:
		"Wall":
			_tex(mat, Color(0.9, 0.84, 0.7), "res://assets/textures/clapboard.png", 2.4)
		"WallWarm":
			_tex(mat, Color(0.9, 0.68, 0.52), "res://assets/textures/clapboard.png", 2.4)
		"WallCool":
			_tex(mat, Color(0.66, 0.8, 0.74), "res://assets/textures/clapboard.png", 2.4)
		"WallRose":
			_tex(mat, Color(0.84, 0.62, 0.62), "res://assets/textures/plaster.png", 1.3)
		"Brick":
			_tex(mat, Color(0.78, 0.46, 0.38), "res://assets/textures/brick.png", 1.6)
		"Roof":
			_tex(mat, Color(0.62, 0.28, 0.24), "res://assets/textures/roof_tile.png", 1.8)
		"RoofSlate":
			_tex(mat, Color(0.42, 0.46, 0.5), "res://assets/textures/shingles.png", 1.8)
		"RoofGreen":
			_tex(mat, Color(0.32, 0.48, 0.38), "res://assets/textures/roof_tile.png", 1.8)
		"Wood":
			_tex(mat, Color(0.7, 0.5, 0.32), "res://assets/textures/wood.png", 1.6)
		"Stone":
			_tex(mat, Color(0.7, 0.66, 0.58), "res://assets/textures/plaster.png", 1.2)
		"Metal":
			mat.set_shader_parameter("albedo", Color(0.38, 0.38, 0.4))
			mat.set_shader_parameter("shade_floor", 0.28)
		"Glass":
			mat.set_shader_parameter("albedo", Color(0.42, 0.62, 0.72))
			mat.set_shader_parameter("rim_strength", 0.6)
		"Glow":
			mat.set_shader_parameter("albedo", Color(0.98, 0.9, 0.62))
			mat.set_shader_parameter("shade_floor", 0.88)
		"Leaf":
			mat.set_shader_parameter("albedo", Color(0.32, 0.56, 0.28))
		"LeafDark":
			mat.set_shader_parameter("albedo", Color(0.18, 0.38, 0.22))
		"Grass":
			mat.set_shader_parameter("albedo", Color(0.38, 0.58, 0.26))
		"Accent":
			mat.set_shader_parameter("albedo", Color(0.74, 0.24, 0.2))
		"Water":
			mat.set_shader_parameter("albedo", Color(0.28, 0.52, 0.62))
			mat.set_shader_parameter("rim_strength", 0.7)
			mat.set_shader_parameter("shade_floor", 0.4)
		"Dirt":
			mat.set_shader_parameter("albedo", Color(0.46, 0.36, 0.24))
		"Trim":
			mat.set_shader_parameter("albedo", Color(0.1, 0.09, 0.08))
			mat.set_shader_parameter("shade_floor", 0.18)
		_:
			mat.set_shader_parameter("albedo", Color(0.2, 0.18, 0.16))
	_mats[key] = mat
	return mat


func _tex(mat: ShaderMaterial, color: Color, path: String, scale: float) -> void:
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("albedo_tex", load(path))
	mat.set_shader_parameter("use_texture", 1.0)
	mat.set_shader_parameter("uv_scale", scale)


func _outline_mat() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = load("res://shaders/outline.gdshader")
		_outline.set_shader_parameter("width", 0.022)
		_outline.set_shader_parameter("ink", Color(0.04, 0.03, 0.03))
	return _outline


func _collider(at: Vector3, size: Vector3) -> void:
	_oriented_collider(at, 0.0, Vector3.ZERO, size)


func _oriented_collider(at: Vector3, yaw: float, local_offset: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at + _yaw_offset(yaw, local_offset)
	body.rotation_degrees.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _yaw_offset(yaw: float, local: Vector3) -> Vector3:
	var rad := deg_to_rad(yaw)
	return Vector3(local.x * cos(rad) + local.z * sin(rad), local.y, -local.x * sin(rad) + local.z * cos(rad))


func _billboard(at: Vector3, text: String) -> void:
	_collider(at + Vector3(0, 1.3, 0), Vector3(0.16, 2.6, 0.16))
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.4, 1.8, 0.12)
	board.mesh = box
	board.material_override = _town_mat("Wood")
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
	label.outline_modulate = Color(0.95, 0.9, 0.8)
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	var font: Font = load("res://assets/fonts/SpecialElite-Regular.ttf")
	if font:
		label.font = font
	add_child(label)
