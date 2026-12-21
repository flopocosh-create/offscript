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
	await _shot(cam, Vector3(-2.6, 1.7, 21.6), Vector3(-1.2, 2.3, 0.4), "/tmp/pleasantville_south_spawn.png")
	await _shot(cam, Vector3(-1.8, 2.15, -16.2), Vector3(2.8, 5.1, -33), "/tmp/pleasantville_theatre.png")
	await _shot(cam, Vector3(2.6, 1.7, 9.2), Vector3(0, 2.4, 0), "/tmp/pleasantville_square_statue.png")
	await _shot(cam, Vector3(-18.8, 1.7, 17.6), Vector3(-30, 3.2, 14), "/tmp/pleasantville_diner.png")
	await _shot(cam, Vector3(14.4, 2.0, -4.2), Vector3(25.6, 4.2, 1.8), "/tmp/pleasantville_east_houses.png")
	await _shot(cam, Vector3(19.4, 2.7, -27.4), Vector3(32.2, 5.0, -21.6), "/tmp/pleasantville_factory.png")
	await _shot(cam, Vector3(-24, 1.9, 16.8), Vector3(-24, 5.1, 1.4), "/tmp/pleasantville_tunnel.png")
	await _shot(cam, Vector3(48.5, 1.8, 18.5), Vector3(40, 7.4, 8), "/tmp/pleasantville_water_tower.png")
	await _shot(cam, Vector3(1.6, 1.85, 21.4), Vector3(-0.3, 2.5, -3.4), "/tmp/pleasantville_overview.png")
	await _shot(cam, Vector3(-18, 16, 28), Vector3(2, 2.0, -4), "/tmp/pleasantville_aerial.png")
	await _shot(cam, Vector3(0.2, 1.62, 21.2), Vector3(0.0, 3.6, 3.2), "/tmp/pleasantville_night_street.png")
	await _shot(cam, Vector3(-18.8, 1.7, 17.6), Vector3(-30, 3.0, 14), "/tmp/pleasantville_night_diner.png")
	await _shot(cam, Vector3(0.2, 1.7, -16.8), Vector3(0.1, 4.6, -32.4), "/tmp/pleasantville_night_theatre.png")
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
