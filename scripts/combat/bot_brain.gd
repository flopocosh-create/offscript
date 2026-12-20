extends Node

var fighter: CharacterBody3D
var think_timer := 0.0
var strafe_sign := 1.0
var strafe_timer := 0.0
var target: Node = null
var stuck_timer := 0.0
var last_pos := Vector3.ZERO

func think(delta: float) -> void:
	if fighter == null or fighter.match_ref == null or not fighter.alive:
		return
	var difficulty: int = Settings.difficulty
	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(0.35, 0.9) if difficulty > 0 else randf_range(0.7, 1.3)
		strafe_sign = -strafe_sign if randf() > 0.4 else strafe_sign

	if fighter.global_position.distance_to(last_pos) < 0.04:
		stuck_timer += delta
	else:
		stuck_timer = 0.0
	last_pos = fighter.global_position

	target = _pick_target()
	if fighter.health < fighter.MAX_HEALTH * 0.45:
		var pickup := _nearest_pickup()
		if pickup != Vector3.INF and (target == null or fighter.health < fighter.MAX_HEALTH * 0.32 or difficulty > 0):
			_seek(pickup, delta, false)
			fighter.want_fire = false
			if fighter.health < fighter.MAX_HEALTH * 0.4 and fighter.cd_shift <= 0.0:
				fighter.want_ability_shift = true
			return

	if target == null:
		fighter.wish = Vector2.ZERO
		fighter.want_fire = false
		return

	var to_target: Vector3 = target.eye_position() - fighter.eye_position()
	var distance := to_target.length()
	var desired_yaw := atan2(-to_target.x, -to_target.z)
	var desired_pitch := atan2(to_target.y, Vector2(to_target.x, to_target.z).length())
	var turn := 2.2 + float(difficulty) * 1.3
	fighter.yaw = lerp_angle(fighter.yaw, desired_yaw, clamp(turn * delta, 0.0, 1.0))
	fighter.pitch = lerp(fighter.pitch, desired_pitch, clamp(turn * delta, 0.0, 1.0))

	var los := _has_los(target)
	var move := Vector2.ZERO
	if stuck_timer > 0.55:
		var jammed := stuck_timer > 1.4
		move = Vector2(strafe_sign, 0.35)
		fighter.want_jump = jammed
		stuck_timer = 0.0
	elif Game.mode == Game.Mode.TEAM and fighter.global_position.distance_to(Vector3.ZERO) > 7.5 and not los:
		_seek(_around_fountain(Vector3.ZERO), delta, false)
		fighter.want_fire = false
		fighter.want_reload = fighter.ammo <= 4
		return
	elif not los:
		var flank := _flank_point(target)
		_seek(_around_fountain(flank), delta, false)
		fighter.want_fire = false
		fighter.want_reload = fighter.ammo <= 4
		return
	elif fighter.health < fighter.MAX_HEALTH * 0.28 and difficulty > 0:
		move.y = 0.85
		move.x = strafe_sign
	elif distance > 18.0:
		move.y = -1.0
		move.x = strafe_sign * 0.35
	elif distance < 5.5:
		move.y = 0.55
		move.x = strafe_sign
	else:
		move.x = strafe_sign
		move.y = -0.1 if distance > 12.0 else 0.15

	var aim_error := 0.11 - float(difficulty) * 0.035
	if los and randf() < 0.12:
		fighter.yaw += randf_range(-aim_error, aim_error)
		fighter.pitch += randf_range(-aim_error * 0.7, aim_error * 0.7)

	var planar := Vector2(fighter.velocity.x, fighter.velocity.z).length()
	if fighter.is_on_floor() and move.length() > 0.2 and planar < 0.45:
		move = Vector2(strafe_sign, 0.0)
	fighter.wish = move
	fighter.want_jump = los and difficulty > 1 and randf() < 0.008
	var aim_delta: float = abs(angle_difference(fighter.yaw, desired_yaw))
	var aim_ok := aim_delta < (0.28 - float(difficulty) * 0.05)
	fighter.want_fire = los and distance < float(fighter.kit.range) * 0.85 and aim_ok
	fighter.want_reload = fighter.ammo <= max(2, int(fighter.MAG_SIZE * 0.2)) and not fighter.want_fire
	fighter.want_melee = los and distance < 2.2
	if fighter.health < 80.0 and fighter.cd_shift <= 0.0 and difficulty > 0:
		fighter.want_ability_shift = true
	elif los and distance < 8.0 and fighter.cd_q <= 0.0 and randf() < 0.015 + 0.01 * difficulty:
		fighter.want_ability_q = true
	if los and fighter.cd_e <= 0.0 and fighter.ammo > 4 and randf() < 0.008 + 0.006 * difficulty:
		fighter.want_ability_e = true
	if fighter.ult_charge >= 100.0 and los and difficulty > 0:
		fighter.want_ultimate = true
	elif fighter.ult_charge >= 100.0 and los and randf() < 0.02:
		fighter.want_ultimate = true


func _seek(point: Vector3, delta: float, _fire: bool) -> void:
	point = _around_fountain(point)
	var to := point - fighter.global_position
	var desired_yaw := atan2(-to.x, -to.z)
	fighter.yaw = lerp_angle(fighter.yaw, desired_yaw, clamp(3.0 * delta, 0.0, 1.0))
	fighter.wish = Vector2(0, -1)
	fighter.want_jump = false


func _around_fountain(point: Vector3) -> Vector3:
	var from: Vector3 = fighter.global_position
	var flat_from := Vector2(from.x, from.z)
	var flat_to := Vector2(point.x, point.z)
	var span := flat_to - flat_from
	var length := span.length()
	if length < 0.2:
		return point
	var dir := span / length
	var closest := clampf(-flat_from.dot(dir), 0.0, length)
	var nearest := flat_from + dir * closest
	if nearest.length() > 3.4:
		return point
	var side := Vector2(-dir.y, dir.x)
	if side.dot(flat_from) < 0.0:
		side = -side
	var waypoint := side.normalized() * 6.2
	return Vector3(waypoint.x, 0.0, waypoint.y)


func _pick_target() -> Node:
	var best: Node = null
	var best_d := 9999.0
	for other in fighter.match_ref.fighters:
		if other == fighter or not other.alive:
			continue
		if other.team == fighter.team and not fighter.match_ref.free_for_all:
			continue
		var d: float = fighter.global_position.distance_to(other.global_position)
		# Prefer a visible opponent over a closer one behind a wall.
		if _has_los(other):
			d *= 0.72
		# Spread attention so a whole team does not only shoot the player.
		d += randf() * 6.0
		if other.is_local_player:
			d += 3.5
		if d < best_d:
			best_d = d
			best = other
	return best


func _nearest_pickup() -> Vector3:
	var best := Vector3.INF
	var best_d := 28.0
	if fighter.match_ref.pickups == null:
		return best
	for item in fighter.match_ref.pickups:
		if not item.ready:
			continue
		var d: float = fighter.global_position.distance_to(item.node.global_position)
		if d < best_d:
			best_d = d
			best = item.node.global_position
	return best


func _flank_point(other: Node) -> Vector3:
	var side := Vector3(strafe_sign * 4.0, 0, 0).rotated(Vector3.UP, fighter.yaw)
	return other.global_position + side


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
