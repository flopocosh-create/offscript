extends RefCounted

## Camera-aligned hitscan. Walls stop the ray before anyone behind them.
## Allies and downed bodies do not eat the shot. Damage falls off with travel.


static func trace(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3, shooter: Node, match_ref: Node, damage: float, head_mult: float, reach: float, ricochets: int, apply := true, falloff_start := 999.0, falloff_end := 999.0, falloff_min := 1.0) -> Dictionary:
	var result := {
		"hit": false,
		"point": origin + direction * reach,
		"normal": Vector3.UP,
		"victim": null,
		"headshot": false,
		"blocked": false,
		"applied": false,
		"damage": 0.0,
		"segments": [],
		"collider": null,
	}
	var from := origin
	var dir := direction.normalized()
	var left := reach
	var bounces := ricochets
	var travelled := 0.0
	var exclude := _exclude(shooter)
	while left > 0.05:
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * left)
		query.collision_mask = 1 | 2 | 4
		query.collide_with_areas = false
		query.collide_with_bodies = true
		query.hit_from_inside = true
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			result.segments.append([from, from + dir * left])
			result.point = from + dir * left
			return result
		var point: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		var step := from.distance_to(point)
		result.segments.append([from, point])
		result.hit = true
		result.point = point
		result.normal = normal
		travelled += step
		var collider = hit.collider
		result.collider = collider
		if collider != null and collider.has_meta("fighter"):
			var victim = collider.get_meta("fighter")
			if victim == shooter:
				_exclude_fighter(exclude, victim, collider)
				left -= step
				from = point + dir * 0.03
				continue
			if victim != null and victim.alive:
				var same_team: bool = shooter != null and victim.team == shooter.team and match_ref != null and not match_ref.free_for_all
				if same_team:
					_exclude_fighter(exclude, victim, collider)
					left -= step
					from = point + dir * 0.03
					continue
				var headshot: bool = collider.has_meta("headshot")
				var amount := damage * (head_mult if headshot else 1.0)
				amount *= _falloff(travelled, falloff_start, falloff_end, falloff_min)
				result.victim = victim
				result.headshot = headshot
				result.damage = amount
				if apply:
					if match_ref != null and match_ref.has_method("resolve_hit"):
						result.applied = bool(match_ref.resolve_hit(victim, amount, shooter, headshot))
					elif victim.has_method("apply_damage"):
						result.applied = bool(victim.apply_damage(amount, shooter, headshot))
				else:
					result.applied = true
				return result
			# Downed body. Keep the ray going so a corpse cannot soak shots.
			_exclude_fighter(exclude, victim, collider)
			left -= step
			from = point + dir * 0.03
			continue
		# Solid world. Ricochet only while a bounce remains.
		if bounces > 0 and normal.length() > 0.1:
			bounces -= 1
			left -= step
			dir = dir.bounce(normal.normalized()).normalized()
			from = point + normal.normalized() * 0.04
			continue
		if collider != null and collider.has_method("on_shot"):
			collider.on_shot(point, dir, damage)
		result.blocked = true
		return result
	return result


static func _falloff(distance: float, start: float, finish: float, floor_mult: float) -> float:
	if distance <= start:
		return 1.0
	if distance >= finish or finish <= start:
		return floor_mult
	var t := (distance - start) / (finish - start)
	return lerpf(1.0, floor_mult, t)


static func _exclude(shooter: Node) -> Array[RID]:
	var exclude: Array[RID] = []
	_exclude_fighter(exclude, shooter, shooter if shooter is CollisionObject3D else null)
	return exclude


static func _exclude_fighter(exclude: Array[RID], fighter: Node, collider: Object) -> void:
	if collider is CollisionObject3D:
		var rid: RID = collider.get_rid()
		if not exclude.has(rid):
			exclude.append(rid)
	if fighter is CollisionObject3D:
		var body_rid: RID = fighter.get_rid()
		if not exclude.has(body_rid):
			exclude.append(body_rid)
	if fighter != null and fighter.get("head_body") != null:
		var head_rid: RID = fighter.head_body.get_rid()
		if not exclude.has(head_rid):
			exclude.append(head_rid)
	if fighter != null:
		for child in fighter.get_children():
			if child is CollisionObject3D:
				var child_rid: RID = child.get_rid()
				if not exclude.has(child_rid):
					exclude.append(child_rid)
