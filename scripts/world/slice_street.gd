extends Node3D

## Small Pleasantville block for the vertical slice.
## Buildings, lamps, and props are imported meshes. The walkable street is a
## textured cobble plane so the player can move; it is not a blockout town.

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")

var spawn_points: Array[Vector3] = []
var team_spawns: Array = [[], []]
var pickup_points: Array[Vector3] = []
var target_spots: Array = []

# Wet-cobble lamp pools are authored for these lane positions.
const LAMP_SPOTS := [
	Vector3(-4.15, 0.0, 12.5),
	Vector3(4.15, 0.0, 12.5),
	Vector3(-4.15, 0.0, 6.2),
	Vector3(4.15, 0.0, 6.2),
	Vector3(-4.15, 0.0, 0.0),
	Vector3(4.15, 0.0, 0.0),
	Vector3(-4.15, 0.0, -6.2),
	Vector3(4.15, 0.0, -6.2),
	Vector3(-4.15, 0.0, -12.5),
	Vector3(4.15, 0.0, -12.5),
]


func build() -> void:
	_environment()
	_street()
	_place_block()
	_spawns()


func _environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	if ResourceLoader.exists("res://assets/textures/night_sky.png"):
		sky_mat.panorama = load("res://assets/textures/night_sky.png")
	sky.sky_material = sky_mat
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Night fill so street-facing walls and the stand-ins hold color between lamps.
	environment.ambient_light_color = Color(0.42, 0.38, 0.44)
	environment.ambient_light_energy = 0.86
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.24, 0.22, 0.28)
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.22
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.2
	environment.glow_enabled = false
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.94
	environment.adjustment_contrast = 1.06
	environment.adjustment_brightness = 1.08
	# Compatibility can draw SSAO poorly on software. Leave it off and let
	# lamp shadows and wet cobbles carry the night.
	environment.ssao_enabled = false
	env.environment = environment
	add_child(env)

	var moon := DirectionalLight3D.new()
	moon.name = "MoonLight"
	moon.rotation_degrees = Vector3(-38, -18, 0)
	moon.light_color = Color(0.78, 0.8, 0.95)
	moon.light_energy = 0.92
	moon.shadow_enabled = true
	moon.shadow_opacity = 0.7
	moon.directional_shadow_max_distance = 42.0
	add_child(moon)

	# Camera-facing fill. Facades look across the street, so moonlight alone
	# leaves the fronts black even after the lamp pools are raised.
	var fill := DirectionalLight3D.new()
	fill.name = "StreetFill"
	fill.rotation_degrees = Vector3(-22, 168, 0)
	fill.light_color = Color(0.72, 0.62, 0.5)
	fill.light_energy = 0.42
	fill.shadow_enabled = false
	add_child(fill)

	# Approved sculpted moon. Origin is centered, and yaw -70 turns the face
	# toward the spawn camera looking down the block.
	_sky_mesh("res://assets/models/moon_v2_tripo.glb", Vector3(-8.5, 21.5, -30.0), -70.0, 15.5)
	_sky_mesh("res://assets/models/ghost_tripo.glb", Vector3(12.4, 20.5, -18.0), 270.0, 8.4)


func _street() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Street"
	ground.collision_layer = 1
	ground.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(28.0, 0.4, 42.0)
	shape.shape = box
	shape.position = Vector3(0, -0.2, 0)
	ground.add_child(shape)
	add_child(ground)

	var cobble := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14.0, 40.0)
	cobble.mesh = plane
	var wet := ShaderMaterial.new()
	wet.shader = load("res://shaders/wet_cobble.gdshader")
	wet.set_shader_parameter("albedo_tex", load("res://assets/textures/wet_cobble.png"))
	wet.set_shader_parameter("wetness", 0.92)
	cobble.material_override = wet
	cobble.position = Vector3(0, 0.02, 0)
	add_child(cobble)

	# Carry the walk from the curb to the building fronts. The old strip stopped
	# short of the walls and left a bare band in a close street view.
	_sidewalk(Vector3(-10.15, 0.045, 0), Vector2(6.5, 40.0))
	_sidewalk(Vector3(10.15, 0.045, 0), Vector2(6.5, 40.0))
	# A raised curb separates the wet lane from the walk. Without it the spawn
	# view reads as two flat strips meeting at a seam.
	_curb(Vector3(-7.05, 0.07, 0))
	_curb(Vector3(7.05, 0.07, 0))


func _sidewalk(at: Vector3, size: Vector2) -> void:
	var walk := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	walk.mesh = plane
	# Compatibility flattens the old triplanar sidewalk into a tan wash.
	# World-space grain keeps the concrete readable from the street.
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sidewalk.gdshader")
	mat.set_shader_parameter("albedo_tex", load("res://assets/textures/sidewalk.png"))
	walk.material_override = mat
	walk.position = at
	add_child(walk)


func _curb(at: Vector3) -> void:
	var curb := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.28, 0.12, 40.0)
	curb.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.26, 0.24)
	mat.roughness = 0.86
	mat.metallic = 0.0
	curb.material_override = mat
	curb.position = at
	add_child(curb)



func _place_block() -> void:
	# Close the gaps in the spawn row with the same imported Pleasantville fronts.
	# Door and lit window face +X at yaw 0, toward the street from the left lots.
	_building("res://assets/models/blue_house_tripo.glb", Vector3(-12.3, 0, 13.6), 8.0, 0.0)
	_building("res://assets/models/blue_house_tripo.glb", Vector3(-12.4, 0, 8.8), 8.2, 0.0)
	_building("res://assets/models/night_facade_tripo.glb", Vector3(-12.5, 0, 5.4), 8.2, 90.0)
	_building("res://assets/models/night_facade_tripo.glb", Vector3(-12.6, 0, 1.2), 8.6, 90.0)
	_building("res://assets/models/shop_front_tripo.glb", Vector3(-12.3, 0, -3.6), 7.0, 90.0)
	_building("res://assets/models/diner.glb", Vector3(-12.2, 0, -8.4), 6.4, 90.0)
	_building("res://assets/models/shop_front_tripo.glb", Vector3(12.3, 0, 13.4), 7.2, -90.0)
	_building("res://assets/models/shop_front_tripo.glb", Vector3(12.4, 0, 9.6), 7.4, -90.0)
	_building("res://assets/models/night_facade_tripo.glb", Vector3(12.5, 0, 4.0), 8.2, -90.0)
	_building("res://assets/models/theatre.glb", Vector3(12.8, 0, -1.5), 9.2, -90.0)
	_building("res://assets/models/shop_front_tripo.glb", Vector3(12.3, 0, -6.6), 7.0, -90.0)
	# Right lot: yaw 180 turns the door toward -X, back to the street.
	_building("res://assets/models/blue_house_tripo.glb", Vector3(12.2, 0, -11.0), 7.6, 180.0)

	_prop("res://assets/models/arch_pole_tripo.glb", Vector3(-5.4, 0, -14.5), 7.2, 0.0, true)
	_prop("res://assets/models/arch_pole_tripo.glb", Vector3(5.4, 0, -14.5), 7.2, 0.0, true)
	# The span's box collider would fill the opening, so the arch stays visual.
	_prop("res://assets/models/arch_tripo.glb", Vector3(0, 0, -14.5), 7.6, 0.0, false)
	# Keep the statue off the walk lane. The combined street already jammed on this collider.
	_prop("res://assets/models/fountain_statue_tripo.glb", Vector3(7.2, 0, -10.2), 3.4, 180.0, true)
	_prop("res://assets/models/scaffold_tripo.glb", Vector3(9.6, 0, -15.6), 7.8, 18.0, true)
	_prop("res://assets/models/water_tower_v2_tripo.glb", Vector3(15.4, 0, -19.2), 11.0, 190.0)

	for spot in LAMP_SPOTS:
		_prop("res://assets/models/lamp_tripo.glb", spot, 4.6, 0.0)
		# One shadowed lamp is enough for the software renderer. The rest still light the walls.
		_lamp_light(spot + Vector3(0, 3.6, 0), spot.z == 12.5 and spot.x > 0.0)

	_wash(Vector3(-7.6, 4.4, 8.0), 2.3, 12.0)
	_wash(Vector3(7.6, 4.4, 6.5), 2.3, 12.0)
	_wash(Vector3(-7.6, 4.4, -2.0), 2.2, 12.0)
	_wash(Vector3(7.6, 4.6, -1.5), 2.4, 12.0)
	_wash(Vector3(-7.4, 4.2, -8.5), 2.0, 11.0)
	# Stand-ins sit in the open lane. A low fill keeps the imported bodies off black.
	_wash(Vector3(0.1, 2.6, 7.0), 2.1, 8.5, Color(0.92, 0.84, 0.72))

	# Sidestep ends near the left curb. Keep this trunk off that play view.
	_prop("res://assets/models/tree_tripo.glb", Vector3(-11.15, 0, 11.6), 5.4, 15.0)
	_prop("res://assets/models/tree_tripo.glb", Vector3(8.6, 0, 13.8), 5.2, -20.0)
	_prop("res://assets/models/tree_tripo.glb", Vector3(-8.4, 0, -12.8), 5.4, 25.0)
	_prop("res://assets/models/tree_tripo.glb", Vector3(8.6, 0, -15.4), 5.2, -30.0)
	_prop("res://assets/models/bench_tripo.glb", Vector3(-7.4, 0, 8.2), 1.05, 90.0)
	_prop("res://assets/models/bench_tripo.glb", Vector3(-7.4, 0, 4.0), 1.05, 90.0)
	# Near walks were empty in the spawn frame. Keep these off the lane and the sidestep.
	_prop("res://assets/models/bench_tripo.glb", Vector3(-7.55, 0, 14.4), 1.05, 90.0)
	_prop("res://assets/models/barrel_tripo.glb", Vector3(7.35, 0, 14.6), 1.0, -16.0)
	_prop("res://assets/models/crate_tripo.glb", Vector3(7.15, 0, 15.4), 0.82, 18.0)
	_prop("res://assets/models/cart_tripo.glb", Vector3(7.5, 0, 12.4), 1.7, -12.0)
	_prop("res://assets/models/cart_tripo.glb", Vector3(7.6, 0, 3.4), 1.6, -20.0)
	# Keep the cart off the shop front so a sidewalk facade view stays open.
	_prop("res://assets/models/cart_tripo.glb", Vector3(-8.6, 0, -11.6), 1.55, 16.0)
	_prop("res://assets/models/crate_tripo.glb", Vector3(7.2, 0, -5.0), 0.9, 12.0)
	_prop("res://assets/models/crate_tripo.glb", Vector3(7.0, 0, 7.4), 0.85, -8.0)
	_prop("res://assets/models/barrel_tripo.glb", Vector3(-7.3, 0, -4.6), 1.05, 0.0)
	_prop("res://assets/models/barrel_tripo.glb", Vector3(-6.6, 0, -5.3), 0.95, 40.0)
	_prop("res://assets/models/barrel_tripo.glb", Vector3(7.1, 0, -8.8), 1.0, 18.0)


func _building(path: String, at: Vector3, height: float, yaw: float) -> void:
	var node := _model(path, height)
	if node == null:
		return
	var seat := node.position.y
	node.position = Vector3(at.x, at.y + seat, at.z)
	node.rotation_degrees.y = yaw
	add_child(node)
	_collide(node)


func _prop(path: String, at: Vector3, height: float, yaw: float, solid := true) -> void:
	var node := _model(path, height)
	if node == null:
		return
	var seat := node.position.y
	node.position = Vector3(at.x, at.y + seat, at.z)
	node.rotation_degrees.y = yaw
	add_child(node)
	if solid and height >= 1.4:
		_collide(node)


func _model(path: String, height: float) -> Node3D:
	if not ResourceLoader.exists(path):
		push_warning("Slice is missing imported mesh %s" % path)
		return null
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	_matte(node)
	var bounds := _local_aabb(node)
	var tall := maxf(bounds.size.y, 0.001)
	var scale := height / tall
	node.scale = Vector3.ONE * scale
	# Seat the mesh on the street after scaling. Callers add this to the placed y.
	node.position.y = -bounds.position.y * scale
	return node


func _matte(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var src: Material = null
		if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			src = mesh_node.mesh.surface_get_material(0)
		if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
			var matte := ShaderMaterial.new()
			matte.shader = load("res://shaders/hero_matte.gdshader")
			matte.set_shader_parameter("albedo_tex", (src as BaseMaterial3D).albedo_texture)
			# The default floor crushes night walls. Keep the toon bands, and hold more of the lamp light.
			matte.set_shader_parameter("shade_floor", 0.5)
			mesh_node.material_override = matte
		elif src is BaseMaterial3D:
			var painted := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
			painted.roughness = 1.0
			painted.metallic = 0.0
			painted.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mesh_node.material_override = painted
	for child in node.get_children():
		_matte(child)


func _sky_mesh(path: String, at: Vector3, yaw: float, scale: float) -> void:
	if not ResourceLoader.exists(path):
		push_warning("Slice is missing imported mesh %s" % path)
		return
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	_shade_sky(node)
	add_child(node)


func _shade_sky(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var src: Material = mesh_node.mesh.surface_get_material(0) if mesh_node.mesh else null
		if src is BaseMaterial3D:
			var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
			# Keep the sculpted craters and face. A full unshaded glow washed the old moon into a disc.
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mat.albedo_color = Color(1, 1, 1)
			mat.emission_enabled = true
			mat.emission = Color(0.58, 0.54, 0.46)
			mat.emission_energy_multiplier = 0.24
			mat.emission_texture = mat.albedo_texture
			mesh_node.material_override = mat
	for child in node.get_children():
		_shade_sky(child)


func _aabb(node: Node) -> AABB:
	var boxes: Array[AABB] = []
	_collect_aabb(node, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		return AABB(Vector3.ZERO, Vector3.ONE)
	var merged := boxes[0]
	for i in range(1, boxes.size()):
		merged = merged.merge(boxes[i])
	return merged


func _collect_aabb(node: Node, parent_xform: Transform3D, boxes: Array[AABB], skip_root := false) -> void:
	var xform := parent_xform
	if node is Node3D and not skip_root:
		xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		boxes.append(xform * (node as MeshInstance3D).get_aabb())
	for child in node.get_children():
		_collect_aabb(child, xform, boxes)


func _collide(node: Node3D) -> void:
	# Local mesh bounds. The body rides the already scaled node.
	var bounds := _local_aabb(node)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(bounds.size.x, 0.2), maxf(bounds.size.y, 0.2), maxf(bounds.size.z, 0.2))
	shape.shape = box
	shape.position = bounds.position + bounds.size * 0.5
	body.add_child(shape)
	node.add_child(body)


func _local_aabb(root: Node3D) -> AABB:
	var boxes: Array[AABB] = []
	_collect_aabb(root, Transform3D.IDENTITY, boxes, true)
	if boxes.is_empty():
		return AABB(Vector3(-0.4, 0, -0.4), Vector3(0.8, 1.0, 0.8))
	var merged := boxes[0]
	for i in range(1, boxes.size()):
		merged = merged.merge(boxes[i])
	return merged


func _lamp_light(at: Vector3, cast_shadow: bool) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(1.0, 0.74, 0.4)
	lamp.light_energy = 5.8
	lamp.omni_range = 14.5
	lamp.omni_attenuation = 1.15
	# One shadowed lamp keeps the night readable. Extra shadows drop the software renderer.
	lamp.shadow_enabled = cast_shadow
	lamp.shadow_opacity = 0.62
	add_child(lamp)


func _wash(at: Vector3, energy: float, reach: float, color := Color(1.0, 0.78, 0.52)) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.05
	lamp.shadow_enabled = false
	add_child(lamp)


func _spawns() -> void:
	spawn_points = [Vector3(0, 0.1, 15.5), Vector3(0, 0.1, -4.0)]
	team_spawns = [[spawn_points[0]], [spawn_points[1]]]
	pickup_points = []
	# Closer than the far lane so the imported bodies read in the spawn shot.
	target_spots = [
		{"name": "REEL STAND-IN", "at": Vector3(-1.7, 0.0, 8.4), "move": false},
		{"name": "WALK-ON", "at": Vector3(1.9, 0.0, 5.6), "move": false},
	]
