extends Control

@export var menu_music: AudioStream


func _ready() -> void:
	MusicManager.play_music(menu_music)
	for button in [$NewGameButton, $QuitButton]:
		button.mouse_entered.connect(_set_button_color.bind(button, Color(1.0, 0.85, 0.55)))
		button.mouse_exited.connect(_set_button_color.bind(button, Color.WHITE))
		button.button_down.connect(_set_button_color.bind(button, Color(0.72, 0.68, 0.62)))
		button.button_up.connect(_set_button_color.bind(button, Color.WHITE))


func _on_new_game_button_pressed() -> void:
	GameState.reset_run()
	get_tree().change_scene_to_file("res://menus/Intro.tscn")


func _on_quit_button_pressed() -> void:
	get_tree().quit()


func _set_button_color(button: TextureButton, color: Color) -> void:
	button.modulate = color
