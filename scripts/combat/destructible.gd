extends StaticBody3D

## Practice-range prop. Breaks from shots, never used as competitive cover.

var health := 22.0
var broken := false
var debris: Node = null
var tint := Color(0.55, 0.42, 0.28)


func setup(p_health: float, p_tint: Color, pool: Node) -> void:
	health = p_health
	tint = p_tint
	debris = pool
	collision_layer = 1
	collision_mask = 0
	set_meta("destructible", true)


func on_shot(_point: Vector3, direction: Vector3, damage: float) -> void:
	if broken:
		return
	health -= damage
	if health > 0.0:
		return
	broken = true
	collision_layer = 0
	visible = false
	if debris != null and debris.has_method("burst"):
		debris.burst(global_position, direction.normalized() * 2.4, 5, tint)
