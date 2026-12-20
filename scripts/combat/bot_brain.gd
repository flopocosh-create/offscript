extends Node

var fighter: CharacterBody3D
var think_timer := 0.0
var strafe_sign := 1.0
var strafe_timer := 0.0
var aim_yaw := 0.0
var aim_pitch := 0.0
var target: Node = null

func think(delta: float) -> void:
	if fighter == null or fighter.match_ref == null or not fighter.alive:
		return
	think_timer -= delta
	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(0.45, 1.1)
		strafe_sign = -strafe_sign if randf() > 0.35 else strafe_sign
	target = _pick_target()
	if target == null:
		fighter.wish = Vector2.ZERO
		fighter.want_fire = false
		return

	var to_target: Vector3 = target.eye_position() - fighter.eye_position()
	var distance := to_target.length()
	var desired_yaw := atan2(-to_target.x, -to_target.z)
	var desired_pitch := atan2(to_target.y, Vector2(to_target.x, to_target.z).length())
	var turn := 3.4 if distance < 18.0 else 2.4
	fighter.yaw = lerp_angle(fighter.yaw, desired_yaw, clamp(turn * delta, 0.0, 1.0))
	fighter.pitch = lerp(fighter.pitch, desired_pitch, clamp(turn * delta, 0.0, 1.0))

	var los := _has_los(target)
	var move := Vector2.ZERO
	if not los or distance > 16.0:
		move.y = -1.0
	elif distance < 6.0:
		move.y = 0.7
		move.x = strafe_sign
	else:
		move.x = strafe_sign
		move.y = -0.15 if distance > 11.0 else 0.0
	# Small aim error so the rival is beatable but still dangerous.
	if los and randf() < 0.08:
		fighter.yaw += randf_range(-0.04, 0.04)
		fighter.pitch += randf_range(-0.03, 0.03)
	fighter.wish = move
	fighter.want_jump = los and randf() < 0.01
	fighter.want_fire = los and distance < 28.0 and abs(angle_difference(fighter.yaw, desired_yaw)) < 0.18
	fighter.want_reload = fighter.ammo <= 6
	fighter.want_melee = los and distance < 2.1
	if fighter.health < 70.0 and fighter.cd_shift <= 0.0:
		fighter.want_ability_shift = true
	elif los and distance < 9.0 and fighter.cd_q <= 0.0 and randf() < 0.02:
		fighter.want_ability_q = true
	if los and fighter.cd_e <= 0.0 and fighter.ammo > 10 and randf() < 0.01:
		fighter.want_ability_e = true
	if fighter.ult_charge >= 100.0 and los:
		fighter.want_ultimate = true


func _pick_target() -> Node:
	var best: Node = null
	var best_d := 9999.0
	for other in fighter.match_ref.fighters:
		if other == fighter or not other.alive:
			continue
		if other.team == fighter.team and not fighter.match_ref.free_for_all:
			continue
		var d: float = fighter.global_position.distance_to(other.global_position)
		if d < best_d:
			best_d = d
			best = other
	return best


func _has_los(other: Node) -> bool:
	var space := fighter.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(fighter.eye_position(), other.eye_position())
	query.collision_mask = 1 | 2 | 4
	query.exclude = [fighter.get_rid(), fighter.head_body.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider = hit.collider
	return collider != null and collider.has_meta("fighter") and collider.get_meta("fighter") == other
