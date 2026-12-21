extends Node3D

## Cartoon range impacts. One mark per shot, shaped by the surface.
## Marks have no collision and never block a later shot.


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
	global_position = point + n * 0.015
	if abs(n.dot(Vector3.UP)) < 0.98:
		look_at(global_position + n, Vector3.UP)
	else:
		look_at(global_position + n, Vector3.FORWARD)
	match surface:
		"floor":
			_disk(0.22, 0.01, Color(0.82, 0.76, 0.6))
			_disk(0.12, 0.014, Color(0.48, 0.42, 0.34))
			_disk(0.055, 0.018, Color(0.3, 0.26, 0.2))
			_pebble(Vector3(0.2, 0.1, 0.04), 0.07, Color(0.9, 0.84, 0.66))
			_pebble(Vector3(-0.18, 0.08, 0.036), 0.058, Color(0.72, 0.62, 0.46))
			_pebble(Vector3(0.1, -0.2, 0.034), 0.052, Color(0.94, 0.88, 0.7))
			_pebble(Vector3(-0.12, -0.16, 0.038), 0.06, Color(0.66, 0.56, 0.42))
			_pebble(Vector3(0.22, -0.05, 0.03), 0.042, Color(0.86, 0.76, 0.56))
			_pebble(Vector3(-0.2, -0.03, 0.032), 0.046, Color(0.6, 0.5, 0.38))
			_dust(0.4, 0.18, Color(0.7, 0.62, 0.46))
			_dust(1.7, 0.16, Color(0.78, 0.7, 0.52))
			_dust(3.0, 0.17, Color(0.64, 0.56, 0.4))
			_dust(4.4, 0.15, Color(0.74, 0.66, 0.48))
		"wood":
			_disk(0.055, 0.018, Color(0.18, 0.1, 0.06))
			_disk(0.028, 0.022, Color(0.08, 0.05, 0.03))
			_splinter(0.0, 0.16, Color(0.72, 0.52, 0.3))
			_splinter(1.1, 0.13, Color(0.58, 0.4, 0.22))
			_splinter(2.3, 0.15, Color(0.66, 0.46, 0.26))
			_splinter(3.6, 0.12, Color(0.5, 0.34, 0.18))
			_splinter(5.0, 0.14, Color(0.62, 0.44, 0.24))
		"glass":
			_disk(0.035, 0.014, Color(0.22, 0.34, 0.38))
			_crack(0.2, 0.22, Color(0.2, 0.36, 0.42))
			_crack(1.3, 0.18, Color(0.24, 0.4, 0.46))
			_crack(2.5, 0.2, Color(0.18, 0.32, 0.38))
			_crack(3.7, 0.16, Color(0.26, 0.42, 0.48))
			_crack(4.8, 0.19, Color(0.22, 0.38, 0.44))
			_shard(Vector3(0.08, 0.06, 0.02), Color(0.86, 0.94, 0.96))
			_shard(Vector3(-0.07, -0.05, 0.018), Color(0.78, 0.9, 0.94))
		_:
			_disk(0.06, 0.012, Color(0.32, 0.3, 0.28))


func _disk(radius: float, depth: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = depth
	mesh.mesh = cyl
	mesh.rotation_degrees = Vector3(90, 0, 0)
	mesh.material_override = _mat(color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _pebble(at: Vector3, radius: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 1.4
	mesh.mesh = sphere
	mesh.position = at
	mesh.material_override = _mat(color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _dust(angle: float, length: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(length, 0.045, 0.012)
	mesh.mesh = box
	mesh.rotation.z = angle
	mesh.position = Vector3(cos(angle), sin(angle), 0.0) * 0.16
	mesh.material_override = _mat(color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _splinter(angle: float, length: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(length, 0.028, 0.016)
	mesh.mesh = box
	mesh.rotation.z = angle
	mesh.position = Vector3(cos(angle), sin(angle), 0.0) * (length * 0.45)
	mesh.material_override = _mat(color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _crack(angle: float, length: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(length, 0.012, 0.01)
	mesh.mesh = box
	mesh.rotation.z = angle
	mesh.position = Vector3(cos(angle), sin(angle), 0.0) * (length * 0.48)
	mesh.material_override = _mat(color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _shard(at: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.03, 0.008)
	mesh.mesh = box
	mesh.position = at
	mesh.rotation.z = at.x * 4.0
	mesh.material_override = _mat(color)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat
