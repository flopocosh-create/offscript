extends RefCounted

static var _outline: ShaderMaterial
static var _ink_cache: Dictionary = {}


static func toon(color: Color, shade := 0.4) -> ShaderMaterial:
	var key := "%s_%.2f" % [color.to_html(), shade]
	if _ink_cache.has(key):
		return _ink_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("shade_floor", shade)
	mat.next_pass = outline_mat()
	_ink_cache[key] = mat
	return mat


static func outline_mat() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = load("res://shaders/outline.gdshader")
		_outline.set_shader_parameter("width", 0.045)
	return _outline


static func mesh_instance(mesh: Mesh, color: Color, parent: Node, pos: Vector3, scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = toon(color)
	mi.position = pos
	mi.scale = scale
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func add_racket(parent: Node3D, suit: Color, accent: Color) -> void:
	# World body. Local first-person hides this and uses the viewmodel instead.
	var root := Node3D.new()
	root.name = "Figure"
	parent.add_child(root)

	var torso := CapsuleMesh.new()
	torso.radius = 0.28
	torso.height = 1.05
	mesh_instance(torso, suit, root, Vector3(0, 1.05, 0))

	var head := SphereMesh.new()
	head.radius = 0.28
	head.height = 0.52
	mesh_instance(head, Color(0.86, 0.84, 0.8), root, Vector3(0, 1.72, 0), Vector3(1.05, 0.95, 1.0))

	var snout := SphereMesh.new()
	snout.radius = 0.12
	snout.height = 0.22
	mesh_instance(snout, Color(0.9, 0.88, 0.84), root, Vector3(0, 1.64, -0.26), Vector3(1.3, 0.7, 1.4))

	var eye_l := SphereMesh.new()
	eye_l.radius = 0.055
	eye_l.height = 0.1
	mesh_instance(eye_l, Color(0.05, 0.05, 0.05), root, Vector3(-0.09, 1.76, -0.22))
	mesh_instance(eye_l, Color(0.05, 0.05, 0.05), root, Vector3(0.09, 1.76, -0.22))

	var brim := CylinderMesh.new()
	brim.top_radius = 0.38
	brim.bottom_radius = 0.38
	brim.height = 0.04
	mesh_instance(brim, Color(0.08, 0.08, 0.08), root, Vector3(0, 1.92, 0))
	var crown := CylinderMesh.new()
	crown.top_radius = 0.2
	crown.bottom_radius = 0.24
	crown.height = 0.22
	mesh_instance(crown, Color(0.1, 0.1, 0.1), root, Vector3(0, 2.04, 0))
	var band := CylinderMesh.new()
	band.top_radius = 0.245
	band.bottom_radius = 0.245
	band.height = 0.05
	mesh_instance(band, accent, root, Vector3(0, 1.95, 0))

	var arm := CapsuleMesh.new()
	arm.radius = 0.08
	arm.height = 0.62
	mesh_instance(arm, suit, root, Vector3(-0.38, 1.15, 0), Vector3.ONE, Vector3(0, 0, 18))
	mesh_instance(arm, suit, root, Vector3(0.38, 1.12, -0.08), Vector3.ONE, Vector3(12, 0, -28))

	var leg := CapsuleMesh.new()
	leg.radius = 0.1
	leg.height = 0.7
	mesh_instance(leg, Color(0.12, 0.12, 0.13), root, Vector3(-0.14, 0.42, 0))
	mesh_instance(leg, Color(0.12, 0.12, 0.13), root, Vector3(0.14, 0.42, 0))

	var shoe := SphereMesh.new()
	shoe.radius = 0.12
	shoe.height = 0.16
	mesh_instance(shoe, Color(0.06, 0.06, 0.06), root, Vector3(-0.14, 0.08, -0.06), Vector3(1.1, 0.55, 1.6))
	mesh_instance(shoe, Color(0.06, 0.06, 0.06), root, Vector3(0.14, 0.08, -0.06), Vector3(1.1, 0.55, 1.6))

	var gun := Node3D.new()
	gun.name = "WorldGun"
	gun.position = Vector3(0.28, 1.15, -0.35)
	root.add_child(gun)
	_gun_mesh(gun, 1.0)


static func add_viewmodel(camera: Camera3D) -> Node3D:
	var gun := Node3D.new()
	gun.name = "ViewGun"
	gun.position = Vector3(0.28, -0.22, -0.48)
	camera.add_child(gun)
	_gun_mesh(gun, 0.85)
	var hand := SphereMesh.new()
	hand.radius = 0.045
	hand.height = 0.08
	mesh_instance(hand, Color(0.78, 0.76, 0.72), gun, Vector3(0.0, -0.09, 0.16), Vector3(0.7, 0.7, 0.7))
	return gun


static func _gun_mesh(parent: Node3D, s: float) -> void:
	var body := BoxMesh.new()
	body.size = Vector3(0.08, 0.1, 0.42) * s
	mesh_instance(body, Color(0.12, 0.12, 0.12), parent, Vector3(0, 0, -0.05 * s))
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.025 * s
	barrel.bottom_radius = 0.03 * s
	barrel.height = 0.28 * s
	mesh_instance(barrel, Color(0.18, 0.18, 0.18), parent, Vector3(0, 0.02 * s, -0.34 * s), Vector3.ONE, Vector3(90, 0, 0))
	var drum := CylinderMesh.new()
	drum.top_radius = 0.08 * s
	drum.bottom_radius = 0.08 * s
	drum.height = 0.07 * s
	mesh_instance(drum, Color(0.2, 0.2, 0.2), parent, Vector3(0, -0.08 * s, -0.02 * s), Vector3.ONE, Vector3(0, 0, 90))
	var grip := BoxMesh.new()
	grip.size = Vector3(0.05, 0.16, 0.07) * s
	mesh_instance(grip, Color(0.16, 0.1, 0.08), parent, Vector3(0, -0.12 * s, 0.08 * s), Vector3.ONE, Vector3(18, 0, 0))
