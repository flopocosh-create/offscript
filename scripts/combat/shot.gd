extends RefCounted

## Camera-aligned hitscan. Walls stop the ray before anyone behind them.


static func trace(space: PhysicsDirectSpaceState3D, origin: Vector3, direction: Vector3, shooter: Node, match_ref: Node, damage: float, head_mult: float, reach: float, ricochets: int, apply := true) -> Dictionary:
	var result := {
		"hit": false,
		"point": origin + direction * reach,
		"normal": Vector3.UP,
		"victim": null,
		"headshot": false,
		"blocked": false,
		"segments": [],
	}
	var from := origin
	var dir := direction.normalized()
	var left := reach
	var bounces := ricochets
	var exclude := _exclude(shooter)
	while left > 0.05:
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * left)
		query.collision_mask = 1 | 2 | 4
		query.collide_with_areas = false
		query.collide_with_bodies = true
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			result.segments.append([from, from + dir * left])
			result.point = from + dir * left
			return result
		var point: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		result.segments.append([from, point])
		result.hit = true
		result.point = point
		result.normal = normal
		var collider = hit.collider
		if collider != null and collider.has_meta("fighter"):
			var victim = collider.get_meta("fighter")
			if victim != null and victim != shooter and victim.alive:
				var same_team: bool = shooter != null and victim.team == shooter.team and match_ref != null and not match_ref.free_for_all
				if same_team:
					result.blocked = true
					return result
				var headshot: bool = collider.has_meta("headshot")
				var amount := damage * (head_mult if headshot else 1.0)
				result.victim = victim
				result.headshot = headshot
				if apply:
					if match_ref != null and match_ref.has_method("resolve_hit"):
						match_ref.resolve_hit(victim, amount, shooter, headshot)
					elif victim.has_method("apply_damage"):
						victim.apply_damage(amount, shooter, headshot)
				return result
		# Solid world. Ricochet only while a bounce remains.
		if bounces > 0 and normal.length() > 0.1:
			bounces -= 1
			var travelled := from.distance_to(point)
			left -= travelled
			dir = dir.bounce(normal.normalized()).normalized()
			from = point + normal.normalized() * 0.04
			continue
		result.blocked = true
		return result
	return result


static func _exclude(shooter: Node) -> Array[RID]:
	var exclude: Array[RID] = []
	if shooter is CollisionObject3D:
		exclude.append(shooter.get_rid())
	if shooter != null and shooter.get("head_body") != null:
		exclude.append(shooter.head_body.get_rid())
	return exclude
