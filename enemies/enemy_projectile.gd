extends Area2D

@export var speed: float = 380.0
@export var damage: int = 1
@export var lifetime: float = 3.0

var direction: Vector2 = Vector2.LEFT


func _physics_process(delta: float) -> void:
	global_position += direction.normalized() * speed * delta
	lifetime -= delta

	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	if body.is_in_group("enemy"):
		return

	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage, global_position - direction.normalized() * 24.0)
		queue_free()
		return

	queue_free()
