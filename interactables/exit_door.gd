extends Area2D

@export_file("*.tscn") var next_scene: String = ""

@onready var prompt: Label = $Label
@onready var door_visual: AnimatedSprite2D = $DoorVisual
@onready var door_sfx: AudioStreamPlayer = $DoorSFX

var player_inside: bool = false
var player: Node2D = null
var is_opening: bool = false


func _ready() -> void:
	prompt.visible = false
	door_visual.animation = "open"
	door_visual.stop()
	door_visual.frame = 0


func _process(_delta: float) -> void:
	if player_inside and is_instance_valid(player) and not bool(player.get("is_dead")) and Input.is_action_just_pressed("interact") and not is_opening:
		_start_opening()


func _start_opening() -> void:
	
	is_opening = true
	prompt.visible = false
	
	door_sfx.play()
	
	door_visual.frame = 0
	door_visual.play("open")
	
	print("PUERTA ACTIVADA")


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = true
		player = body

		if not is_opening:
			prompt.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false
		prompt.visible = false


func _on_door_visual_animation_finished() -> void:
	if door_visual.animation != "open" or not is_opening:
		return

	var active_player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(active_player) or active_player.is_dead:
		return

	if next_scene.is_empty():
		print("ExitDoor: no hay una escena asignada en Next Scene.")
		is_opening = false
		return

	GameState.has_checkpoint = false
	GameState.checkpoint_position = Vector2.ZERO
	GameState.checkpoint_scene = ""

	get_tree().change_scene_to_file(next_scene)
