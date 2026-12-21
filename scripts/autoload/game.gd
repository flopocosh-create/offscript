extends Node

enum Mode { DUEL, BRAWL, HOST, CLIENT, RANGE, TEAM }

var mode: Mode = Mode.DUEL
var join_address := "127.0.0.1"
var join_port := 7777
var last_result := ""
var hero := "Racket"

func start_range() -> void:
	mode = Mode.RANGE
	_open_match()


func start_duel() -> void:
	mode = Mode.DUEL
	_open_match()


func start_brawl() -> void:
	mode = Mode.BRAWL
	_open_match()


func start_team() -> void:
	mode = Mode.TEAM
	_open_match()


func host_lan() -> void:
	mode = Mode.HOST
	_open_match()


func join_lan(address: String) -> void:
	mode = Mode.CLIENT
	join_address = address.strip_edges()
	if join_address == "":
		join_address = "127.0.0.1"
	_open_match()


func _open_match() -> void:
	get_tree().change_scene_to_file("res://scenes/loading.tscn")


func return_to_menu() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
