extends Node3D

const SPEED := 118.0
const LIFE := 1.35

var velocity := Vector3.ZERO
var shooter: Node = null
var damage := 16.0
var head_mult := 1.85
var bounces_left := 1
var bounced := false
var age := 0.0
var match_ref: Node = null

func setup(from: Vector3, dir: Vector3, owner_fighter: Node, ricochets: int, dmg: float, host: Node) -> void:
	global_position = from
	velocity = dir.normalized() * SPEED
	shooter = owner_fighter
	bounces_left = ricochets
	damage = dmg
	match_ref = host
	look_at(global_position + velocity, Vector3.UP)
	_build_visual()


func _build_visual() -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.045
	sphere.height = 0.09
	mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.05, 0.05, 0.05)
	mesh.material_override = mat
	add_child(mesh)


func _physics_process(delta: float) -> void:
	age += delta
	if age > LIFE:
		queue_free()
		return
	var motion := velocity * delta
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + motion)
	query.collision_mask = 1 | 2 | 4
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var exclude: Array[RID] = []
	if shooter is CollisionObject3D:
		exclude.append(shooter.get_rid())
	if shooter != null and shooter.get("head_body") != null:
		exclude.append(shooter.head_body.get_rid())
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		global_position += motion
		if velocity.length() > 0.1:
			look_at(global_position + velocity, Vector3.UP)
		return
	var collider = hit.collider
	var point: Vector3 = hit.position
	var normal: Vector3 = hit.normal
	if collider != null and collider.has_meta("fighter"):
		var victim = collider.get_meta("fighter")
		if victim != null and victim != shooter and victim.alive:
			if shooter != null and shooter.team == victim.team and not match_ref.free_for_all:
				# Friendly fire is off. The round still stops.
				queue_free()
				return
			var headshot: bool = collider.has_meta("headshot")
			var amount := damage * (head_mult if headshot else 1.0)
			if bounced:
				amount *= 0.8
			if match_ref.has_method("resolve_hit"):
				match_ref.resolve_hit(victim, amount, shooter, headshot)
			else:
				victim.apply_damage(amount, shooter, headshot)
			if shooter != null and shooter.is_local_player:
				match_ref.note_hit(headshot)
			queue_free()
			return
	if bounces_left > 0 and normal.length() > 0.1:
		bounces_left -= 1
		bounced = true
		velocity = velocity.bounce(normal.normalized()) * 0.92
		global_position = point + normal.normalized() * 0.04
		AudioDirector.play_at("ricochet", point, randf_range(0.9, 1.15))
		return
	_ink_splat(point, normal)
	queue_free()


func _ink_splat(point: Vector3, normal: Vector3) -> void:
	var splat := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	splat.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.04, 0.04, 0.04, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splat.material_override = mat
	match_ref.add_child(splat)
	splat.global_position = point + normal * 0.02
	if normal.length() > 0.1 and abs(normal.normalized().dot(Vector3.UP)) < 0.98:
		splat.look_at(point + normal, Vector3.UP)
	elif normal.y > 0.0:
		splat.rotation_degrees = Vector3(-90, 0, 0)
	var tween := match_ref.create_tween()
	tween.tween_property(splat, "scale", Vector3(1.4, 1.4, 1.4), 0.15)
	tween.tween_interval(1.4)
	tween.tween_callback(splat.queue_free)
