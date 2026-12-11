extends Node

## Boot entry scene. Routes immediately to the Main Menu.

func _ready() -> void:
	call_deferred("_go_menu")


func _go_menu() -> void:
	GameManager.open_main_menu()
