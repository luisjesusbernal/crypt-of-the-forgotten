extends Area2D

const SPEED = 500.0
const MAX_DISTANCE = 760.0

@onready var fireball_visual: AnimatedSprite2D = $FireballVisual

var direction = 1.0
var distance_traveled: float = 0.0


func _ready() -> void:
	fireball_visual.flip_h = direction < 0


func _physics_process(delta: float) -> void:
	var movement := SPEED * delta

	position.x += movement * direction
	distance_traveled += movement

	if distance_traveled >= MAX_DISTANCE:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	# Las bolas de fuego del jugador no afectan al propio jugador.
	if body.is_in_group("player"):
		return

	# Si golpea a un enemigo, le hace daño.
	if body.is_in_group("enemy") and body.has_method("take_damage"):
		body.take_damage(1)

	# Si golpea enemigo, suelo, pared, etc., desaparece.
	queue_free()
