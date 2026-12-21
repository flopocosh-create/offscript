extends Node3D

## Extra first-person motion. fighter.gd still owns sway, recoil, and reload dip
## on the ViewGun root. This node only moves the named gun parts and the off hand.

var _gun := ""
var _rest: Dictionary = {}


func setup(gun_name: String) -> void:
	_gun = gun_name
	for part_name in ["Drum", "Mag", "Pump", "Bolt", "Tank", "HandL", "HandR"]:
		var part := find_child(part_name, true, false)
		if part is Node3D:
			_rest[part_name] = (part as Node3D).transform


func _process(_delta: float) -> void:
	var fighter := _fighter()
	if fighter == null:
		return
	var reload_t := 0.0
	if fighter.reloading > 0.0 and fighter.RELOAD_TIME > 0.0:
		reload_t = sin((1.0 - fighter.reloading / fighter.RELOAD_TIME) * PI)
	var kick := 0.0
	if fighter.muzzle_left > 0.0:
		kick = 1.0
	_pose("Drum", Vector3(0, 0, reload_t * 0.08), Vector3(reload_t * 1.4, 0, 0))
	_pose("Mag", Vector3(0, -reload_t * 0.12, 0), Vector3(reload_t * 0.4, 0, 0))
	_pose("Pump", Vector3(0, 0, reload_t * 0.10 + kick * 0.03), Vector3.ZERO)
	_pose("Bolt", Vector3(kick * 0.03, 0, reload_t * 0.04), Vector3(0, 0, kick * 0.5))
	_pose("Tank", Vector3(0, -reload_t * 0.06, 0), Vector3(0, reload_t * 0.8, 0))
	_pose("HandL", Vector3(0, -reload_t * 0.05, reload_t * 0.04), Vector3(reload_t * 0.3, 0, 0))
	_pose("HandR", Vector3(0, 0, kick * 0.02), Vector3(-kick * 0.08, 0, 0))


func _pose(part_name: String, offset: Vector3, spin: Vector3) -> void:
	if not _rest.has(part_name):
		return
	var part := find_child(part_name, true, false) as Node3D
	if part == null:
		return
	var rest: Transform3D = _rest[part_name]
	part.transform = rest
	part.position += offset
	part.rotate_object_local(Vector3.RIGHT, spin.x)
	part.rotate_object_local(Vector3.UP, spin.y)
	part.rotate_object_local(Vector3.BACK, spin.z)


func _fighter() -> Node:
	var node: Node = self
	while node != null:
		if node.get("reloading") != null and node.get("hero_name") != null:
			return node
		node = node.get_parent()
	return null
