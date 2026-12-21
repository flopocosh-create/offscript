extends Node

## Objective bots. They push the square, contest it, and do not laser a walking player.

const SQUARE_RADIUS := 7.6
const HOLD_RADIUS := 5.6
const FOUNTAIN_HALF := 2.5
const FOUNTAIN_CLEAR := 1.7
const BLOCK_PAD := 0.4
const BODY_PAD := 0.72
const HOLD_CLEAR := 4.15

var fighter: CharacterBody3D
var think_timer := 0.0
var strafe_sign := 1.0
var strafe_timer := 0.0
var target: Node = null
var stuck_timer := 0.0
var last_pos := Vector3.ZERO
var reaction_left := 0.0
var burst_left := 0
var burst_pause := 0.0
var slot := 0
var path_waypoint := Vector3.INF
var path_goal := Vector3.INF
var detour_sign := 0.0
var detour_center := Vector2.INF


func think(delta: float) -> void:
	if fighter == null or fighter.match_ref == null or not fighter.alive:
		return
	var difficulty: int = Settings.difficulty
	if slot == 0:
		slot = _slot_index()
	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(0.4, 0.95) if difficulty > 0 else randf_range(0.75, 1.35)
		strafe_sign = -strafe_sign if randf() > 0.35 else strafe_sign
	reaction_left = max(0.0, reaction_left - delta)
	burst_pause = max(0.0, burst_pause - delta)

	if fighter.global_position.distance_to(last_pos) < 0.04:
		stuck_timer += delta
	else:
		stuck_timer = 0.0
	last_pos = fighter.global_position

	var previous := target
	target = _pick_target()
	if target != previous:
		reaction_left = 0.42 - float(difficulty) * 0.12
		burst_left = 0

	var contesting := Game.mode == Game.Mode.TEAM
	var on_square := _flat_len(fighter.global_position) <= SQUARE_RADIUS
	var square_state := _square_counts()
	var need_contest: bool = contesting and int(square_state[1 - fighter.team]) > 0 and int(square_state[fighter.team]) <= int(square_state[1 - fighter.team])

	if fighter.health < fighter.MAX_HEALTH * 0.28 and not (need_contest and on_square and fighter.health > fighter.MAX_HEALTH * 0.16):
		var pickup := _nearest_pickup()
		if pickup != Vector3.INF:
			_seek(pickup, delta)
			fighter.want_fire = false
			if fighter.cd_shift <= 0.0:
				fighter.want_ability_shift = true
			_keep_clear()
			return

	if contesting and (not on_square or need_contest) and not _should_peel(on_square, square_state):
		_push_square(delta, square_state)
		_try_shoot(delta, difficulty, false)
		fighter.want_reload = fighter.ammo <= max(2, int(fighter.MAG_SIZE * 0.22))
		_keep_clear()
		_try_abilities(difficulty, on_square)
		return

	if target == null:
		if contesting:
			_push_square(delta, square_state)
		else:
			fighter.wish = Vector2.ZERO
			fighter.want_fire = false
		_keep_clear()
		return

	_fight_target(delta, difficulty, on_square, contesting)
	_keep_clear()
	_try_abilities(difficulty, on_square)


func _fight_target(delta: float, difficulty: int, on_square: bool, contesting: bool) -> void:
	var aim_at := _aim_point(target, difficulty)
	var to_target: Vector3 = aim_at - fighter.eye_position()
	var distance := to_target.length()
	var desired_yaw := atan2(-to_target.x, -to_target.z)
	var desired_pitch := atan2(to_target.y, Vector2(to_target.x, to_target.z).length())
	var turn := 1.7 + float(difficulty) * 1.15
	fighter.yaw = lerp_angle(fighter.yaw, desired_yaw, clamp(turn * delta, 0.0, 1.0))
	fighter.pitch = lerp(fighter.pitch, desired_pitch, clamp(turn * delta, 0.0, 1.0))

	var los := _has_los(target)
	var move := Vector2.ZERO
	if stuck_timer > 0.55:
		var jammed := stuck_timer > 1.4
		move = Vector2(strafe_sign, 0.35)
		fighter.want_jump = jammed
		stuck_timer = 0.0
	elif contesting and on_square:
		move = _hold_square_move()
	elif Game.mode == Game.Mode.TEAM and fighter.global_position.distance_to(Vector3.ZERO) > 8.4 and not los:
		_seek(_hold_point(), delta)
		fighter.want_fire = false
		fighter.want_reload = fighter.ammo <= 4
		return
	elif not los:
		_seek(_flank_point(target), delta)
		fighter.want_fire = false
		fighter.want_reload = fighter.ammo <= 4
		return
	elif fighter.health < fighter.MAX_HEALTH * 0.32 and difficulty > 0:
		move.y = 0.7
		move.x = strafe_sign
	elif distance > 18.0:
		move.y = -1.0
		move.x = strafe_sign * 0.35
	elif distance < 5.2:
		move.y = 0.45
		move.x = strafe_sign
	else:
		move.x = strafe_sign
		move.y = -0.08 if distance > 12.0 else 0.12

	var aim_error := 0.15 - float(difficulty) * 0.04
	if los and randf() < 0.18:
		fighter.yaw += randf_range(-aim_error, aim_error)
		fighter.pitch += randf_range(-aim_error * 0.65, aim_error * 0.65)

	var planar := Vector2(fighter.velocity.x, fighter.velocity.z).length()
	if fighter.is_on_floor() and move.length() > 0.2 and planar < 0.45:
		move = Vector2(strafe_sign, 0.0)
	fighter.wish = _clear_fountain(move)
	fighter.want_jump = los and difficulty > 1 and randf() < 0.006
	_try_shoot(delta, difficulty, true)
	fighter.want_reload = fighter.ammo <= max(2, int(fighter.MAG_SIZE * 0.2)) and not fighter.want_fire
	fighter.want_melee = los and distance < 2.2


func _push_square(delta: float, _square_state: Array) -> void:
	var point := _hold_point()
	if stuck_timer > 0.7:
		point += Vector3(strafe_sign * 3.0, 0, 0).rotated(Vector3.UP, fighter.yaw)
		stuck_timer = 0.0
		fighter.want_jump = true
	_seek(point, delta)
	if target != null:
		var aim_at := _aim_point(target, Settings.difficulty)
		var to_target: Vector3 = aim_at - fighter.eye_position()
		var desired_yaw := atan2(-to_target.x, -to_target.z)
		fighter.yaw = lerp_angle(fighter.yaw, desired_yaw, clamp(2.4 * delta, 0.0, 1.0))


func _try_shoot(_delta: float, difficulty: int, fighting: bool) -> void:
	fighter.want_fire = false
	if target == null or not target.alive:
		return
	# A walking player who is not shooting should not eat chip damage on normal.
	if _passive_walker(target) and difficulty <= 1:
		return
	if not _has_los(target):
		return
	var aim_at := _aim_point(target, difficulty)
	var to_target: Vector3 = aim_at - fighter.eye_position()
	var distance := to_target.length()
	if distance > float(fighter.kit.range) * 0.9:
		return
	var desired_yaw := atan2(-to_target.x, -to_target.z)
	var aim_delta: float = abs(angle_difference(fighter.yaw, desired_yaw))
	var aim_ok := aim_delta < (0.34 - float(difficulty) * 0.05)
	if not aim_ok or reaction_left > 0.0:
		return
	if burst_pause > 0.0:
		return
	if burst_left <= 0:
		burst_left = 3 + difficulty
		if not fighting:
			burst_left = max(2, burst_left - 1)
	# Walking, unarmed pressure is already high in 6v6. Miss more on normal.
	var hit_chance := 0.34 + float(difficulty) * 0.16
	hit_chance -= clampf((distance - 10.0) * 0.012, 0.0, 0.22)
	if target.is_local_player and difficulty <= 1:
		hit_chance *= 0.78
	if randf() > hit_chance:
		fighter.yaw += randf_range(-0.09, 0.09)
		fighter.pitch += randf_range(-0.05, 0.05)
	fighter.want_fire = true
	burst_left -= 1
	if burst_left <= 0:
		burst_pause = 0.28 - float(difficulty) * 0.06


func _try_abilities(difficulty: int, on_square: bool) -> void:
	# Ability cones were still tagging a walking player after gunfire was held.
	if target != null and _passive_walker(target) and difficulty <= 1:
		return
	if fighter.health < 90.0 and fighter.cd_shift <= 0.0 and difficulty > 0 and (fighter.hero_name != "Jinx" or _dash_path_clear(false)):
		fighter.want_ability_shift = true
	elif target != null and _has_los(target) and fighter.global_position.distance_to(target.global_position) < 8.5 and fighter.cd_q <= 0.0 and randf() < 0.012 + 0.01 * difficulty and _flat_len(fighter.global_position) > 4.3 and _dash_path_clear(fighter.hero_name == "Brute"):
		fighter.want_ability_q = true
	if target != null and _has_los(target) and fighter.cd_e <= 0.0 and fighter.ammo > 4 and randf() < 0.007 + 0.005 * difficulty:
		fighter.want_ability_e = true
	if fighter.hero_name == "Patch" and fighter.cd_e <= 0.0 and on_square:
		fighter.want_ability_e = true
	if fighter.ult_charge >= 100.0 and target != null and _has_los(target) and (difficulty > 0 or randf() < 0.02):
		fighter.want_ultimate = true


func _hold_square_move() -> Vector2:
	var flat := Vector2(fighter.global_position.x, fighter.global_position.z)
	if flat.length() > HOLD_RADIUS:
		var to_center := -flat.normalized()
		var local := Vector2(to_center.x, to_center.y).rotated(-fighter.yaw)
		return Vector2(local.x, local.y).normalized()
	return Vector2(strafe_sign, 0.12 * strafe_sign)


func _should_peel(on_square: bool, square_state: Array) -> bool:
	if target == null:
		return false
	if not on_square:
		return false
	var allies_on := int(square_state[fighter.team])
	if allies_on <= 1:
		return false
	var dist: float = fighter.global_position.distance_to(target.global_position)
	return dist < 5.0 and target.is_local_player == false


func _dash_path_clear(prefer_forward: bool) -> bool:
	# Dashes ignore steering, so a bot should not start one into the fountain or a house.
	var aim := Vector3(-sin(fighter.yaw), 0.0, -cos(fighter.yaw))
	aim.y = 0.0
	if aim.length() < 0.01:
		aim = Vector3(0, 0, -1)
	aim = aim.normalized()
	var right := Vector3.UP.cross(aim).normalized()
	var move := Vector3.ZERO
	if fighter.wish.length() > 0.1:
		move = (right * fighter.wish.x + aim * -fighter.wish.y).normalized()
	elif prefer_forward or fighter.hero_name == "Brute":
		move = aim
	else:
		move = right
	var here := Vector2(fighter.global_position.x, fighter.global_position.z)
	var step := Vector2(move.x, move.z)
	if step.length() < 0.05:
		return false
	step = step.normalized()
	for dist in [0.7, 1.4, 2.1, 2.8]:
		if _blocked(here + step * dist, BODY_PAD):
			return false
	return true


func _keep_clear() -> void:
	# Strafing and hold points used to walk bots into the fountain and house faces.
	var here := Vector2(fighter.global_position.x, fighter.global_position.z)
	# The fountain jam test counts a slow bot inside 3.5 m. Keep bots outside that ring.
	if here.length() < 3.95 and here.length() > 0.05:
		fighter.wish = _world_to_wish(here.normalized())
		fighter.want_jump = false
		return
	var escape := _escape_dir(here)
	if escape != Vector2.ZERO:
		fighter.wish = _world_to_wish(escape)
		fighter.want_jump = false
		return
	if fighter.wish.length() < 0.05:
		return
	var ahead: Vector2 = here + _wish_to_world(fighter.wish) * 0.95
	if not _blocked(ahead, BODY_PAD):
		return
	var flipped := Vector2(-fighter.wish.x, fighter.wish.y)
	var flipped_ahead: Vector2 = here + _wish_to_world(flipped) * 0.95
	if flipped.length() > 0.05 and not _blocked(flipped_ahead, BODY_PAD):
		fighter.wish = flipped
		strafe_sign = -strafe_sign
		return
	var slide := _slide_dir(here, _wish_to_world(fighter.wish))
	if slide != Vector2.ZERO:
		fighter.wish = _world_to_wish(slide)


func _escape_dir(here: Vector2) -> Vector2:
	var push := Vector2.ZERO
	for obstacle in _obstacles():
		var center: Vector2 = obstacle.c
		var half: Vector2 = obstacle.h + Vector2(BODY_PAD, BODY_PAD)
		var delta := here - center
		if absf(delta.x) > half.x or absf(delta.y) > half.y:
			continue
		var out_x := half.x - absf(delta.x)
		var out_z := half.y - absf(delta.y)
		if out_x < out_z:
			push.x += 1.0 if delta.x >= 0.0 else -1.0
		else:
			push.y += 1.0 if delta.y >= 0.0 else -1.0
	if push.length() < 0.05:
		return Vector2.ZERO
	return push.normalized()


func _slide_dir(here: Vector2, desired: Vector2) -> Vector2:
	if desired.length() < 0.05:
		return Vector2.ZERO
	desired = desired.normalized()
	var best := Vector2.ZERO
	var best_dot := -2.0
	for candidate in [Vector2(desired.y, -desired.x), Vector2(-desired.y, desired.x), -desired]:
		var ahead: Vector2 = here + candidate * 0.95
		if _blocked(ahead, BODY_PAD):
			continue
		var score: float = candidate.dot(desired)
		if score > best_dot:
			best_dot = score
			best = candidate
	return best


func _blocked(point: Vector2, pad: float) -> bool:
	for obstacle in _obstacles():
		var center: Vector2 = obstacle.c
		var half: Vector2 = obstacle.h + Vector2(pad, pad)
		if absf(point.x - center.x) <= half.x and absf(point.y - center.y) <= half.y:
			return true
	return false


func _push_point_clear(point: Vector3, pad: float) -> Vector3:
	var flat := Vector2(point.x, point.z)
	for _i in 3:
		for obstacle in _obstacles():
			var center: Vector2 = obstacle.c
			var half: Vector2 = obstacle.h + Vector2(pad, pad)
			var delta := flat - center
			if absf(delta.x) > half.x or absf(delta.y) > half.y:
				continue
			var out_x := half.x - absf(delta.x)
			var out_z := half.y - absf(delta.y)
			if out_x < out_z:
				flat.x = center.x + (half.x + 0.05) * (1.0 if delta.x >= 0.0 else -1.0)
			else:
				flat.y = center.y + (half.y + 0.05) * (1.0 if delta.y >= 0.0 else -1.0)
	return Vector3(flat.x, point.y, flat.y)


func _wish_to_world(wish: Vector2) -> Vector2:
	var world := Basis(Vector3.UP, fighter.yaw) * Vector3(wish.x, 0.0, wish.y)
	return Vector2(world.x, world.z)


func _world_to_wish(world: Vector2) -> Vector2:
	var local := Basis(Vector3.UP, -fighter.yaw) * Vector3(world.x, 0.0, world.y)
	var wish := Vector2(local.x, local.z)
	if wish.length() > 1.0:
		wish = wish.normalized()
	return wish


func _seek(point: Vector3, delta: float) -> void:
	point = _route_around_obstacles(point)
	var to := point - fighter.global_position
	var desired_yaw := atan2(-to.x, -to.z)
	fighter.yaw = lerp_angle(fighter.yaw, desired_yaw, clamp(3.4 * delta, 0.0, 1.0))
	fighter.wish = _clear_fountain(Vector2(0, -1))
	fighter.want_jump = false


func _clear_fountain(move: Vector2) -> Vector2:
	var flat := Vector2(fighter.global_position.x, fighter.global_position.z)
	# Capsule contact sits near 2.84 m on a face and farther on a corner.
	if flat.length() > 3.7 or flat.length() < 0.05:
		return move
	var away := flat.normalized()
	var local := Basis(Vector3.UP, fighter.yaw).inverse() * Vector3(away.x, 0.0, away.y)
	return Vector2(local.x, local.z).normalized()


func _hold_point() -> Vector3:
	var angle := float(slot) * 0.9
	# Stay outside the fountain lip. A 3.1 m hold sat on the capsule contact ring.
	var radius := 4.45 + float(slot % 3) * 0.35
	var z_bias := 1.4 if fighter.team == 0 else -1.4
	var point := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius + z_bias)
	point = _push_point_clear(point, 1.15)
	var flat := Vector2(point.x, point.z)
	if flat.length() < HOLD_CLEAR:
		if flat.length() < 0.05:
			flat = Vector2(cos(angle), sin(angle))
		flat = flat.normalized() * HOLD_CLEAR
		point = Vector3(flat.x, 0.0, flat.y)
	return point


func _route_around_obstacles(dest: Vector3) -> Vector3:
	var from: Vector3 = _steer_from()
	if path_goal.distance_to(dest) > 1.6:
		path_waypoint = Vector3.INF
		path_goal = dest
		detour_sign = 0.0
		detour_center = Vector2.INF
	if path_waypoint != Vector3.INF:
		var remain := Vector2(from.x - path_waypoint.x, from.z - path_waypoint.z).length()
		if remain > 1.15 and not _segment_clear(from, dest):
			return path_waypoint
		path_waypoint = Vector3.INF
	if _segment_clear(from, dest):
		detour_sign = 0.0
		return dest
	path_waypoint = _best_detour(from, dest)
	path_goal = dest
	return path_waypoint


func _steer_from() -> Vector3:
	# A bot pressed against a house is inside the padded footprint. Steer from just outside it.
	var from: Vector3 = fighter.global_position
	var flat := Vector2(from.x, from.z)
	for obstacle in _obstacles():
		var center: Vector2 = obstacle.c
		var half: Vector2 = obstacle.h + Vector2(BLOCK_PAD, BLOCK_PAD)
		var delta := flat - center
		if absf(delta.x) <= half.x and absf(delta.y) <= half.y:
			var push_x := half.x - absf(delta.x) + 0.35
			var push_z := half.y - absf(delta.y) + 0.35
			if push_x < push_z:
				flat.x += push_x if delta.x >= 0.0 else -push_x
			else:
				flat.y += push_z if delta.y >= 0.0 else -push_z
	return Vector3(flat.x, from.y, flat.y)


func _best_detour(from: Vector3, dest: Vector3) -> Vector3:
	var blocker := _first_blocker(from, dest)
	if blocker.is_empty():
		return dest
	var corners := _obstacle_corners(blocker)
	var center: Vector2 = blocker.c
	var path := Vector2(dest.x - from.x, dest.z - from.z)
	var lateral := Vector2(-path.y, path.x)
	if lateral.length() > 0.01:
		lateral = lateral.normalized()
	if detour_center.distance_to(center) > 0.4:
		detour_sign = 0.0
		detour_center = center
	var best: Vector3 = corners[0]
	var best_cost := 9999.0
	var best_sign := 0.0
	for corner in corners:
		var corner_flat := Vector2(corner.x, corner.z)
		var side := (corner_flat - center).dot(lateral)
		if detour_sign != 0.0 and side * detour_sign < 0.0:
			continue
		if not _segment_clear(from, corner) and from.distance_to(corner) > 1.4:
			continue
		var cost: float = from.distance_to(corner) + corner.distance_to(dest)
		if not _segment_clear(corner, dest):
			cost += 4.0
		if cost < best_cost:
			best_cost = cost
			best = corner
			best_sign = sign(side)
	if best_cost > 9000.0:
		detour_sign = 0.0
		for corner in corners:
			var cost: float = from.distance_to(corner) + corner.distance_to(dest)
			if cost < best_cost:
				best_cost = cost
				best = corner
	elif detour_sign == 0.0 and best_sign != 0.0:
		detour_sign = best_sign
	return best


func _first_blocker(from: Vector3, dest: Vector3) -> Dictionary:
	var best := {}
	var best_t := 2.0
	for obstacle in _obstacles():
		var hit_t := _segment_aabb_hit(Vector2(from.x, from.z), Vector2(dest.x, dest.z), obstacle)
		if hit_t >= 0.0 and hit_t < best_t:
			best_t = hit_t
			best = obstacle
	return best


func _segment_clear(from: Vector3, dest: Vector3) -> bool:
	return _first_blocker(from, dest).is_empty()


func _obstacles() -> Array:
	# Collision footprints from Pleasantville, used only as bot steering data.
	var boxes: Array = [
		{"c": Vector2(0.0, 0.0), "h": Vector2(FOUNTAIN_HALF, FOUNTAIN_HALF)},
		{"c": Vector2(0.0, -31.6), "h": Vector2(5.9, 5.3)},
		{"c": Vector2(7.2, -12.0), "h": Vector2(1.9, 0.9)},
		{"c": Vector2(-8.5, 13.0), "h": Vector2(1.9, 0.9)},
		{"c": Vector2(14.0, 8.0), "h": Vector2(0.9, 1.9)},
	]
	for lot in [
		Vector2(22, -18), Vector2(26, 2), Vector2(22, 20), Vector2(-8, 28), Vector2(12, 30),
		Vector2(-24, -22), Vector2(-20, 24), Vector2(12, -28), Vector2(32, -8), Vector2(-32, 12),
	]:
		boxes.append({"c": lot, "h": Vector2(4.4, 3.6)})
	return boxes


func _obstacle_corners(obstacle: Dictionary) -> Array:
	var center: Vector2 = obstacle.c
	var half: Vector2 = obstacle.h + Vector2(FOUNTAIN_CLEAR, FOUNTAIN_CLEAR)
	return [
		Vector3(center.x + half.x, 0.0, center.y + half.y),
		Vector3(center.x + half.x, 0.0, center.y - half.y),
		Vector3(center.x - half.x, 0.0, center.y + half.y),
		Vector3(center.x - half.x, 0.0, center.y - half.y),
	]


func _segment_aabb_hit(a: Vector2, b: Vector2, obstacle: Dictionary) -> float:
	var center: Vector2 = obstacle.c
	var half: Vector2 = obstacle.h + Vector2(BLOCK_PAD, BLOCK_PAD)
	var delta := b - a
	var tmin := 0.0
	var tmax := 1.0
	for axis in 2:
		var origin := a[axis]
		var dir := delta[axis]
		var min_b := center[axis] - half[axis]
		var max_b := center[axis] + half[axis]
		if abs(dir) < 0.0001:
			if origin < min_b or origin > max_b:
				return -1.0
			continue
		var inv := 1.0 / dir
		var t1 := (min_b - origin) * inv
		var t2 := (max_b - origin) * inv
		if t1 > t2:
			var tmp := t1
			t1 = t2
			t2 = tmp
		tmin = max(tmin, t1)
		tmax = min(tmax, t2)
		if tmin > tmax:
			return -1.0
	if tmax < 0.0 or tmin > 1.0:
		return -1.0
	return max(tmin, 0.0)


func _pick_target() -> Node:
	var best: Node = null
	var best_d := 9999.0
	var difficulty: int = Settings.difficulty
	for other in fighter.match_ref.fighters:
		if other == fighter or not other.alive:
			continue
		if other.team == fighter.team and not fighter.match_ref.free_for_all:
			continue
		var d: float = fighter.global_position.distance_to(other.global_position)
		if _has_los(other):
			d *= 0.7
		if Game.mode == Game.Mode.TEAM and _flat_len(other.global_position) <= SQUARE_RADIUS:
			d *= 0.62
		d += randf() * 5.0
		if other.is_local_player:
			d += 7.5 if difficulty <= 1 else 2.4
			d += float(_allies_targeting(other)) * 4.5
			if _passive_walker(other) and difficulty <= 1:
				d += 22.0
		if d < best_d:
			best_d = d
			best = other
	return best


func _allies_targeting(other: Node) -> int:
	var count := 0
	for ally in fighter.match_ref.fighters:
		if ally == fighter or not ally.alive or ally.team != fighter.team:
			continue
		if ally.is_bot and ally.brain != null and ally.brain.target == other:
			count += 1
	return count


func _square_counts() -> Array:
	var counts := [0, 0]
	for other in fighter.match_ref.fighters:
		if not other.alive:
			continue
		if _flat_len(other.global_position) <= SQUARE_RADIUS:
			counts[other.team] += 1
	return counts


func _aim_point(other: Node, difficulty: int) -> Vector3:
	var height := 1.18 if difficulty <= 1 else 1.38
	if difficulty >= 2 and randf() < 0.22:
		height = 1.62
	return other.global_position + Vector3(0, height, 0)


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


func _passive_walker(other: Node) -> bool:
	if other == null or not other.is_local_player:
		return false
	if Game.mode != Game.Mode.TEAM:
		return false
	return not other.want_fire


func _flat_len(pos: Vector3) -> float:
	return Vector2(pos.x, pos.z).length()


func _slot_index() -> int:
	var index := 1
	for other in fighter.match_ref.fighters:
		if other == fighter:
			return index
		if other.team == fighter.team:
			index += 1
	return index
