extends Node3D

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")

var spawn_points: Array[Vector3] = []
var team_spawns: Array = [[], []]
var pickup_points: Array[Vector3] = []

var _mats: Dictionary = {}
var _outline: ShaderMaterial
var _time := 0.0
var _clouds: Array[Node3D] = []
var _smoke: Array[MeshInstance3D] = []
var _water: MeshInstance3D
var _ship: Node3D


func build() -> void:
	_environment()
	_ground()
	_square()
	_place_theatre()
	_place_diner()
	_place_houses()
	_night_street()
	_place_factory()
	_place_tunnel()
	_props()
	_vegetation()
	_wires()
	_boundary()
	_signs()
	_spawns()
	_prefer_mesh_lods(self)


func _environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = load("res://assets/textures/night_sky.png")
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.16, 0.17, 0.24)
	environment.ambient_light_energy = 0.34
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.28, 0.24, 0.26)
	environment.fog_density = 0.028
	environment.fog_sky_affect = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.12
	environment.glow_hdr_threshold = 0.7
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.9
	environment.adjustment_contrast = 1.22
	environment.adjustment_brightness = 0.94
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_color = Color(0.55, 0.62, 0.82)
	sun.light_energy = 0.22
	sun.shadow_enabled = false
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-24, -148, 0)
	fill.light_color = Color(0.28, 0.32, 0.48)
	fill.light_energy = 0.1
	fill.shadow_enabled = false
	add_child(fill)
	_sky_dressing()


func _sky_dressing() -> void:
	# Face looks toward +X at yaw 0. Yaw -70 turns it toward the south street cameras.
	# The mesh is a sphere. Keep its texture, but shade it so the existing directional lights show the rim.
	var moon := _landmark("res://assets/models/moon_tripo.glb", Vector3(-10, 17.9, -28), -70.0, 16.5)
	_shade_sky_mesh(moon)
	# Ghost mesh is centered on its origin. Face direction is set after the street capture.
	var ghost := _landmark("res://assets/models/ghost_tripo.glb", Vector3(11.8, 24.0, -16.5), 270.0, 9.0)
	_shade_sky_mesh(ghost)
	_skyline()
	_airship()
	_factory_smoke()


func _moon_face(moon: Node3D) -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.12, 0.09, 0.08)
	for x in [-0.85, 0.85]:
		var eye := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.72
		mesh.height = 1.6
		eye.mesh = mesh
		eye.material_override = ink
		eye.position = Vector3(x * 1.35, 0.85, 3.55)
		eye.scale = Vector3(0.7, 1.25, 0.35)
		moon.add_child(eye)
	for i in 7:
		var t := (float(i) / 6.0) * 2.0 - 1.0
		var bit := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.28
		mesh.height = 0.5
		bit.mesh = mesh
		bit.material_override = ink
		bit.position = Vector3(t * 1.7, -0.85 - t * t * 0.5, 3.6)
		moon.add_child(bit)


func _cloud(at: Vector3, size: float) -> Node3D:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var bits := [
		[Vector3(0, 0, 0), 1.0],
		[Vector3(1.5, 0.15, 0.2), 0.72],
		[Vector3(-1.35, 0.05, -0.15), 0.68],
		[Vector3(0.35, 0.55, 0.1), 0.55],
	]
	for bit in bits:
		var puff := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = size * float(bit[1])
		mesh.height = mesh.radius * 1.55
		puff.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.22, 0.24, 0.3)
		puff.material_override = mat
		puff.position = bit[0] * size
		root.add_child(puff)
	return root


func _skyline() -> void:
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.05, 0.04, 0.045)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.95, 0.78, 0.42)
	var spots := [
		Vector3(-28, 0, -58), Vector3(-14, 0, -60), Vector3(2, 0, -59), Vector3(16, 0, -58), Vector3(30, 0, -57),
		Vector3(58, 0, -18), Vector3(60, 0, 4), Vector3(57, 0, 22),
		Vector3(-58, 0, -16), Vector3(-60, 0, 8), Vector3(-57, 0, 26),
		Vector3(-22, 0, 58), Vector3(0, 0, 60), Vector3(20, 0, 58),
	]
	for i in spots.size():
		var at: Vector3 = spots[i]
		var h := 6.5 + float(i % 4) * 1.6
		var body := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(5.2, h, 4.4)
		body.mesh = box
		body.material_override = ink
		body.position = at + Vector3(0, h * 0.5, 0)
		add_child(body)
		var roof := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(5.6, 2.2, 4.8)
		roof.mesh = prism
		roof.material_override = ink
		roof.position = at + Vector3(0, h + 0.9, 0)
		add_child(roof)
		for w in 2:
			var win := MeshInstance3D.new()
			var pane := BoxMesh.new()
			pane.size = Vector3(0.45, 0.55, 0.08)
			win.mesh = pane
			win.material_override = glow
			var face := Vector3(0, 0, 1) if abs(at.z) > abs(at.x) else Vector3(1, 0, 0)
			if at.z > 0.0 or at.x > 40.0:
				face = -face
			win.position = at + Vector3(-1.1 + float(w) * 2.2, h * 0.45, 0) + face * 2.25
			add_child(win)


func _airship() -> void:
	_ship = Node3D.new()
	_ship.position = Vector3(8, 18.5, -22)
	_ship.scale = Vector3.ONE * 1.85
	add_child(_ship)
	var hull := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 2.2
	mesh.height = 4.4
	hull.mesh = mesh
	hull.scale = Vector3(3.1, 0.78, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.78, 0.74, 0.68)
	hull.material_override = mat
	_ship.add_child(hull)
	var nose := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 1.15
	nose_mesh.height = 2.3
	nose.mesh = nose_mesh
	nose.scale = Vector3(1.3, 0.85, 0.9)
	nose.material_override = mat
	nose.position = Vector3(-5.4, 0, 0)
	_ship.add_child(nose)
	var belly := MeshInstance3D.new()
	var belly_mesh := BoxMesh.new()
	belly_mesh.size = Vector3(2.4, 0.55, 1.0)
	belly.mesh = belly_mesh
	var belly_mat := StandardMaterial3D.new()
	belly_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	belly_mat.albedo_color = Color(0.28, 0.22, 0.2)
	belly.material_override = belly_mat
	belly.position = Vector3(0.2, -1.05, 0)
	_ship.add_child(belly)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.1, 0.08, 0.07)
	var cream := StandardMaterial3D.new()
	cream.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cream.albedo_color = Color(0.9, 0.84, 0.72)
	for x in [-0.55, 0.55]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.28
		em.height = 0.56
		eye.mesh = em
		eye.material_override = cream
		eye.position = Vector3(-3.6, 0.2, x)
		eye.scale = Vector3(0.45, 1.0, 0.7)
		_ship.add_child(eye)
		var pupil := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.12
		pm.height = 0.24
		pupil.mesh = pm
		pupil.material_override = ink
		pupil.position = Vector3(-3.85, 0.18, x)
		_ship.add_child(pupil)
	for i in 5:
		var tooth := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.08, 0.08, 0.16)
		tooth.mesh = tm
		tooth.material_override = cream
		tooth.position = Vector3(-3.9, -0.35, -0.4 + float(i) * 0.2)
		_ship.add_child(tooth)
	var face := MeshInstance3D.new()
	var face_mesh := QuadMesh.new()
	face_mesh.size = Vector2(4.4, 4.0)
	face.mesh = face_mesh
	var face_mat := StandardMaterial3D.new()
	face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face_mat.albedo_texture = load("res://assets/textures/mascot_face.png")
	face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face_mat.alpha_scissor_threshold = 0.4
	face_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	face.material_override = face_mat
	face.position = Vector3(-1.4, 0.2, 2.55)
	var face_back := face.duplicate()
	face_back.position = Vector3(-1.4, 0.2, -2.55)
	face_back.rotation_degrees.y = 180.0
	face.visible = false
	face_back.visible = false
	_ship.add_child(face_back)
	_ship.add_child(face)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(5.6, 0.08, 0.18)
	stripe.mesh = stripe_mesh
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stripe_mat.albedo_color = Color(0.62, 0.4, 0.38)
	stripe.material_override = stripe_mat
	stripe.position = Vector3(0.4, 0.15, 1.7)
	_ship.add_child(stripe)
	var fin := MeshInstance3D.new()
	var fin_mesh := BoxMesh.new()
	fin_mesh.size = Vector3(1.6, 0.08, 1.3)
	fin.mesh = fin_mesh
	fin.material_override = ink
	fin.position = Vector3(5.6, 0.15, 0)
	_ship.add_child(fin)
	var fin_up := MeshInstance3D.new()
	var fin_up_mesh := BoxMesh.new()
	fin_up_mesh.size = Vector3(1.3, 1.1, 0.08)
	fin_up.mesh = fin_up_mesh
	fin_up.material_override = ink
	fin_up.position = Vector3(5.5, 0.7, 0)
	_ship.add_child(fin_up)


func _factory_smoke() -> void:
	for i in 5:
		var puff := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.7 + float(i) * 0.12
		mesh.height = mesh.radius * 1.6
		puff.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.78, 0.72, 0.68)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.55
		puff.material_override = mat
		puff.position = Vector3(36.5, 13.2 + float(i) * 0.7, -18.5)
		add_child(puff)
		_smoke.append(puff)


func _process(delta: float) -> void:
	_time += delta
	for i in _clouds.size():
		var cloud := _clouds[i]
		cloud.position.x += delta * (0.18 + float(i) * 0.03)
		if cloud.position.x > 62.0:
			cloud.position.x = -62.0
	if _ship:
		_ship.position.x = 8.0 + sin(_time * 0.12) * 6.0
		_ship.position.z = -22.0 + cos(_time * 0.09) * 3.0
		_ship.position.y = 18.5 + sin(_time * 0.35) * 0.3
	for i in _smoke.size():
		var puff := _smoke[i]
		var rise := fmod(_time * 0.35 + float(i) * 0.4, 3.2)
		puff.position.y = 13.2 + rise
		puff.position.x = 36.5 + sin(_time * 0.4 + float(i)) * 0.4
		var mat := puff.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color.a = 0.5 * (1.0 - rise / 3.2)
	if _water:
		_water.position.y = 0.64 + sin(_time * 1.4) * 0.015


func _ground() -> void:
	_collider(Vector3(0, -0.5, 0), Vector3(110, 1, 110))
	_plane(Vector3(0, 0.0, 0), Vector2(140, 140), "res://assets/textures/grass.png", Color(0.28, 0.3, 0.24), 0.12, 0.22)
	_plane(Vector3(0, 0.012, 0), Vector2(18.5, 86), "res://assets/textures/sidewalk.png", Color(0.42, 0.4, 0.4), 0.34, 0.28)
	_plane(Vector3(0, 0.012, 0), Vector2(86, 18.5), "res://assets/textures/sidewalk.png", Color(0.42, 0.4, 0.4), 0.34, 0.28)
	_wet_plane(Vector3(0, 0.02, 0), Vector2(16.5, 16.5))
	# Wet cobbles on the hero street and the crossing lanes.
	for z in [-24.0, 24.0]:
		_wet_plane(Vector3(0, 0.03, z), Vector2(10.4, 32.0))
	for x in [-24.0, 24.0]:
		_wet_plane(Vector3(x, 0.03, 0), Vector2(32.0, 10.4))
	_rails()
	_road_paint()
	_curb(Vector3(5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(-5.5, 0.08, 0), Vector3(0.28, 0.16, 78))
	_curb(Vector3(0, 0.08, 5.5), Vector3(78, 0.16, 0.28))
	_curb(Vector3(0, 0.08, -5.5), Vector3(78, 0.16, 0.28))
	for lot in [Vector3(22, 0.01, -18), Vector3(26, 0.01, 2), Vector3(22, 0.01, 20), Vector3(-8, 0.01, 28), Vector3(12, 0.01, 30), Vector3(-20, 0.01, 24), Vector3(12, 0.01, -28), Vector3(32, 0.01, -8)]:
		_plane(lot, Vector2(12.5, 11.0), "res://assets/textures/dirt.png", Color(1, 1, 1), 0.36)


func _wet_plane(at: Vector3, size: Vector2) -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	mesh.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/wet_cobble.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/wet_cobble.png"))
	mat.set_shader_parameter("albedo", Color(0.62, 0.64, 0.7))
	mat.set_shader_parameter("uv_scale", 0.16)
	mat.set_shader_parameter("wetness", 0.96)
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)


func _rails() -> void:
	var iron := StandardMaterial3D.new()
	iron.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	iron.albedo_color = Color(0.12, 0.11, 0.1)
	iron.metallic = 0.7
	iron.roughness = 0.28
	for x in [-1.15, 1.15]:
		var rail := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.07, 0.035, 28.0)
		rail.mesh = box
		rail.material_override = iron
		rail.position = Vector3(x, 0.048, 18.0)
		add_child(rail)


func _plane(at: Vector3, size: Vector2, tex: String, color: Color, uv: float, shade_floor := 0.34) -> void:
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
	mat.set_shader_parameter("shade_floor", shade_floor)
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)


func _road_paint() -> void:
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
	mat.albedo_color = Color(0.42, 0.38, 0.3)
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
	mat.albedo_color = Color(0.38, 0.12, 0.12)
	mesh.material_override = mat
	mesh.position = Vector3(0, 0.06, 0)
	add_child(mesh)


func _curb(at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var curb_mat := _town_mat("Stone").duplicate() as ShaderMaterial
	curb_mat.set_shader_parameter("albedo", Color(0.38, 0.36, 0.34))
	mesh.material_override = curb_mat
	mesh.position = at
	add_child(mesh)
	_collider(at, size)


func _square() -> void:
	var statue := _model("res://assets/models/fountain.glb", Vector3(0, 0, 0), 0.0)
	statue.scale = Vector3.ONE * 1.08
	_hide_block_statue(statue)
	# Keep the stone basin. The Tripo figure stands on it and faces the south street.
	_landmark("res://assets/models/fountain_statue_tripo.glb", Vector3(0, 1.82, 0), 270.0, 4.6)
	_water = MeshInstance3D.new()
	var basin := CylinderMesh.new()
	basin.top_radius = 2.2
	basin.bottom_radius = 2.2
	basin.height = 0.04
	_water.mesh = basin
	_water.material_override = _town_mat("Water", false)
	_water.position = Vector3(0, 0.64, 0)
	add_child(_water)
	_collider(Vector3(0, 0.6, 0), Vector3(5.2, 1.2, 5.2))
	_collider(Vector3(0, 4.2, 0), Vector3(2.4, 6.6, 2.4))
	_control_ring()
	pickup_points.append(Vector3(6.2, 0.4, 6.2))
	for p in [Vector3(4.2, 0, 3.2), Vector3(-4.2, 0, -3.2), Vector3(3.4, 0, -4.4), Vector3(-3.6, 0, 4.0)]:
		_landmark("res://assets/models/bench_tripo.glb", p, rad_to_deg(atan2(-p.x, -p.z)), 1.489)
		_collider(p + Vector3(0, 0.42, 0), Vector3(1.55, 0.85, 0.95))
	for p in [Vector3(6.6, 0, 0), Vector3(-6.6, 0, 0), Vector3(0, 0, 6.6), Vector3(0, 0, -6.6)]:
		_model("res://assets/models/planter.glb", p, 0.0 if abs(p.x) > 0.1 else 90.0)
		_collider(p + Vector3(0, 0.3, 0), Vector3(1.3, 0.6, 0.6) if abs(p.x) > 0.1 else Vector3(0.6, 0.6, 1.3))
	# Street arch stands ahead of the fountain so the player view matches the night sheet.
	_place_arch(Vector3(0, 0, 11.6), 0.0)
	_place_arch(Vector3(0, 0, -11.4), 180.0)
	_collider(Vector3(-3.4, 2.5, 11.6), Vector3(0.5, 5.0, 0.5))
	_collider(Vector3(3.4, 2.5, 11.6), Vector3(0.5, 5.0, 0.5))
	_collider(Vector3(-3.4, 2.5, -11.4), Vector3(0.5, 5.0, 0.5))
	_collider(Vector3(3.4, 2.5, -11.4), Vector3(0.5, 5.0, 0.5))


func _place_theatre() -> void:
	# Larger, still behind the north spawn line and the theatre pickup at z -22.
	var theatre_scale := 15.0
	_landmark("res://assets/models/theatre.glb", Vector3(0, 0.49976 * theatre_scale, -32.2), 270.0, theatre_scale)
	_collider(Vector3(0, 7.5, -32.2), Vector3(7.4, 15.0, 7.4))
	pickup_points.append(Vector3(-7, 0.4, -22))


func _place_diner() -> void:
	# Sit north of the tunnel mouth so the window front faces the street.
	# Tripo mesh is unit-scaled and centered, so lift it onto the ground and keep its textures.
	var diner_scale := 11.0
	_landmark("res://assets/models/diner.glb", Vector3(-30, 0.43512 * diner_scale, 14), 0.0, diner_scale)
	_oriented_collider(Vector3(-30, 0, 14), 0.0, Vector3(0, 4.8, 0), Vector3(6.7, 9.6, 11.1))
	pickup_points.append(Vector3(-25, 0.4, 2))
	_landmark("res://assets/models/crate_tripo.glb", Vector3(-24.4, 0, 18.6), 18.0, 0.913)
	_landmark("res://assets/models/barrel_tripo.glb", Vector3(-24.8, 0, 9.6), 0.0, 1.0)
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
		if at.x == 12.0 and at.z == -28.0:
			# Mesh origin is centered. Yaw 180 turns the door and window toward the theatre camera.
			_landmark("res://assets/models/blue_house_tripo.glb", at + Vector3(0, 2.71, 0), 180.0, 6.4)
		else:
			_model("res://assets/models/house_%d.glb" % variant, at, yaw)
		_oriented_collider(at, yaw, Vector3(0, 2.7, 0.2), Vector3(8.2, 5.4, 7.0))
		_oriented_collider(at, yaw, Vector3(0, 1.2, 4.4), Vector3(4.6, 2.4, 2.4))
		var mailbox_at := at + _yaw_offset(yaw, Vector3(3.2, 0, 5.2))
		_model("res://assets/models/mailbox.glb", mailbox_at, yaw)
		_model("res://assets/models/fence.glb", at + _yaw_offset(yaw, Vector3(-4.6, 0, 4.4)), yaw)
	pickup_points.append(Vector3(16, 0.4, 12))
	pickup_points.append(Vector3(-14, 0.4, -12))
	pickup_points.append(Vector3(18, 0.4, -8))
	pickup_points.append(Vector3(-8, 0.4, 16))


func _night_street() -> void:
	# Alternate the wide bay shop with the timber front so the row is not one repeated house.
	# Shop front faces +X at yaw 0. Lots stay outside the spawn lines and the square.
	var fronts := [
		[Vector3(-11.6, 0, 16.4), -16.0, "shop"],
		[Vector3(-12.4, 0, 9.6), 82.0, "timber"],
		[Vector3(-12.8, 0, 3.4), 12.0, "shop"],
		[Vector3(11.8, 0, 16.8), -56.0, "timber"],
		[Vector3(12.6, 0, 10.0), 196.0, "shop"],
		[Vector3(18.4, 0, 6.4), -108.0, "timber"],
		[Vector3(23.4, 0, -11.5), 188.0, "shop"],
	]
	var facade_scale := 11.0
	var shop_scale := 10.6
	for front in fronts:
		var at: Vector3 = front[0]
		var yaw: float = front[1]
		var kind: String = front[2]
		if kind == "shop":
			var shop := _landmark("res://assets/models/shop_front_tripo.glb", at, yaw, shop_scale)
			shop.rotation_degrees.z = 2.0 if at.x < 0.0 else -2.0
			_oriented_collider(at, yaw, Vector3(0, shop_scale * 0.5, 0), Vector3(5.1, shop_scale, 8.1))
		else:
			var node := _landmark("res://assets/models/night_facade_tripo.glb", at, yaw, facade_scale)
			node.rotation_degrees.z = 5.5 if at.x < 0.0 else -4.5
			_oriented_collider(at, yaw, Vector3(0, 5.5, 0), Vector3(4.6, 11.0, 4.3))
	_neon_sign(Vector3(-30, 6.4, 14), "PATCH'S", Color(1.0, 0.28, 0.32))
	_wet_plane(Vector3(-24.5, 0.03, 14.0), Vector2(12.0, 10.0))
	_neon_sign(Vector3(0, 10.2, -25.6), "OFFSCRIPT", Color(1.0, 0.82, 0.48))


func _neon_sign(at: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.modulate = color
	label.outline_modulate = Color(0.08, 0.04, 0.04)
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	var font: Font = load("res://assets/fonts/Rye-Regular.ttf")
	if font:
		label.font = font
	add_child(label)


func _place_factory() -> void:
	_model("res://assets/models/factory.glb", Vector3(34, 0, -22), 250.0)
	_oriented_collider(Vector3(34, 0, -22), 250.0, Vector3(0, 3.4, 0), Vector3(14.6, 6.8, 9.4))
	# Raised yard beside the factory. The square itself stays flat.
	_model("res://assets/models/yard.glb", Vector3(28, 0, -30), 0.0)
	_collider(Vector3(28, 0.7, -30), Vector3(8.0, 1.4, 6.0))
	_collider(Vector3(28, 0.35, -33.6), Vector3(2.4, 0.7, 1.2))
	_collider(Vector3(23.2, 0.35, -30), Vector3(2.2, 0.7, 3.2))
	_landmark("res://assets/models/water_tower_tripo.glb", Vector3(40, 0, 8), 20.0, 13.12)
	_collider(Vector3(40, 4.2, 8), Vector3(3.4, 8.4, 3.4))
	# Skyline tower behind the square. The imported timber tank reads as raw wood on the square camera.
	# water_tower.glb already has a cream tank and timber legs. Its feet sit below the origin.
	var tower_scale := 1.25
	var tower := _kit_mesh("res://assets/models/water_tower.glb", Vector3(9.2, 0.967544 * tower_scale, -24.5), 20.0, tower_scale)
	_shade_kit_unshaded(tower)
	_collider(Vector3(9.2, 5.0, -24.5), Vector3(4.0, 10.0, 4.0))
	# Theatre camera sees this scaffold on the right, in front of the blue house.
	_landmark("res://assets/models/scaffold_tripo.glb", Vector3(10.6, 0, -24.8), 18.0, 8.4)
	_collider(Vector3(10.6, 4.2, -24.8), Vector3(2.9, 8.4, 2.9))


func _place_tunnel() -> void:
	var tunnel := _model("res://assets/models/tunnel.glb", Vector3(-24, 0, 0), 0.0)
	_hide_named(tunnel, "Letter")
	# Mesh is centered. Sit the board on the north mouth, where the flat letter strip was.
	_landmark("res://assets/models/tunnel_sign_tripo.glb", Vector3(-24.6, 5.55, 8.7), 0.0, 2.9)
	_collider(Vector3(-27.1, 1.7, 0), Vector3(0.8, 3.4, 16.2))
	_collider(Vector3(-20.9, 1.7, 0), Vector3(0.8, 3.4, 16.2))
	_collider(Vector3(-24, 5.4, 0), Vector3(6.2, 1.2, 16.2))


func _hide_named(node: Node, mesh_name: String) -> void:
	if node is MeshInstance3D and String(node.name) == mesh_name:
		(node as MeshInstance3D).visible = false
	for child in node.get_children():
		_hide_named(child, mesh_name)


func _props() -> void:
	var lamps := [
		Vector3(6.6, 0, 18), Vector3(-6.6, 0, 18), Vector3(6.6, 0, 12.5), Vector3(-6.6, 0, 12.5),
		Vector3(6.6, 0, 6.2), Vector3(-6.6, 0, 6.2), Vector3(6.6, 0, -6.2), Vector3(-6.6, 0, -6.2),
		Vector3(8, 0, 8), Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8),
		Vector3(16, 0, 0), Vector3(-16, 0, -6), Vector3(0, 0, -16),
		Vector3(20, 0, 10), Vector3(-18, 0, 12), Vector3(10, 0, -22), Vector3(-10, 0, 22),
	]
	for p in lamps:
		_landmark("res://assets/models/lamp_tripo.glb", p, 0.0, 5.04)
		_collider(p + Vector3(0, 2.2, 0), Vector3(0.36, 4.4, 0.36))
	# Cart length runs along X at yaw 0. Keep the existing lots and colliders.
	_landmark("res://assets/models/cart_tripo.glb", Vector3(7.2, 0, -12), 8.0, 5.2)
	_collider(Vector3(7.2, 0.7, -12), Vector3(3.8, 1.5, 1.8))
	_landmark("res://assets/models/cart_tripo.glb", Vector3(-8.6, 0, 12.2), -18.0, 5.2)
	_collider(Vector3(-8.6, 0.7, 12.2), Vector3(3.8, 1.5, 1.8))
	_landmark("res://assets/models/cart_tripo.glb", Vector3(14, 0, 8), 92.0, 5.2)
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
	# Low cover on the lane approaches. Spawns and the 7.6 m square stay open.
	for wall in [
		[Vector3(10.4, 0, 5.2), 90.0],
		[Vector3(-10.4, 0, -5.2), 90.0],
		[Vector3(5.4, 0, -10.6), 0.0],
		[Vector3(-5.2, 0, 10.6), 0.0],
		[Vector3(18.6, 0, -16.4), 20.0],
		[Vector3(-16.8, 0, 8.4), 70.0],
	]:
		_model("res://assets/models/low_wall.glb", wall[0], wall[1])
		_oriented_collider(wall[0], wall[1], Vector3(0, 0.55, 0), Vector3(2.5, 1.1, 0.55))
	for crate in [Vector3(11.2, 0, -6.4), Vector3(-11.4, 0, 4.8), Vector3(20.4, 0, -26.2), Vector3(-22.6, 0, -6.2)]:
		_landmark("res://assets/models/crate_tripo.glb", crate, 12.0, 0.913)
		_landmark("res://assets/models/crate_tripo.glb", crate + Vector3(0.15, 0.8, 0.1), 28.0, 0.913)
		_collider(crate + Vector3(0, 0.8, 0), Vector3(0.95, 1.65, 0.95))
	_landmark("res://assets/models/barrel_tripo.glb", Vector3(19.2, 0, -25.2), 0.0, 1.0)
	_collider(Vector3(19.2, 0.5, -25.2), Vector3(0.75, 1.05, 0.75))
	_landmark("res://assets/models/barrel_tripo.glb", Vector3(-21.6, 0, 6.4), 0.0, 1.0)
	_collider(Vector3(-21.6, 0.5, 6.4), Vector3(0.75, 1.05, 0.75))
	# Extra lane cover. The 7.6 m square and both spawn lines stay clear.
	for extra in [
		[Vector3(12.6, 0, 9.4), 8.0],
		[Vector3(-12.8, 0, -9.2), -12.0],
		[Vector3(9.6, 0, -13.8), 0.0],
		[Vector3(-9.4, 0, 13.6), 0.0],
	]:
		_model("res://assets/models/low_wall.glb", extra[0], extra[1])
		_oriented_collider(extra[0], extra[1], Vector3(0, 0.55, 0), Vector3(2.5, 1.1, 0.55))
	for barrel in [Vector3(13.4, 0, -8.6), Vector3(-13.2, 0, 8.8), Vector3(22.4, 0, 6.2), Vector3(-18.6, 0, -14.4)]:
		_landmark("res://assets/models/barrel_tripo.glb", barrel, 0.0, 1.0)
		_collider(barrel + Vector3(0, 0.5, 0), Vector3(0.75, 1.05, 0.75))
	for crate in [Vector3(8.8, 0, 12.8), Vector3(-8.6, 0, -12.6)]:
		_landmark("res://assets/models/crate_tripo.glb", crate, 20.0, 0.913)
		_collider(crate + Vector3(0, 0.4, 0), Vector3(0.85, 0.85, 0.85))


func _vegetation() -> void:
	var trees := [
		[Vector3(16, 0, -10), 12.0, 6.4],
		[Vector3(-16, 0, 16), 40.0, 7.0],
		[Vector3(9, 0, 24), 80.0, 6.2],
		[Vector3(-12, 0, -20), 18.0, 6.7],
		[Vector3(18, 0, 16), 55.0, 5.9],
		[Vector3(-32, 0, -10), 8.0, 6.4],
		[Vector3(30, 0, 4), 22.0, 6.7],
		[Vector3(-8, 0, -30), 70.0, 6.4],
		[Vector3(8, 0, 34), 14.0, 6.2],
		[Vector3(-34, 0, 22), 30.0, 5.9],
		[Vector3(36, 0, -8), 48.0, 6.4],
		[Vector3(-18, 0, 34), 6.0, 6.2],
	]
	for item in trees:
		var p: Vector3 = item[0]
		var tree_scale: float = item[2]
		if p.x == -8.0 and p.z == -30.0:
			# Theatre camera reads tree_tripo as stacked canopy blobs. tree.glb keeps a trunk and leaf cards.
			# Town look paints the whole mesh from the bark surface, so keep the imported leaf materials.
			var leaf_scale := 0.95
			_kit_mesh("res://assets/models/tree.glb", p + Vector3(0, 0.242772 * leaf_scale, 0), item[1], leaf_scale)
		else:
			# Mesh origin is centered, so lift by half the height onto the ground.
			_landmark("res://assets/models/tree_tripo.glb", p + Vector3(0, tree_scale * 0.5, 0), item[1], tree_scale)
		_collider(p + Vector3(0, 1.8, 0), Vector3(0.7, 3.6, 0.7))
	# Blob bushes stay hidden. Spawns, pickups, and the 7.6 m square stay clear.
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


func _signs() -> void:
	# Night-street camera reads these boards as blank cards beside the statue.
	# Keep the colliders. No existing mesh replaces the lettered face at street distance.
	for board in [
		["res://assets/models/billboard_0.glb", Vector3(14, 0, -6), 200.0],
		["res://assets/models/billboard_1.glb", Vector3(-12, 0, 16), 160.0],
		["res://assets/models/billboard_2.glb", Vector3(18, 0, 12), 250.0],
		["res://assets/models/billboard_3.glb", Vector3(-4, 0, -16), 10.0],
	]:
		var node := _model(board[0], board[1], board[2])
		node.visible = false
		_collider(board[1] + Vector3(0, 1.3, 0), Vector3(0.2, 2.6, 0.2))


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


func _kit_mesh(path: String, at: Vector3, yaw: float, scale: float) -> Node3D:
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	add_child(node)
	return node


func _shade_kit_unshaded(node: Node) -> void:
	# Night lighting drops the cream tank into the sky. Keep each surface color and read it unshaded.
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null:
			for i in mesh_node.mesh.get_surface_count():
				var src := mesh_node.get_active_material(i)
				if src is BaseMaterial3D:
					var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
					mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mat.emission_enabled = false
					mesh_node.set_surface_override_material(i, mat)
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		_shade_kit_unshaded(child)


func _model(path: String, at: Vector3, yaw: float) -> Node3D:
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	node.position = at
	node.rotation_degrees.y = yaw
	add_child(node)
	_apply_town_look(node)
	return node


func _place_arch(at: Vector3, yaw: float) -> void:
	# Lettered face looks toward +X at yaw 0. Yaw 270 turns that face toward the south street camera.
	var face_yaw := 270.0 if yaw == 0.0 else 90.0
	_landmark("res://assets/models/arch_tripo.glb", at, face_yaw, 7.2)


func _prefer_mesh_lods(node: Node) -> void:
	# Imported meshes already carry LODs. A modest bias recovers the night-street frame rate.
	if node is MeshInstance3D:
		(node as MeshInstance3D).lod_bias = 0.35
	for child in node.get_children():
		_prefer_mesh_lods(child)


func _landmark(path: String, at: Vector3, yaw: float, scale: float) -> Node3D:
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	add_child(node)
	_keep_landmark_look(node)
	return node


func _hide_block_statue(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_name := String(node.name)
		if mesh_name != "Stone" and mesh_name != "Water":
			(node as MeshInstance3D).visible = false
	for child in node.get_children():
		_hide_block_statue(child)


func _keep_landmark_look(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var src := mesh_node.get_active_material(0)
		if src is BaseMaterial3D:
			var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
			# Keep the plate colors. Night fog and emission were washing the diner pale.
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.emission_enabled = false
			mat.albedo_color = Color(1, 1, 1)
			mesh_node.material_override = mat
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		_keep_landmark_look(child)


func _shade_sky_mesh(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var src := mesh_node.material_override
		if src is BaseMaterial3D:
			var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mat.emission_enabled = true
			mat.albedo_color = Color(1, 1, 1)
			mat.emission_enabled = true
			mat.emission = Color(0.55, 0.52, 0.46)
			mat.emission_energy_multiplier = 0.28
			mat.emission_texture = mat.albedo_texture
			mesh_node.material_override = mat
	for child in node.get_children():
		_shade_sky_mesh(child)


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
		if kind == "LeafCard":
			mesh_node.material_override = _leaf_mat()
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif kind == "PosterMascot":
			var face_mat := _town_mat(kind, false).duplicate() as ShaderMaterial
			face_mat.set_shader_parameter("use_alpha", 1.0)
			mesh_node.material_override = face_mat
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mesh_node.material_override = _town_mat(kind)
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		_apply_town_look(child)


func _leaf_mat() -> ShaderMaterial:
	if _mats.has("LeafCard"):
		return _mats["LeafCard"]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/town_leaf.gdshader")
	mat.set_shader_parameter("leaf_tex", load("res://assets/textures/leaf_card.png"))
	mat.set_shader_parameter("tint", Color(0.42, 0.46, 0.3))
	mat.set_shader_parameter("shade_floor", 0.4)
	_mats["LeafCard"] = mat
	return mat


func _town_mat(kind: String, outlined := true) -> ShaderMaterial:
	var key := kind + ("" if outlined else "_flat")
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/town_toon.gdshader")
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
			mat.set_shader_parameter("albedo", Color(0.46, 0.4, 0.38))
		"Roof", "RoofSlate":
			_tex(mat, "res://assets/textures/roof_slate.png", 0.62)
			mat.set_shader_parameter("albedo", Color(0.42, 0.38, 0.4))
			mat.set_shader_parameter("sheen", 0.08)
		"Wood":
			_tex(mat, "res://assets/textures/wood.png", 0.7)
		"Stone":
			_tex(mat, "res://assets/textures/fountain_stone.png", 0.7)
			mat.set_shader_parameter("albedo", Color(0.62, 0.58, 0.52))
			mat.set_shader_parameter("sheen", 0.12)
			mat.set_shader_parameter("shade_floor", 0.2)
		"Metal":
			mat.set_shader_parameter("albedo", Color(0.62, 0.64, 0.66))
			mat.set_shader_parameter("rim_strength", 0.4)
		"Cream":
			mat.set_shader_parameter("albedo", Color(0.94, 0.89, 0.78))
			mat.set_shader_parameter("sheen", 0.16)
			mat.set_shader_parameter("rim_strength", 0.28)
		"Ink", "Letter":
			mat.set_shader_parameter("albedo", Color(0.045, 0.035, 0.032))
			mat.set_shader_parameter("shade_floor", 0.18)
			mat.set_shader_parameter("rim_strength", 0.22)
		"Water":
			mat.set_shader_parameter("albedo", Color(0.28, 0.42, 0.46))
			mat.set_shader_parameter("rim_strength", 0.35)
			mat.set_shader_parameter("shade_floor", 0.4)
			mat.set_shader_parameter("glow", 0.12)
		"PosterMilk":
			_poster(mat, "res://assets/art/ad-milk.jpg")
		"PosterBone":
			_poster(mat, "res://assets/art/ad-boneless.jpg")
		"PosterMascot":
			_poster(mat, "res://assets/textures/mascot_face.png")
			mat.set_shader_parameter("use_alpha", 1.0)
		"NightWall":
			_tex(mat, "res://assets/textures/night_wall.png", 0.55)
			mat.set_shader_parameter("albedo", Color(0.58, 0.5, 0.5))
			mat.set_shader_parameter("shade_floor", 0.2)
		"Neon":
			mat.set_shader_parameter("albedo", Color(0.85, 0.18, 0.2))
			mat.set_shader_parameter("glow", 1.4)
			mat.set_shader_parameter("shade_floor", 0.8)
		"Maroon":
			mat.set_shader_parameter("albedo", Color(0.46, 0.14, 0.15))
			mat.set_shader_parameter("shade_floor", 0.2)
			mat.set_shader_parameter("rim_strength", 0.22)
		"Glass":
			mat.set_shader_parameter("albedo", Color(1.0, 0.74, 0.4))
			mat.set_shader_parameter("rim_strength", 0.15)
			mat.set_shader_parameter("shade_floor", 0.42)
			mat.set_shader_parameter("glow", 0.46)
		"Glow":
			mat.set_shader_parameter("albedo", Color(1.0, 0.72, 0.34))
			mat.set_shader_parameter("shade_floor", 0.48)
			mat.set_shader_parameter("glow", 1.15)
		"Leaf":
			mat.set_shader_parameter("albedo", Color(0.28, 0.32, 0.2))
			mat.set_shader_parameter("shade_floor", 0.24)
		"Truck":
			mat.set_shader_parameter("albedo", Color(0.28, 0.2, 0.3))
			mat.set_shader_parameter("shade_floor", 0.2)
			mat.set_shader_parameter("rim_strength", 0.3)
			mat.set_shader_parameter("sheen", 0.42)
		"Accent":
			mat.set_shader_parameter("albedo", Color(0.58, 0.34, 0.32))
			mat.set_shader_parameter("sheen", 0.1)
		"Trim":
			mat.set_shader_parameter("albedo", Color(0.08, 0.065, 0.06))
			mat.set_shader_parameter("shade_floor", 0.16)
			mat.set_shader_parameter("rim_strength", 0.34)
			mat.set_shader_parameter("sheen", 0.2)
		_:
			mat.set_shader_parameter("albedo", Color(0.3, 0.26, 0.22))
	_mats[key] = mat
	return mat


func _poster(mat: ShaderMaterial, path: String) -> void:
	mat.set_shader_parameter("albedo", Color(1, 1, 1))
	mat.set_shader_parameter("albedo_tex", load(path))
	mat.set_shader_parameter("use_texture", 1.0)
	mat.set_shader_parameter("use_triplanar", 0.0)
	mat.set_shader_parameter("uv_scale", 1.0)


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
		_outline.set_shader_parameter("width", 0.03)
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
