extends Node

var has_checkpoint: bool = false
var checkpoint_position: Vector2 = Vector2.ZERO
var checkpoint_scene: String = ""

var max_health_bonus: int = 0
var max_mana_bonus: float = 0.0

var used_altars: Dictionary = {}


func reset_run() -> void:
	has_checkpoint = false
	checkpoint_position = Vector2.ZERO
	checkpoint_scene = ""
	max_health_bonus = 0
	max_mana_bonus = 0.0
	used_altars.clear()
