extends Node3D

## Local cosmetic debris. Caps keep the range from flooding the physics world.

const CAP := 24

var _free: Array[RigidBody3D] = []
var _live: Array[RigidBody3D] = []


func _ready() -> void:
	for i in CAP:
		_free.append(_make_chunk())


func burst(at: Vector3, impulse: Vector3, count: int, tint: Color) -> void:
	for i in count:
		var body := _take()
		if body == null:
			return
		body.global_position = at + Vector3(randf_range(-0.12, 0.12), randf_range(0.02, 0.18), randf_range(-0.12, 0.12))
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.sleeping = false
		body.visible = true
		body.collision_layer = 1
		body.collision_mask = 1
		var mesh := body.get_child(0) as MeshInstance3D
		if mesh != null:
			var mat := mesh.material_override as StandardMaterial3D
			if mat != null:
				mat.albedo_color = tint
		var kick := impulse + Vector3(randf_range(-1.4, 1.4), randf_range(1.2, 2.8), randf_range(-1.4, 1.4))
		body.apply_impulse(kick)
		_live.append(body)
		get_tree().create_timer(2.4).timeout.connect(_recycle.bind(body))


func live_count() -> int:
	return _live.size()


func _take() -> RigidBody3D:
	if _free.is_empty():
		if _live.is_empty():
			return null
		_recycle(_live[0])
	return _free.pop_back()


func _recycle(body: RigidBody3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if not _live.has(body):
		return
	_live.erase(body)
	body.sleeping = true
	body.visible = false
	body.collision_layer = 0
	body.collision_mask = 0
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.global_position = Vector3(0, -40, 0)
	_free.append(body)


func _make_chunk() -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = 0.35
	body.gravity_scale = 1.0
	body.continuous_cd = false
	body.can_sleep = true
	body.collision_layer = 0
	body.collision_mask = 0
	body.visible = false
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.08, 0.1)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.16, 0.14)
	mesh.material_override = mat
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.12, 0.08, 0.1)
	shape.shape = box_shape
	body.add_child(shape)
	var phys := PhysicsMaterial.new()
	phys.friction = 0.7
	phys.bounce = 0.12
	body.physics_material_override = phys
	add_child(body)
	body.global_position = Vector3(0, -40, 0)
	return body
