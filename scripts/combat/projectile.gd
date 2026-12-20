extends Node3D

## Visible tracer only. Damage is resolved by hitscan before this is spawned.

var life := 0.08
var age := 0.0

func setup_tracer(from: Vector3, to: Vector3) -> void:
	var delta: Vector3 = to - from
	var length: float = max(delta.length(), 0.05)
	global_position = from + delta * 0.5
	if delta.length() > 0.01 and abs(delta.normalized().dot(Vector3.UP)) < 0.98:
		look_at(to, Vector3.UP)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.015, 0.015, length)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.08, 0.08, 0.08, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = mat
	add_child(mesh)


func _process(delta: float) -> void:
	age += delta
	if age >= life:
		queue_free()
