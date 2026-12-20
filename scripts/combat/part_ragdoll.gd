extends Node3D

## Controlled death pose built from the character's named mesh parts.
## The GLBs have no skin and no skeleton, so PhysicalBone3D cannot drive them.

const PARTS := ["Torso", "Head", "ArmL", "ArmR", "LegL", "LegR"]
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
	var ragdoll = load("res://scripts/combat/part_ragdoll.gd").new()
	ragdoll.name = "Ragdoll"
	host.add_child(ragdoll)
	var copy := figure.duplicate() as Node3D
	copy.name = "RagdollFigure"
	ragdoll.add_child(copy)
	copy.global_transform = figure.global_transform
	copy.visible = true
	ragdoll._build(copy, kick)
	host.get_tree().create_timer(2.4).timeout.connect(ragdoll.queue_free)
	return ragdoll


func _build(figure: Node3D, kick: Vector3) -> void:
	var bodies: Dictionary = {}
	for part_name in PARTS:
		var part := figure.find_child(part_name, true, false) as Node3D
		if part == null:
			continue
		var body := _body_from_part(part)
		bodies[part_name] = body
	if bodies.is_empty():
		# Last resort if a model is missing the named limbs.
		var fallback := _fallback_body(figure, kick)
		add_child(fallback)
		return
	_adopt_leftovers(figure, bodies)
	figure.visible = false
	var torso: RigidBody3D = bodies.get("Torso", bodies.values()[0])
	for part_name in bodies.keys():
		if part_name == "Torso" or not bodies.has("Torso"):
			continue
		_pin(torso, bodies[part_name])
	for body in bodies.values():
		body.apply_impulse(kick * body.mass * 0.18)
		body.apply_torque_impulse(Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.2), randf_range(-0.4, 0.4)))


func _body_from_part(part: Node3D) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = part.name
	body.mass = 1.6 if str(part.name) != "Torso" else 4.2
	body.collision_layer = 0
	body.collision_mask = 1
	body.can_sleep = true
	body.continuous_cd = false
	var xf := part.global_transform
	part.get_parent().remove_child(part)
	add_child(body)
	body.global_transform = xf
	body.add_child(part)
	part.transform = Transform3D.IDENTITY
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = _part_size(part)
	shape.shape = box
	body.add_child(shape)
	return body


func _adopt_leftovers(figure: Node3D, bodies: Dictionary) -> void:
	var head: RigidBody3D = bodies.get("Head")
	var torso: RigidBody3D = bodies.get("Torso")
	if torso == null:
		return
	var leftovers: Array[Node3D] = []
	_collect_meshes(figure, leftovers)
	for mesh in leftovers:
		var host := torso
		var label := str(mesh.name)
		if head != null and (label.begins_with("Hat") or label.begins_with("Eye") or label.begins_with("Brow") or label.begins_with("Pupil") or label == "Snout" or label == "Grin" or label == "Head"):
			host = head
		var xf := mesh.global_transform
		mesh.get_parent().remove_child(mesh)
		host.add_child(mesh)
		mesh.global_transform = xf


func _collect_meshes(node: Node, out: Array[Node3D]) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child)
		elif child is Node3D:
			_collect_meshes(child, out)


func _part_size(part: Node3D) -> Vector3:
	var size := Vector3(0.22, 0.28, 0.22)
	for child in part.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
			var aabb: AABB = (child as MeshInstance3D).mesh.get_aabb()
			size = size.max(aabb.size)
	return size.max(Vector3(0.12, 0.12, 0.12))


func _pin(a: RigidBody3D, b: RigidBody3D) -> void:
	var joint := PinJoint3D.new()
	add_child(joint)
	joint.global_position = a.global_position.lerp(b.global_position, 0.45)
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)
	joint.set("params/bias", 0.3)
	joint.set("params/damping", 1.0)


func _fallback_body(figure: Node3D, kick: Vector3) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = 8.0
	body.collision_layer = 0
	body.collision_mask = 1
	var copy := figure.duplicate()
	body.add_child(copy)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.4
	shape.shape = capsule
	shape.position = Vector3(0, 0.8, 0)
	body.add_child(shape)
	body.global_position = figure.global_position
	body.apply_impulse(kick)
	return body
