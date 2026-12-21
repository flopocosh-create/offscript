extends RefCounted

static var _outline: ShaderMaterial
static var _mats: Dictionary = {}


static func material_for(kind: String, outlined := true) -> ShaderMaterial:
	var key := kind + ("" if outlined else "_flat")
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	if outlined and Settings.graphics_quality > 0:
		mat.next_pass = outline_mat()
	match kind:
		"Wall":
			_tex(mat, Color(0.78, 0.74, 0.66), "res://assets/textures/clapboard.png", 1.35)
		"Roof":
			_tex(mat, Color(0.55, 0.52, 0.48), "res://assets/textures/shingles.png", 1.8)
		"Suit":
			_tex(mat, Color(0.55, 0.55, 0.56), "res://assets/textures/pinstripe.png", 2.6)
		"Wood":
			_tex(mat, Color(0.72, 0.58, 0.42), "res://assets/textures/wood.png", 1.6)
		"Skin":
			mat.set_shader_parameter("albedo", Color(0.84, 0.8, 0.72))
		"Metal":
			mat.set_shader_parameter("albedo", Color(0.42, 0.41, 0.39))
			mat.set_shader_parameter("shade_floor", 0.28)
		"Glass":
			mat.set_shader_parameter("albedo", Color(0.38, 0.4, 0.42))
			mat.set_shader_parameter("rim_strength", 0.55)
		"Glow":
			mat.set_shader_parameter("albedo", Color(0.95, 0.9, 0.72))
			mat.set_shader_parameter("shade_floor", 0.85)
		"Leaf":
			mat.set_shader_parameter("albedo", Color(0.3, 0.3, 0.28))
		"Accent":
			mat.set_shader_parameter("albedo", Color(0.5, 0.14, 0.12))
		"Trim":
			mat.set_shader_parameter("albedo", Color(0.07, 0.07, 0.07))
			mat.set_shader_parameter("shade_floor", 0.18)
		_:
			mat.set_shader_parameter("albedo", Color(0.12, 0.12, 0.12))
	_mats[key] = mat
	return mat


static func _tex(mat: ShaderMaterial, color: Color, path: String, scale: float) -> void:
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("albedo_tex", load(path))
	mat.set_shader_parameter("use_texture", 1.0)
	mat.set_shader_parameter("uv_scale", scale)


static func outline_mat() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = load("res://shaders/outline.gdshader")
		_outline.set_shader_parameter("width", 0.018)
	return _outline


static func apply_look(node: Node, outlined := true) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var kind := "Trim"
		if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			var src := mesh_node.mesh.surface_get_material(0)
			if src != null and src.resource_name != "":
				kind = src.resource_name
		mesh_node.material_override = material_for(kind, outlined)
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		apply_look(child, outlined)


static func instance_model(path: String) -> Node3D:
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	apply_look(node)
	return node


static func add_hero(parent: Node3D, hero_name: String) -> void:
	var path := "res://assets/models/%s.glb" % hero_name.to_lower()
	if not ResourceLoader.exists(path):
		path = "res://assets/models/racket.glb"
	var figure := instance_model(path)
	figure.name = "Figure"
	parent.add_child(figure)


static func add_viewmodel(camera: Camera3D, gun_name: String) -> Node3D:
	var gun := Node3D.new()
	gun.name = "ViewGun"
	gun.position = Vector3(0.22, -0.18, -0.38)
	gun.rotation_degrees = Vector3(4, 18, -4)
	camera.add_child(gun)
	_gun_part(gun, "Receiver", Vector3(0, 0.01, 0.02), Vector3(0.078, 0.1, 0.36), "Metal")
	_gun_part(gun, "TopRail", Vector3(0, 0.07, -0.02), Vector3(0.03, 0.025, 0.28), "Trim")
	_barrel(gun, Vector3(0, 0.02, -0.3), 0.022, 0.34)
	_gun_part(gun, "Stock", Vector3(0, -0.005, 0.3), Vector3(0.055, 0.08, 0.22), "Wood")
	_gun_part(gun, "Grip", Vector3(0, -0.11, 0.1), Vector3(0.042, 0.13, 0.055), "Wood")
	_gun_part(gun, "Guard", Vector3(0, -0.055, 0.02), Vector3(0.03, 0.012, 0.08), "Trim")
	_gun_part(gun, "Sight", Vector3(0, 0.09, -0.42), Vector3(0.012, 0.04, 0.012), "Trim")
	if gun_name == "scatter":
		_gun_part(gun, "Pump", Vector3(0, -0.035, -0.16), Vector3(0.06, 0.055, 0.14), "Wood")
		_barrel(gun, Vector3(0, 0.045, -0.28), 0.016, 0.3)
	elif gun_name == "needle":
		_gun_part(gun, "Scope", Vector3(0, 0.1, -0.04), Vector3(0.028, 0.028, 0.16), "Trim")
		_barrel(gun, Vector3(0, 0.02, -0.36), 0.014, 0.42)
	elif gun_name == "sprayer":
		_gun_part(gun, "Tank", Vector3(0.05, -0.02, 0.02), Vector3(0.05, 0.08, 0.16), "Metal")
	else:
		_drum(gun)
		_gun_part(gun, "Foregrip", Vector3(0, -0.07, -0.14), Vector3(0.03, 0.08, 0.03), "Wood")
	_glove(gun, "HandR", Vector3(0.015, -0.09, 0.12), Vector3(0.07, 0.055, 0.09))
	_glove(gun, "HandL", Vector3(-0.02, -0.055, -0.12), Vector3(0.065, 0.05, 0.08))
	_sleeve(gun, Vector3(0.04, -0.16, 0.22))
	# Mesh flash only. A textured sprite of muzzle.jpg is an opaque black card.
	var flash := Node3D.new()
	flash.name = "Muzzle"
	flash.position = Vector3(0, 0.02, -0.5)
	flash.visible = false
	gun.add_child(flash)
	_flash_spike(flash, Vector3(0.0, 0.0, 0.0), Vector3(0.012, 0.012, 0.055))
	_flash_spike(flash, Vector3(0.0, 0.0, 0.0), Vector3(0.055, 0.012, 0.012))
	_flash_spike(flash, Vector3(0.0, 0.0, 0.0), Vector3(0.012, 0.055, 0.012))
	return gun


static func _flash_spike(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.93, 0.72)
	mesh.material_override = mat
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


static func _gun_part(parent: Node3D, part_name: String, at: Vector3, size: Vector3, kind: String) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = part_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material_for(kind, false)
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


static func _barrel(parent: Node3D, at: Vector3, radius: float, length: float) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "Barrel"
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = length
	mesh.mesh = cyl
	mesh.material_override = material_for("Metal", false)
	mesh.rotation_degrees = Vector3(90, 0, 0)
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


static func _drum(parent: Node3D) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "Drum"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.075
	cyl.bottom_radius = 0.075
	cyl.height = 0.055
	mesh.mesh = cyl
	mesh.material_override = material_for("Metal", false)
	mesh.rotation_degrees = Vector3(0, 0, 90)
	mesh.position = Vector3(0, -0.055, -0.02)
	parent.add_child(mesh)


static func _glove(parent: Node3D, part_name: String, at: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = part_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material_for("Skin", false)
	mesh.position = at
	parent.add_child(mesh)


static func _sleeve(parent: Node3D, at: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "Sleeve"
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.07, 0.16)
	mesh.mesh = box
	mesh.material_override = material_for("Suit", false)
	mesh.position = at
	parent.add_child(mesh)


static func animate_figure(figure: Node3D, speed: float, time: float, firing: bool, stride := false) -> void:
	if figure == null:
		return
	var amount := clampf(speed / 7.0, 0.0, 1.0)
	var swing := sin(time * (11.0 if stride else 8.5)) * amount * 0.62
	var arm_l := figure.find_child("ArmL", true, false)
	var arm_r := figure.find_child("ArmR", true, false)
	var leg_l := figure.find_child("LegL", true, false)
	var leg_r := figure.find_child("LegR", true, false)
	if arm_l:
		arm_l.rotation.x = swing
	if arm_r:
		arm_r.rotation.x = -swing * 0.25 + (-0.85 if firing else -0.2)
	if leg_l:
		leg_l.rotation.x = -swing
	if leg_r:
		leg_r.rotation.x = swing
	var head := figure.find_child("Head", true, false)
	if head:
		head.rotation.y = sin(time * 1.4) * 0.04
