extends RigidBody3D

## Intact death body. The character GLBs have no skin and no skeleton, so a
## loose part ragdoll cannot stay one readable body. This keeps the whole figure.

const CAP := 4


static func spawn(host: Node, figure: Node3D, kick: Vector3) -> Node3D:
	if host == null or figure == null:
		return null
	var live := 0
	for child in host.get_children():
		if str(child.name).begins_with("Ragdoll"):
			live += 1
	if live >= CAP:
		return null
	var body = load("res://scripts/combat/part_ragdoll.gd").new()
	body.name = "Ragdoll"
	host.add_child(body)
	body._build(figure, kick)
	host.get_tree().create_timer(2.4).timeout.connect(body.queue_free)
	return body


func _build(figure: Node3D, kick: Vector3) -> void:
	mass = 8.0
	collision_layer = 0
	collision_mask = 1
	can_sleep = true
	continuous_cd = false
	linear_damp = 0.4
	angular_damp = 2.4
	var copy := figure.duplicate() as Node3D
	copy.name = "RagdollFigure"
	copy.visible = true
	add_child(copy)
	var xf := figure.global_transform
	xf.basis = xf.basis.orthonormalized()
	global_transform = xf
	copy.transform = Transform3D.IDENTITY
	copy.scale = Vector3.ONE
	# A standing capsule stays upright. Tip the intact body so death reads as a fall.
	rotate_object_local(Vector3.RIGHT, deg_to_rad(-82.0))
	global_position.y += 0.42
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.35
	shape.shape = capsule
	shape.position = Vector3(0, 0.78, 0)
	add_child(shape)
	apply_central_impulse(Vector3(kick.x, -1.2, kick.z) * 0.35)
	apply_torque_impulse(Vector3(0.4, 0.1, 0.2))
