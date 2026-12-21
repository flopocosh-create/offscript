extends Node3D

## Cosmetic range impacts. Marks sit on the surface and never block a later shot.


static func surface_of(collider: Object) -> String:
	if collider == null:
		return "world"
	if collider.has_meta("surface"):
		return str(collider.get_meta("surface"))
	if collider.has_meta("destructible"):
		var label := str(collider.name)
		if label == "WINDOW" or label == "BOTTLE":
			return "glass"
		return "wood"
	return "world"


static func spawn(host: Node, point: Vector3, normal: Vector3, collider: Object) -> Node3D:
	if host == null:
		return null
	var surface := surface_of(collider)
	var fx = load("res://scripts/combat/impact_fx.gd").new()
	fx.name = "Impact" + surface.capitalize()
	host.add_child(fx)
	fx._build(point, normal, surface)
	host.get_tree().create_timer(2.6).timeout.connect(fx.queue_free)
	return fx


func _build(point: Vector3, normal: Vector3, surface: String) -> void:
	var n := normal.normalized()
	if n.length() < 0.1:
		n = Vector3.UP
	global_position = point + n * 0.02
	if abs(n.dot(Vector3.UP)) < 0.98:
		look_at(global_position + n, Vector3.UP)
	else:
		look_at(global_position + n, Vector3.FORWARD)
	match surface:
		"floor":
			_chip(Vector3.ZERO, Vector3(0.42, 0.34, 0.02), Color(0.42, 0.38, 0.32))
			_chip(Vector3(0.16, 0.1, 0.03), Vector3(0.12, 0.08, 0.04), Color(0.78, 0.72, 0.58))
			_chip(Vector3(-0.14, -0.08, 0.035), Vector3(0.11, 0.07, 0.036), Color(0.86, 0.8, 0.66))
			_chip(Vector3(0.04, -0.16, 0.04), Vector3(0.09, 0.06, 0.03), Color(0.34, 0.3, 0.26))
		"wood":
			_chip(Vector3.ZERO, Vector3(0.12, 0.4, 0.02), Color(0.16, 0.09, 0.05))
			_chip(Vector3(0.14, 0.06, 0.04), Vector3(0.38, 0.055, 0.036), Color(0.72, 0.5, 0.28))
			_chip(Vector3(-0.12, -0.08, 0.045), Vector3(0.32, 0.05, 0.03), Color(0.46, 0.3, 0.16))
			_chip(Vector3(0.05, -0.16, 0.05), Vector3(0.06, 0.26, 0.028), Color(0.78, 0.56, 0.32))
			_chip(Vector3(-0.16, 0.12, 0.04), Vector3(0.22, 0.045, 0.026), Color(0.58, 0.4, 0.22))
		"glass":
			_chip(Vector3.ZERO, Vector3(0.52, 0.028, 0.014), Color(0.18, 0.32, 0.38))
			_chip(Vector3(0.01, 0.02, 0.0), Vector3(0.028, 0.5, 0.014), Color(0.16, 0.3, 0.36))
			_chip(Vector3(0.12, 0.1, 0.02), Vector3(0.16, 0.08, 0.012), Color(0.9, 0.97, 0.98))
			_chip(Vector3(-0.14, -0.09, 0.025), Vector3(0.12, 0.14, 0.012), Color(0.82, 0.93, 0.96))
			_chip(Vector3(0.1, -0.16, 0.03), Vector3(0.1, 0.07, 0.012), Color(0.95, 0.99, 1.0))
			_chip(Vector3(-0.06, 0.16, 0.028), Vector3(0.08, 0.1, 0.012), Color(0.74, 0.88, 0.92))
		_:
			_chip(Vector3.ZERO, Vector3(0.1, 0.1, 0.012), Color(0.35, 0.33, 0.3))


func _chip(at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material_override = mat
	mesh.position = at
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
