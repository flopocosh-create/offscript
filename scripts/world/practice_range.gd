extends Node3D

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")
const DebrisPoolScript := preload("res://scripts/combat/debris_pool.gd")
const DestructibleScript := preload("res://scripts/combat/destructible.gd")
const PlatformScript := preload("res://scripts/combat/moving_platform.gd")

var spawn_points: Array[Vector3] = []
var team_spawns: Array = [[], []]
var pickup_points: Array[Vector3] = []
var target_spots: Array = []
var debris_pool: Node3D
var moving_platform: AnimatableBody3D

func build() -> void:
	_environment()
	_ground()
	_lane()
	_course()
	_spawns()


func _environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.34, 0.36, 0.38)
	sky_mat.sky_horizon_color = Color(0.78, 0.75, 0.68)
	sky_mat.ground_bottom_color = Color(0.28, 0.26, 0.23)
	sky_mat.ground_horizon_color = Color(0.64, 0.61, 0.54)
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.6, 0.55)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.4
	environment.adjustment_contrast = 1.06
	environment.adjustment_brightness = 1.05
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 20, 0)
	sun.light_energy = 1.05
	sun.shadow_enabled = Settings.graphics_quality > 0
	add_child(sun)


func _ground() -> void:
	_collider(Vector3(0, -0.5, 0), Vector3(70, 1, 70), "floor")
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(70, 70)
	mesh.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	mat.set_shader_parameter("albedo", Color(0.76, 0.72, 0.64))
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/sidewalk.png"))
	mat.set_shader_parameter("use_texture", 1.0)
	mat.set_shader_parameter("uv_scale", 10.0)
	mesh.material_override = mat
	add_child(mesh)
	_wall(Vector3(0, 2, -32), Vector3(70, 4, 1), "Wall", "wall")
	_wall(Vector3(0, 2, 32), Vector3(70, 4, 1), "Wall", "wall")
	_wall(Vector3(-32, 2, 0), Vector3(1, 4, 70), "Wall", "wall")
	_wall(Vector3(32, 2, 0), Vector3(1, 4, 70), "Wall", "wall")


func _lane() -> void:
	# A wall between the firing line and the hidden target proves shots stop on cover.
	_wall(Vector3(-6, 1.5, -4), Vector3(4.5, 3.0, 0.4), "Wood", "wood")
	_label(Vector3(-6, 3.4, -4), "WALL TEST\nNO DAMAGE BEHIND", 22)
	_label(Vector3(0, 4.2, -28), "PRACTICE RANGE", 36)
	_label(Vector3(0, 0.2, -8), "8M", 16)
	_label(Vector3(4.8, 0.2, -14), "14M", 16)
	_label(Vector3(-3, 0.2, -22), "22M", 16)
	target_spots = [
		{"name": "NEAR", "at": Vector3(0, 0, -8), "move": false},
		{"name": "MID", "at": Vector3(4, 0, -14), "move": false},
		{"name": "FAR", "at": Vector3(-3, 0, -22), "move": false},
		{"name": "MOVER", "at": Vector3(8, 0, -12), "move": true},
		{"name": "BEHIND WALL", "at": Vector3(-6, 0, -8), "move": false},
	]
	pickup_points.append(Vector3(3, 0.4, 6))
	_model("res://assets/models/lamp.glb", Vector3(-10, 0, 4), 0.0)
	_model("res://assets/models/bench.glb", Vector3(10, 0, 6), 0.0)
	_model("res://assets/models/fence.glb", Vector3(-14, 0, -2), 90.0)
	_model("res://assets/models/fence.glb", Vector3(14, 0, -2), 90.0)
	_bay(Vector3(0, 0, 11))
	for z in [-8.0, -14.0, -22.0]:
		_stripe(Vector3(0, 0.03, z), Vector3(18, 0.02, 0.08))


func _bay(at: Vector3) -> void:
	_wall(at + Vector3(0, 1.4, 1.2), Vector3(8.0, 2.8, 0.3), "Wall", "wall")
	_wall(at + Vector3(-4.0, 1.4, -0.4), Vector3(0.3, 2.8, 3.2), "Wall", "wall")
	_wall(at + Vector3(4.0, 1.4, -0.4), Vector3(0.3, 2.8, 3.2), "Wall", "wall")
	var roof := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(8.4, 0.18, 3.6)
	roof.mesh = box
	roof.material_override = FigureBuilder.material_for("Roof")
	roof.position = at + Vector3(0, 2.9, -0.2)
	add_child(roof)


func _stripe(at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.78, 0.72, 0.58)
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)


func _course() -> void:
	debris_pool = DebrisPoolScript.new()
	debris_pool.name = "DebrisPool"
	add_child(debris_pool)
	_stairs(Vector3(12.5, 0, 4.5))
	_slope(Vector3(-13.0, 0, 3.5), 22.0)
	_platform(Vector3(16.5, 1.15, -6.0))
	_bottle(Vector3(-17.15, 0.0, 2.15))
	_crate(Vector3(-16.5, 0.0, 2.1))
	_window(Vector3(-15.4, 0.0, -1.4))
	_label(Vector3(12.5, 2.6, 4.5), "STAIRS", 18)
	_label(Vector3(-13.0, 2.4, 3.5), "SLOPE", 18)
	_label(Vector3(16.5, 2.8, -6.0), "LIFT", 18)
	_label(Vector3(-16.2, 2.3, 1.4), "PROPS", 18)


func _stairs(at: Vector3) -> void:
	for i in 6:
		var height := 0.18 * float(i + 1)
		var step_at := at + Vector3(0, height * 0.5, -0.38 * float(i))
		_wall(step_at, Vector3(2.2, height, 0.4), "Wood", "wood")
	_wall(at + Vector3(-1.18, 0.62, -0.95), Vector3(0.1, 1.24, 2.3), "Wood", "wood")
	_wall(at + Vector3(1.18, 0.62, -0.95), Vector3(0.1, 1.24, 2.3), "Wood", "wood")


func _slope(at: Vector3, degrees: float) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.6, 0.22, 5.4)
	mesh.mesh = box
	mesh.material_override = FigureBuilder.material_for("Wood")
	mesh.position = at + Vector3(0, 0.7, 0)
	mesh.rotation_degrees.x = degrees
	add_child(mesh)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.set_meta("surface", "wood")
	body.position = mesh.position
	body.rotation_degrees.x = degrees
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	body.add_child(shape)
	add_child(body)


func _platform(at: Vector3) -> void:
	moving_platform = PlatformScript.new()
	moving_platform.name = "Lift"
	add_child(moving_platform)
	moving_platform.setup(at)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.8, 0.22, 2.8)
	mesh.mesh = box
	mesh.material_override = FigureBuilder.material_for("Metal")
	moving_platform.add_child(mesh)
	for offset in [Vector3(0, 0.16, 1.32), Vector3(0, 0.16, -1.32), Vector3(1.32, 0.16, 0), Vector3(-1.32, 0.16, 0)]:
		var rail := MeshInstance3D.new()
		var rail_box := BoxMesh.new()
		rail_box.size = Vector3(2.8 if abs(offset.z) > 0.1 else 0.08, 0.12, 2.8 if abs(offset.x) > 0.1 else 0.08)
		rail.mesh = rail_box
		rail.material_override = FigureBuilder.material_for("Trim")
		rail.position = offset
		moving_platform.add_child(rail)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	moving_platform.add_child(shape)


func _bottle(at: Vector3) -> void:
	var prop := _prop_body(at + Vector3(0, 0.46, 0), 16.0, Color(0.18, 0.28, 0.2), "BOTTLE")
	prop.set_meta("surface", "glass")
	var glass := _glass_mat(Color(0.22, 0.42, 0.28))
	var dark := _glass_mat(Color(0.12, 0.22, 0.16))
	_prop_mesh_mat(prop, _cyl(0.13, 0.05), Vector3(0, -0.4, 0), dark)
	_prop_mesh_mat(prop, _taper(0.125, 0.12, 0.5), Vector3(0, -0.12, 0), glass)
	_prop_mesh_mat(prop, _taper(0.055, 0.12, 0.16), Vector3(0, 0.2, 0), glass)
	_prop_mesh_mat(prop, _cyl(0.048, 0.2), Vector3(0, 0.36, 0), glass)
	_prop_mesh_mat(prop, _cyl(0.062, 0.035), Vector3(0, 0.47, 0), dark)
	_prop_mesh_mat(prop, _cyl(0.05, 0.04), Vector3(0, 0.5, 0), FigureBuilder.material_for("Trim", false))
	_prop_mesh_mat(prop, _box(Vector3(0.16, 0.14, 0.02)), Vector3(0, -0.1, 0.12), FigureBuilder.material_for("Wood", false))
	_prop_shape(prop, Vector3(0.28, 0.96, 0.28))


func _crate(at: Vector3) -> void:
	var prop := _prop_body(at + Vector3(0, 0.42, 0), 28.0, Color(0.55, 0.4, 0.26), "CRATE")
	prop.set_meta("surface", "wood")
	var wood := FigureBuilder.material_for("Wood", false)
	var trim := FigureBuilder.material_for("Trim", false)
	var metal := FigureBuilder.material_for("Metal", false)
	_prop_mesh_mat(prop, _box(Vector3(0.7, 0.68, 0.7)), Vector3.ZERO, wood)
	_prop_mesh_mat(prop, _box(Vector3(0.74, 0.05, 0.74)), Vector3(0, 0.36, 0), wood)
	for y in [-0.22, 0.0, 0.22]:
		_prop_mesh_mat(prop, _box(Vector3(0.72, 0.025, 0.72)), Vector3(0, y, 0), trim)
	for xz in [Vector3(0.34, 0, 0.34), Vector3(0.34, 0, -0.34), Vector3(-0.34, 0, 0.34), Vector3(-0.34, 0, -0.34)]:
		_prop_mesh_mat(prop, _box(Vector3(0.07, 0.72, 0.07)), xz, trim)
	_prop_mesh_mat(prop, _box(Vector3(0.76, 0.045, 0.08)), Vector3(0, 0.18, 0.34), metal)
	_prop_mesh_mat(prop, _box(Vector3(0.76, 0.045, 0.08)), Vector3(0, -0.18, 0.34), metal)
	_prop_mesh_mat(prop, _box(Vector3(0.08, 0.045, 0.76)), Vector3(0.34, 0.18, 0), metal)
	_prop_mesh_mat(prop, _box(Vector3(0.08, 0.045, 0.76)), Vector3(-0.34, -0.18, 0), metal)
	_prop_shape(prop, Vector3(0.76, 0.78, 0.76))


func _window(at: Vector3) -> void:
	var prop := _prop_body(at + Vector3(0, 1.28, 0), 18.0, Color(0.55, 0.62, 0.64), "WINDOW")
	prop.set_meta("surface", "glass")
	var wood := FigureBuilder.material_for("Wood", false)
	var glass := _glass_mat(Color(0.62, 0.74, 0.78))
	var trim := FigureBuilder.material_for("Trim", false)
	_prop_mesh_mat(prop, _box(Vector3(1.92, 0.12, 0.14)), Vector3(0, 0.86, 0), wood)
	_prop_mesh_mat(prop, _box(Vector3(2.04, 0.1, 0.22)), Vector3(0, -0.9, 0.02), wood)
	_prop_mesh_mat(prop, _box(Vector3(0.12, 1.72, 0.14)), Vector3(-0.9, 0, 0), wood)
	_prop_mesh_mat(prop, _box(Vector3(0.12, 1.72, 0.14)), Vector3(0.9, 0, 0), wood)
	_prop_mesh_mat(prop, _box(Vector3(0.06, 1.6, 0.08)), Vector3.ZERO, wood)
	_prop_mesh_mat(prop, _box(Vector3(1.68, 0.06, 0.08)), Vector3.ZERO, wood)
	for pane in [Vector3(-0.42, 0.4, 0.01), Vector3(0.42, 0.4, 0.01), Vector3(-0.42, -0.4, 0.01), Vector3(0.42, -0.4, 0.01)]:
		_prop_mesh_mat(prop, _box(Vector3(0.76, 0.72, 0.03)), pane, glass)
		_prop_mesh_mat(prop, _box(Vector3(0.18, 0.03, 0.01)), pane + Vector3(-0.18, 0.16, 0.02), trim)
	_prop_shape(prop, Vector3(1.92, 1.82, 0.16))


func _prop_body(at: Vector3, p_health: float, tint: Color, label: String) -> StaticBody3D:
	var prop: StaticBody3D = DestructibleScript.new()
	prop.name = label
	prop.position = at
	add_child(prop)
	prop.setup(p_health, tint, debris_pool)
	return prop


func _prop_mesh(prop: Node3D, mesh: Mesh, at: Vector3, tint: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	_prop_mesh_mat(prop, mesh, at, mat)


func _prop_mesh_mat(prop: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	prop.add_child(node)


func _glass_mat(color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("shade_floor", 0.42)
	mat.set_shader_parameter("rim_strength", 0.7)
	return mat


func _prop_shape(prop: Node3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	prop.add_child(shape)


func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


func _cyl(radius: float, height: float) -> CylinderMesh:
	return _taper(radius, radius, height)


func _taper(top: float, bottom: float, height: float) -> CylinderMesh:
	var cyl := CylinderMesh.new()
	cyl.top_radius = top
	cyl.bottom_radius = bottom
	cyl.height = height
	return cyl


func _destructible(at: Vector3, size: Vector3, p_health: float, tint: Color, label: String) -> void:
	var prop: StaticBody3D = DestructibleScript.new()
	prop.name = label
	prop.position = at
	add_child(prop)
	prop.setup(p_health, tint, debris_pool)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mesh.material_override = mat
	prop.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	prop.add_child(shape)


func _spawns() -> void:
	spawn_points = [Vector3(0, 0.2, 10), Vector3(0, 0.2, -10)]
	team_spawns = [[spawn_points[0]], [spawn_points[1]]]


func _wall(at: Vector3, size: Vector3, kind: String, surface := "") -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = FigureBuilder.material_for(kind)
	mesh.position = at
	add_child(mesh)
	var tag := surface if surface != "" else ("wood" if kind == "Wood" else "wall")
	_collider(at, size, tag)


func _collider(at: Vector3, size: Vector3, surface := "wall") -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.set_meta("surface", surface)
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _model(path: String, at: Vector3, yaw: float) -> void:
	var node := FigureBuilder.instance_model(path)
	node.position = at
	node.rotation_degrees.y = yaw
	add_child(node)


func _label(at: Vector3, text: String, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.modulate = Color(0.08, 0.08, 0.08)
	label.outline_modulate = Color(0.93, 0.9, 0.82)
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	var font: Font = load("res://assets/fonts/SpecialElite-Regular.ttf")
	if font:
		label.font = font
	add_child(label)
