extends SceneTree

func _initialize() -> void:
	await process_frame
	var world_script = load("res://scripts/world/pleasantville.gd")
	var world: Node3D = world_script.new()
	root.add_child(world)
	world.build()
	var cam := Camera3D.new()
	cam.fov = 70.0
	root.add_child(cam)
	cam.current = true
	await _shot(cam, Vector3(3.2, 1.7, 24.5), Vector3(0, 2.4, -4), "/tmp/pleasantville_south_spawn.png")
	await _shot(cam, Vector3(4.5, 1.7, -16.5), Vector3(0, 8.5, -34), "/tmp/pleasantville_north_church.png")
	await _shot(cam, Vector3(2.4, 1.7, 9.4), Vector3(0, 2.0, 0), "/tmp/pleasantville_square_fountain.png")
	await _shot(cam, Vector3(-10, 1.7, 8), Vector3(-28, 2.6, 2), "/tmp/pleasantville_square_market.png")
	await _shot(cam, Vector3(16.5, 1.7, 6.5), Vector3(26, 2.6, 2), "/tmp/pleasantville_east_houses.png")
	await _shot(cam, Vector3(-18, 18, 34), Vector3(0, 2.0, -4), "/tmp/pleasantville_overview.png")
	print("PLEASANTVILLE_CAPTURE_OK")
	quit(0)


func _shot(cam: Camera3D, from: Vector3, look: Vector3, path: String) -> void:
	cam.global_position = from
	cam.look_at(look, Vector3.UP)
	await process_frame
	await create_timer(0.45).timeout
	for i in 6:
		await process_frame
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(path)
	print("WROTE ", path)
