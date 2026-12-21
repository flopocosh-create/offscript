extends AnimatableBody3D

## Predictable side-to-side lift for the practice range.

var origin := Vector3.ZERO
var amplitude := 3.2
var rate := 0.7
var age := 0.0


func setup(at: Vector3) -> void:
	origin = at
	position = at
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true


func _physics_process(delta: float) -> void:
	age += delta
	var next := origin
	next.x += sin(age * rate) * amplitude
	global_position = next
