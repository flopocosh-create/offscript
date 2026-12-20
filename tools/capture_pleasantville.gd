extends SceneTree

func _initialize() -> void:
	await process_frame
	var world_script = load("res://scripts/world/pleasantville.gd")
	var world: Node3D = world_script.new()
	root.add_child(world)
	world.build()
	var cam := Camera3D.new()
	cam.fov = 68.0
	root.add_child(cam)
	cam.current = true
	await _shot(cam, Vector3(3.4, 1.7, 22.5), Vector3(0, 2.6, -2), "/tmp/pleasantville_south_spawn.png")
	await _shot(cam, Vector3(-6.4, 1.8, -18.8), Vector3(0, 4.6, -33), "/tmp/pleasantville_theatre.png")
	await _shot(cam, Vector3(2.6, 1.7, 9.2), Vector3(0, 2.4, 0), "/tmp/pleasantville_square_statue.png")
	await _shot(cam, Vector3(-18.8, 1.7, 17.6), Vector3(-30, 3.2, 14), "/tmp/pleasantville_diner.png")
	await _shot(cam, Vector3(16.5, 1.7, 8.5), Vector3(26, 3.2, 2.0), "/tmp/pleasantville_east_houses.png")
	await _shot(cam, Vector3(20.5, 2.4, -24.5), Vector3(34, 6.2, -22), "/tmp/pleasantville_factory.png")
	await _shot(cam, Vector3(-24, 1.7, 12.5), Vector3(-24, 2.4, 0), "/tmp/pleasantville_tunnel.png")
	await _shot(cam, Vector3(48.5, 1.8, 18.5), Vector3(40, 7.4, 8), "/tmp/pleasantville_water_tower.png")
	await _shot(cam, Vector3(-22, 20, 36), Vector3(2, 2.0, -6), "/tmp/pleasantville_overview.png")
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
