extends Control


func _ready() -> void:
	GameState.has_checkpoint = false
	GameState.checkpoint_position = Vector2.ZERO
	GameState.checkpoint_scene = ""


func _on_return_button_pressed() -> void:
	GameState.reset_run()
	get_tree().change_scene_to_file("res://menus/MainMenu.tscn")
