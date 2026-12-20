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
	_place_theatre()
	_place_diner()
	_place_houses()
	_place_factory()
	_place_tunnel()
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
	sky_mat.sky_top_color = Color(0.28, 0.24, 0.42)
	sky_mat.sky_horizon_color = Color(0.86, 0.62, 0.58)
	sky_mat.ground_bottom_color = Color(0.22, 0.2, 0.18)
	sky_mat.ground_horizon_color = Color(0.55, 0.46, 0.4)
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.1
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.54, 0.5)
	environment.ambient_light_energy = 0.62
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.62, 0.5, 0.52)
	environment.fog_density = 0.0014
	environment.fog_sky_affect = 0.22
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.9
	environment.adjustment_contrast = 1.08
	environment.adjustment_brightness = 1.02
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 42, 0)
	sun.light_color = Color(1.0, 0.82, 0.66)
	sun.light_energy = 1.05
	sun.shadow_enabled = Settings.graphics_quality > 0
	sun.shadow_opacity = 0.7
	sun.directional_shadow_max_distance = 72.0
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-12, -140, 0)
	fill.light_color = Color(0.46, 0.5, 0.68)
	fill.light_energy = 0.32
	fill.shadow_enabled = false
	add_child(fill)


func _ground() -> void:
	_collider(Vector3(0, -0.5, 0), Vector3(110, 1, 110))
	_plane(Vector3(0, 0.0, 0), Vector2(110, 110), "res://assets/textures/grass.png", Color(1, 1, 1), 0.28)
	_plane(Vector3(0, 0.012, 0), Vector2(18.5, 86), "res://assets/textures/sidewalk.png", Color(1, 1, 1), 0.34)
	_plane(Vector3(0, 0.012, 0), Vector2(86, 18.5), "res://assets/textures/sidewalk.png", Color(1, 1, 1), 0.34)
	_plane(Vector3(0, 0.02, 0), Vector2(16.5, 16.5), "res://assets/textures/stone.png", Color(1, 1, 1), 0.42)
	# Stop the roads at the square so the control area stays stone paving.
	for z in [-24.0, 24.0]:
		_plane(Vector3(0, 0.028, z), Vector2(10.4, 32.0), "res://assets/textures/asphalt.png", Color(1, 1, 1), 0.38)
	for x in [-24.0, 24.0]:
		_plane(Vector3(x, 0.028, 0), Vector2(32.0, 10.4), "res://assets/textures/asphalt.png", Color(1, 1, 1), 0.38)
	_road_paint()
	_curb(Vector3(5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(-5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(0, 0.08, 5.5), Vector3(78, 0.16, 0.28))
	_curb(Vector3(0, 0.08, -5.5), Vector3(78, 0.16, 0.28))
	for lot in [Vector3(22, 0.01, -18), Vector3(26, 0.01, 2), Vector3(22, 0.01, 20), Vector3(-8, 0.01, 28), Vector3(12, 0.01, 30), Vector3(-20, 0.01, 24), Vector3(12, 0.01, -28), Vector3(32, 0.01, -8)]:
		_plane(lot, Vector2(12.5, 11.0), "res://assets/textures/dirt.png", Color(1, 1, 1), 0.36)


func _plane(at: Vector3, size: Vector2, tex: String, color: Color, uv: float) -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mesh.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/town_toon.gdshader")
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("albedo_tex", load(tex))
	mat.set_shader_parameter("use_texture", 1.0)
	mat.set_shader_parameter("use_world_uv", 1.0)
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
	mat.albedo_color = Color(0.9, 0.82, 0.62)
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
	mat.albedo_color = Color(0.72, 0.28, 0.26)
	mesh.material_override = mat
	mesh.position = Vector3(0, 0.06, 0)
	add_child(mesh)


func _curb(at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _town_mat("Cream")
	mesh.position = at
	add_child(mesh)
	_collider(at, size)


func _square() -> void:
	_model("res://assets/models/fountain.glb", Vector3(0, 0, 0), 0.0)
	_collider(Vector3(0, 0.55, 0), Vector3(4.6, 1.1, 4.6))
	_collider(Vector3(0, 2.2, 0), Vector3(1.6, 2.4, 1.6))
	_label(Vector3(0, 5.3, 0), "TOWN SQUARE\nHOLD THIS GROUND", 26)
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
	_label(Vector3(0, 5.3, 11.0), "PLEASANTVILLE", 28)
	_collider(Vector3(-3.1, 2.4, 11.2), Vector3(0.45, 4.8, 0.45))
	_collider(Vector3(3.1, 2.4, 11.2), Vector3(0.45, 4.8, 0.45))
	_collider(Vector3(-3.1, 2.4, -11.2), Vector3(0.45, 4.8, 0.45))
	_collider(Vector3(3.1, 2.4, -11.2), Vector3(0.45, 4.8, 0.45))


func _place_theatre() -> void:
	_model("res://assets/models/theatre.glb", Vector3(0, 0, -33), 0.0)
	_collider(Vector3(0, 4.6, -33.2), Vector3(12.6, 9.2, 10.4))
	_label(Vector3(0, 4.35, -25.2), "PLEASANTVILLE THEATRE", 20)
	pickup_points.append(Vector3(-7, 0.4, -22))


func _place_diner() -> void:
	# Sit north of the tunnel mouth so the window front faces the street.
	_model("res://assets/models/diner.glb", Vector3(-30, 0, 14), 90.0)
	_oriented_collider(Vector3(-30, 0, 14), 90.0, Vector3(0, 2.8, 0), Vector3(11.6, 5.6, 7.6))
	_label(Vector3(-24.2, 6.8, 14), "DINER", 32)
	pickup_points.append(Vector3(-25, 0.4, 2))
	_model("res://assets/models/crate.glb", Vector3(-24.4, 0, 18.6), 18.0)
	_model("res://assets/models/barrel.glb", Vector3(-24.8, 0, 9.6), 0.0)
	_collider(Vector3(-24.4, 0.4, 18.6), Vector3(0.85, 0.85, 0.85))
	_collider(Vector3(-24.8, 0.5, 9.6), Vector3(0.75, 1.05, 0.75))


func _place_houses() -> void:
	var lots := [
		[Vector3(22, 0, -18), 200.0, 0],
		[Vector3(26, 0, 2), 250.0, 1],
		[Vector3(22, 0, 20), 210.0, 2],
		[Vector3(-8, 0, 28), 180.0, 0],
		[Vector3(12, 0, 30), 160.0, 1],
		[Vector3(-20, 0, 24), 140.0, 2],
		[Vector3(12, 0, -28), 10.0, 1],
		[Vector3(32, 0, 14), 250.0, 0],
	]
	for lot in lots:
		var at: Vector3 = lot[0]
		var yaw: float = lot[1]
		var variant: int = lot[2]
		_model("res://assets/models/house_%d.glb" % variant, at, yaw)
		_oriented_collider(at, yaw, Vector3(0, 2.7, 0.2), Vector3(8.2, 5.4, 7.0))
		_oriented_collider(at, yaw, Vector3(0, 1.2, 4.4), Vector3(4.6, 2.4, 2.4))
		var mailbox_at := at + _yaw_offset(yaw, Vector3(3.2, 0, 5.2))
		_model("res://assets/models/mailbox.glb", mailbox_at, yaw)
		_model("res://assets/models/fence.glb", at + _yaw_offset(yaw, Vector3(-4.6, 0, 4.4)), yaw)
		_nature("res://assets/models/bush.glb", at + _yaw_offset(yaw, Vector3(-3.4, 0, -3.2)), yaw + 20.0, 1.3)
	pickup_points.append(Vector3(16, 0.4, 12))
	pickup_points.append(Vector3(-14, 0.4, -12))
	pickup_points.append(Vector3(18, 0.4, -8))
	pickup_points.append(Vector3(-8, 0.4, 16))


func _place_factory() -> void:
	_model("res://assets/models/factory.glb", Vector3(34, 0, -22), 250.0)
	_oriented_collider(Vector3(34, 0, -22), 250.0, Vector3(0, 3.4, 0), Vector3(14.6, 6.8, 9.4))
	_label(Vector3(26.5, 8.2, -18.5), "FACTORY", 26)
	# Raised yard beside the factory. The square itself stays flat.
	_collider(Vector3(28, 0.7, -30), Vector3(8.0, 1.4, 6.0))
	var deck := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(8.0, 1.4, 6.0)
	deck.mesh = box
	deck.material_override = _town_mat("Stone")
	deck.position = Vector3(28, 0.7, -30)
	add_child(deck)
	_collider(Vector3(23.2, 0.35, -30), Vector3(2.2, 0.7, 3.2))
	_model("res://assets/models/water_tower.glb", Vector3(40, 0.8, 8), 20.0)
	_collider(Vector3(40, 4.2, 8), Vector3(3.4, 8.4, 3.4))
	_label(Vector3(40, 13.6, 8), "WATER", 20)


func _place_tunnel() -> void:
	_model("res://assets/models/tunnel.glb", Vector3(-24, 0, 0), 0.0)
	_collider(Vector3(-27.1, 1.7, 0), Vector3(0.8, 3.4, 16.2))
	_collider(Vector3(-20.9, 1.7, 0), Vector3(0.8, 3.4, 16.2))
	_collider(Vector3(-24, 5.4, 0), Vector3(6.2, 1.2, 16.2))
	_label(Vector3(-24, 6.6, 8.6), "TUNNEL", 22)


func _props() -> void:
	var lamps := [
		Vector3(8, 0, 8), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8),
		Vector3(16, 0, 0), Vector3(-16, 0, -6), Vector3(0, 0, 16), Vector3(0, 0, -16),
		Vector3(20, 0, 10), Vector3(-18, 0, 12), Vector3(10, 0, -22), Vector3(-10, 0, 22),
	]
	for p in lamps:
		_model("res://assets/models/lamp.glb", p, 0.0)
		_collider(p + Vector3(0, 2.2, 0), Vector3(0.32, 4.4, 0.32))
		if Settings.graphics_quality > 0:
			var light := OmniLight3D.new()
			light.position = p + Vector3(0, 4.4, 0)
			light.light_color = Color(1.0, 0.86, 0.58)
			light.light_energy = 0.85
			light.omni_range = 9.0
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
	_collider(Vector3(-6.4, 0.5, 6.5), Vector3(0.6, 1.0, 0.6))
	_collider(Vector3(18.5, 0.5, -2.2), Vector3(0.6, 1.0, 0.6))


func _vegetation() -> void:
	var trees := [
		[Vector3(16, 0, -10), "res://assets/models/tree.glb", 12.0, 1.0],
		[Vector3(-16, 0, 16), "res://assets/models/tree_pine.glb", 40.0, 1.05],
		[Vector3(9, 0, 24), "res://assets/models/tree_b.glb", 80.0, 0.95],
		[Vector3(-12, 0, -20), "res://assets/models/tree_b.glb", 18.0, 1.0],
		[Vector3(18, 0, 16), "res://assets/models/tree.glb", 55.0, 0.9],
		[Vector3(-32, 0, -10), "res://assets/models/tree_b.glb", 8.0, 1.0],
		[Vector3(30, 0, 4), "res://assets/models/tree_pine.glb", 22.0, 1.0],
		[Vector3(-8, 0, -30), "res://assets/models/tree.glb", 70.0, 0.85],
		[Vector3(8, 0, 34), "res://assets/models/tree_b.glb", 14.0, 1.0],
		[Vector3(-34, 0, 22), "res://assets/models/tree_pine.glb", 30.0, 0.9],
		[Vector3(36, 0, -8), "res://assets/models/tree.glb", 48.0, 1.0],
		[Vector3(-18, 0, 34), "res://assets/models/tree.glb", 6.0, 0.95],
	]
	for item in trees:
		var p: Vector3 = item[0]
		_nature(item[1], p, item[2], item[3])
		_collider(p + Vector3(0, 1.8, 0), Vector3(0.7, 3.6, 0.7))
	var tufts := [
		Vector3(9.5, 0, 9.5), Vector3(-9.5, 0, 9.2), Vector3(9.8, 0, -9.4), Vector3(-9.2, 0, -9.6),
		Vector3(13, 0, 4), Vector3(-13, 0, -3), Vector3(4, 0, 13), Vector3(-3, 0, -13),
		Vector3(19, 0, -4), Vector3(-19, 0, 5), Vector3(5, 0, -20), Vector3(-4, 0, 20),
	]
	for i in tufts.size():
		_nature("res://assets/models/grass_tuft.glb", tufts[i], float(i) * 27.0, 1.4)
		_nature("res://assets/models/bush.glb", tufts[i] + Vector3(1.1, 0, -0.6), float(i) * 15.0, 1.1)
	_nature("res://assets/models/rock.glb", Vector3(11, 0, -26), 20.0, 0.7)
	_nature("res://assets/models/rock.glb", Vector3(-30, 0, 16), 50.0, 0.55)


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
			_nature("res://assets/models/tree_pine.glb", Vector3(x + 4.2, 0, -42.5), float(i) * 20.0, 0.8)


func _signs() -> void:
	_billboard(Vector3(14, 0, -6), "NEIGHBORHOOD WATCH\nMEETING TONIGHT\nEYES ONLY")
	_billboard(Vector3(-12, 0, 16), "DIVORCE COURT\nFOR DOGS\nTUESDAYS")
	_billboard(Vector3(18, 0, 12), "FORTUNE TELLER\nMINOR INCONVENIENCES\nONLY")
	_billboard(Vector3(-4, 0, -16), "RESPAWN CO.\nYOUR PREVIOUS BODY\nSOLD SEPARATELY")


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


func _nature(path: String, at: Vector3, yaw: float, scale: float) -> Node3D:
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	add_child(node)
	_keep_cutout(node)
	return node


func _keep_cutout(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mesh_node.mesh != null:
			for i in mesh_node.mesh.get_surface_count():
				var src := mesh_node.get_active_material(i)
				if src is BaseMaterial3D:
					var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.35
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					mesh_node.set_surface_override_material(i, mat)
	for child in node.get_children():
		_keep_cutout(child)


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
	mat.shader = load("res://shaders/town_toon.gdshader")
	if outlined:
		mat.next_pass = _outline_mat()
	match kind:
		"Wall":
			_tex(mat, "res://assets/textures/clapboard_cream.png", 0.42)
		"WallRose":
			_tex(mat, "res://assets/textures/clapboard_rose.png", 0.42)
		"WallCool":
			_tex(mat, "res://assets/textures/clapboard_blue.png", 0.42)
		"WallMustard":
			_tex(mat, "res://assets/textures/clapboard_mustard.png", 0.38)
		"Brick":
			_tex(mat, "res://assets/textures/brick_factory.png", 0.55)
		"Roof", "RoofSlate":
			_tex(mat, "res://assets/textures/roof_slate.png", 0.48)
		"Wood":
			_tex(mat, "res://assets/textures/wood.png", 0.7)
		"Stone":
			_tex(mat, "res://assets/textures/stone.png", 0.85)
		"Metal":
			mat.set_shader_parameter("albedo", Color(0.62, 0.64, 0.66))
			mat.set_shader_parameter("rim_strength", 0.4)
		"Cream":
			mat.set_shader_parameter("albedo", Color(0.93, 0.88, 0.76))
		"Glass":
			mat.set_shader_parameter("albedo", Color(0.45, 0.6, 0.68))
			mat.set_shader_parameter("rim_strength", 0.55)
		"Glow":
			mat.set_shader_parameter("albedo", Color(0.98, 0.88, 0.55))
			mat.set_shader_parameter("shade_floor", 0.9)
		"Leaf":
			mat.set_shader_parameter("albedo", Color(0.36, 0.44, 0.26))
		"Accent":
			mat.set_shader_parameter("albedo", Color(0.7, 0.32, 0.3))
		"Trim":
			mat.set_shader_parameter("albedo", Color(0.12, 0.1, 0.09))
			mat.set_shader_parameter("shade_floor", 0.18)
		_:
			mat.set_shader_parameter("albedo", Color(0.3, 0.26, 0.22))
	_mats[key] = mat
	return mat


func _tex(mat: ShaderMaterial, path: String, scale: float) -> void:
	mat.set_shader_parameter("albedo", Color(1, 1, 1))
	mat.set_shader_parameter("albedo_tex", load(path))
	mat.set_shader_parameter("use_texture", 1.0)
	mat.set_shader_parameter("use_triplanar", 1.0)
	mat.set_shader_parameter("uv_scale", scale)


func _outline_mat() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = load("res://shaders/outline.gdshader")
		_outline.set_shader_parameter("width", 0.012)
		_outline.set_shader_parameter("ink", Color(0.05, 0.04, 0.04))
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


func _label(at: Vector3, text: String, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.modulate = Color(0.08, 0.07, 0.06)
	label.outline_modulate = Color(0.94, 0.88, 0.74)
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	var font: Font = load("res://assets/fonts/SpecialElite-Regular.ttf")
	if font:
		label.font = font
	add_child(label)
