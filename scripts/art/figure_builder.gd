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
		"SkinWarm":
			mat.set_shader_parameter("albedo", Color(0.86, 0.70, 0.54))
		"Ink", "Hair", "Boot", "Sock":
			mat.set_shader_parameter("albedo", Color(0.05, 0.045, 0.04))
			mat.set_shader_parameter("shade_floor", 0.16)
		"EyeWhite", "Tooth", "Glove", "Stripe", "Nurse":
			mat.set_shader_parameter("albedo", Color(0.95, 0.93, 0.86))
		"Shirt", "Cream", "PatchCloth", "Robot":
			mat.set_shader_parameter("albedo", Color(0.88, 0.84, 0.74))
		"Overall":
			mat.set_shader_parameter("albedo", Color(0.08, 0.075, 0.07))
			mat.set_shader_parameter("shade_floor", 0.18)
		"OverallBrown":
			mat.set_shader_parameter("albedo", Color(0.32, 0.23, 0.15))
		"Cape":
			mat.set_shader_parameter("albedo", Color(0.10, 0.09, 0.08))
		"Brass":
			mat.set_shader_parameter("albedo", Color(0.66, 0.50, 0.22))
			mat.set_shader_parameter("shade_floor", 0.32)
		"Copper":
			mat.set_shader_parameter("albedo", Color(0.50, 0.28, 0.14))
		"Cross":
			mat.set_shader_parameter("albedo", Color(0.72, 0.12, 0.12))
		"HexGlow":
			mat.set_shader_parameter("albedo", Color(0.62, 0.30, 0.82))
			mat.set_shader_parameter("shade_floor", 0.7)
		"Volt":
			mat.set_shader_parameter("albedo", Color(0.95, 0.78, 0.18))
			mat.set_shader_parameter("shade_floor", 0.65)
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
		var src: Material = null
		if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			src = mesh_node.mesh.surface_get_material(0)
		# A generated weapon keeps its sheet texture. Flat hero materials still
		# go through the toon lookup below.
		if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
			mesh_node.material_override = null
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		else:
			var kind := "Trim"
			if src != null and src.resource_name != "":
				kind = src.resource_name
			mesh_node.material_override = material_for(kind, outlined)
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child in node.get_children():
		apply_look(child, outlined)


static func _matte_hero(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var src: Material = null
		if mesh_node.material_override != null:
			src = mesh_node.material_override
		elif mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			src = mesh_node.mesh.surface_get_material(0)
		if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
			var matte := ShaderMaterial.new()
			matte.shader = load("res://shaders/hero_matte.gdshader")
			matte.set_shader_parameter("albedo_tex", (src as BaseMaterial3D).albedo_texture)
			mesh_node.material_override = matte
	for child in node.get_children():
		_matte_hero(child)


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
	_matte_hero(figure)
	# The sculpted bodies are one mesh. Death still has to keep a named head
	# and torso so the intact ragdoll stays a readable figure.
	if figure.find_child("Head", true, false) == null:
		var head := Node3D.new()
		head.name = "Head"
		head.position = Vector3(0, 1.64, 0)
		figure.add_child(head)
	if figure.find_child("Torso", true, false) == null:
		var torso := Node3D.new()
		torso.name = "Torso"
		torso.position = Vector3(0, 1.05, 0)
		figure.add_child(torso)
	# These bodies are closer to the sheets than the old primitives, and the
	# faces still miss. Keep the label until a later pass matches the sheets.
	if hero_name in ["Racket", "Patch", "Boiler", "Brute", "Smudge", "Hush", "Jinx", "Hex", "Static"]:
		var plate := Label3D.new()
		plate.name = "UnfinishedLabel"
		plate.text = "UNFINISHED"
		plate.font_size = 42
		plate.pixel_size = 0.006
		# Hex stands taller than the other unfinished bodies, so the plate sits above the hat.
		plate.position = Vector3(0, 2.48 if hero_name == "Hex" else 2.22, 0)
		plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plate.no_depth_test = true
		plate.modulate = Color(0.96, 0.9, 0.72)
		plate.outline_modulate = Color(0.05, 0.04, 0.03)
		plate.outline_size = 8
		var font: Font = load("res://assets/fonts/SpecialElite-Regular.ttf")
		if font:
			plate.font = font
		figure.add_child(plate)


static func add_viewmodel(camera: Camera3D, gun_name: String) -> Node3D:
	var gun := Node3D.new()
	gun.name = "ViewGun"
	gun.position = Vector3(0.22, -0.18, -0.38)
	gun.rotation_degrees = Vector3(4, 18, -4)
	camera.add_child(gun)
	var hero_name := _hero_from_camera(camera)
	var path := _viewmodel_path(hero_name, gun_name)
	# Racket's gun is the Tommy. Do not present another hero's viewmodel as his.
	if hero_name == "Racket":
		path = "res://assets/models/view_tommy.glb"
	if ResourceLoader.exists(path):
		var model := instance_model(path)
		model.name = "Weapon"
		# The practice range desaturates the frame. The Racketeer viewmodel
		# pushes gold, black, and ivory back up so they still read there.
		if path.ends_with("view_tommy.glb"):
			_grade_racketeer(model)
			_shade_tommy_hands(model)
			_shade_tommy_ivory(model)
			_shorten_tommy_sleeves(model)
			# The shared ViewGun yaw turns the imported tommy into a side
			# profile that fills the right of the frame. Yaw it back toward
			# the camera and seat it low on the right so the barrel, drum,
			# grip, and both gloves stay readable without covering the street.
			model.position = Vector3(0.09, -0.08, 0.02)
			model.rotation_degrees = Vector3(-6.0, -12.0, -6.0)
			model.scale = Vector3(0.76, 0.76, 0.76)
		elif path.ends_with("view_patch.glb") or path.ends_with("view_static.glb") or path.ends_with("view_hex.glb") or path.ends_with("view_scatter.glb") or path.ends_with("view_sprayer.glb"):
			_matte_hero(model)
		# Installed viewmodels face Godot -Z, the camera forward.
		gun.add_child(model)
		var motion: Node3D = load("res://scripts/art/viewmodel_motion.gd").new()
		motion.name = "Motion"
		model.add_child(motion)
		motion.setup(gun_name)
	else:
		_fallback_viewmodel(gun, gun_name)
	var flash := Sprite3D.new()
	flash.name = "Muzzle"
	flash.texture = load("res://assets/fx/muzzle.png")
	flash.pixel_size = 0.00072
	if Game.mode == Game.Mode.SLICE:
		flash.pixel_size = 0.00040
	var muzzle := gun.find_child("Muzzle", true, false)
	if muzzle is Node3D and muzzle != flash:
		flash.position = gun.to_local((muzzle as Node3D).global_position)
	else:
		flash.position = Vector3(0, 0.02, -0.5)
	flash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flash.modulate = Color(1, 0.94, 0.68, 0)
	flash.no_depth_test = true
	gun.add_child(flash)
	_light_viewmodel(camera, gun)
	return gun


static func _light_viewmodel(camera: Camera3D, gun: Node3D) -> void:
	# Night ambient leaves the first-person gun nearly black. Light only the
	# viewmodel so the street stays dark and the gun stays readable.
	_set_visual_layer(gun, 2)
	camera.cull_mask |= 1 | 2
	var lamp := OmniLight3D.new()
	lamp.name = "ViewLight"
	lamp.light_cull_mask = 2
	lamp.light_energy = 1.35
	lamp.light_color = Color(1.0, 0.94, 0.84)
	lamp.omni_range = 2.4
	lamp.shadow_enabled = false
	lamp.position = Vector3(0.05, 0.08, 0.12)
	# The tommy gloves are untextured. A softer lamp keeps the fingers
	# from washing out to flat white on the night street.
	if _hero_from_camera(camera) == "Racket":
		lamp.light_energy = 0.58
		lamp.omni_range = 1.8
		lamp.position = Vector3(-0.14, 0.16, 0.18)
	camera.add_child(lamp)


static func _set_visual_layer(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layer
	for child in node.get_children():
		_set_visual_layer(child, layer)


static func _shade_tommy_hands(node: Node) -> void:
	# Glove and cuff meshes have no albedo texture. The flat grade turns
	# the finger spheres into pale blobs. Toon bands keep the imported
	# hand shapes readable. Sleeves keep their pinstripe texture.
	if node is MeshInstance3D and str(node.name).begins_with("Hand") and not str(node.name).ends_with("Sleeve"):
		var mesh_node := node as MeshInstance3D
		var shaded := ShaderMaterial.new()
		shaded.shader = load("res://shaders/view_glove.gdshader")
		var cuff := str(node.name).ends_with("Cuff")
		shaded.set_shader_parameter("albedo", Color(0.74, 0.70, 0.60) if cuff else Color(0.64, 0.60, 0.50))
		# Finger spheres are about 0.012 across. The character outline
		# width of 0.014 swallows them into one pale blob. A hairline
		# ink edge keeps the joints separate without merging the hand.
		var ink := outline_mat().duplicate() as ShaderMaterial
		ink.set_shader_parameter("width", 0.0016)
		shaded.next_pass = ink
		mesh_node.material_override = shaded
	for child in node.get_children():
		_shade_tommy_hands(child)


static func _shade_tommy_ivory(node: Node) -> void:
	# The ivory grip sheet is nearly white. Under the viewmodel lamp it
	# floods the fingers and reads as a pale hand blob. A shaded cream
	# keeps the imported grip while the wrapped fingers stay visible.
	if node is MeshInstance3D and str(node.name) == "IvoryGrips":
		var mesh_node := node as MeshInstance3D
		var shaded := ShaderMaterial.new()
		shaded.shader = load("res://shaders/view_glove.gdshader")
		shaded.set_shader_parameter("albedo", Color(0.78, 0.72, 0.56))
		var ink := outline_mat().duplicate() as ShaderMaterial
		ink.set_shader_parameter("width", 0.003)
		shaded.next_pass = ink
		mesh_node.material_override = shaded
	for child in node.get_children():
		_shade_tommy_ivory(child)


static func _shorten_tommy_sleeves(model: Node3D) -> void:
	# The imported sleeves hang well below the grip and cover the street.
	# Scale the existing sleeve meshes up toward the cuff. The gun stays.
	for sleeve_name in ["HandLSleeve", "HandRSleeve"]:
		var sleeve := model.find_child(sleeve_name, true, false)
		if sleeve is Node3D:
			(sleeve as Node3D).scale = Vector3(1.0, 0.22, 1.0)


static func _grade_racketeer(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var src: Material = null
		if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			src = mesh_node.mesh.surface_get_material(0)
		var graded := ShaderMaterial.new()
		graded.shader = load("res://shaders/viewmodel.gdshader")
		if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
			graded.set_shader_parameter("albedo_tex", (src as BaseMaterial3D).albedo_texture)
			graded.set_shader_parameter("use_texture", 1.0)
		elif src is BaseMaterial3D:
			graded.set_shader_parameter("flat_color", (src as BaseMaterial3D).albedo_color)
			graded.set_shader_parameter("use_texture", 0.0)
		mesh_node.material_override = graded
	for child in node.get_children():
		_grade_racketeer(child)


static func _hero_from_camera(camera: Camera3D) -> String:
	var node: Node = camera
	while node != null:
		if node.get("hero_name") != null:
			return str(node.hero_name)
		node = node.get_parent()
	return ""


static func _viewmodel_path(hero_name: String, gun_name: String) -> String:
	var named := "res://assets/models/view_%s.glb" % hero_name.to_lower()
	if hero_name in ["Patch", "Hex", "Static", "Hush"] and ResourceLoader.exists(named):
		return named
	return "res://assets/models/view_%s.glb" % gun_name


static func _fallback_viewmodel(gun: Node3D, gun_name: String) -> void:
	_gun_part(gun, "Receiver", Vector3(0, 0.01, 0.02), Vector3(0.078, 0.1, 0.36), "Metal")
	_barrel(gun, Vector3(0, 0.02, -0.3), 0.022, 0.34)
	_gun_part(gun, "Stock", Vector3(0, -0.005, 0.3), Vector3(0.055, 0.08, 0.22), "Wood")
	_gun_part(gun, "Grip", Vector3(0, -0.11, 0.1), Vector3(0.042, 0.13, 0.055), "Wood")
	if gun_name == "scatter":
		_gun_part(gun, "Pump", Vector3(0, -0.035, -0.16), Vector3(0.06, 0.055, 0.14), "Wood")
	elif gun_name == "needle":
		_gun_part(gun, "Scope", Vector3(0, 0.1, -0.04), Vector3(0.028, 0.028, 0.16), "Trim")
	elif gun_name == "sprayer":
		_gun_part(gun, "Tank", Vector3(0.05, -0.02, 0.02), Vector3(0.05, 0.08, 0.16), "Metal")
	else:
		_drum(gun)
	_glove(gun, "HandR", Vector3(0.015, -0.09, 0.12), Vector3(0.07, 0.055, 0.09))
	_glove(gun, "HandL", Vector3(-0.02, -0.055, -0.12), Vector3(0.065, 0.05, 0.08))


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
