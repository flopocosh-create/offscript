extends SceneTree

func _initialize() -> void:
	print("METHOD ", RenderingServer.get_current_rendering_method())
	print("ADAPTER ", RenderingServer.get_video_adapter_name())
	print("VENDOR ", RenderingServer.get_video_adapter_vendor())
	print("API ", RenderingServer.get_video_adapter_api_version())
	print("TYPE ", RenderingServer.get_video_adapter_type())
	quit()
