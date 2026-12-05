extends CharacterBody2D

const MOVE_SPEED = 55.0
const DETECTION_RANGE = 330.0
const ATTACK_RANGE = 100.0
const ATTACK_COOLDOWN = 1.15
const TURN_DELAY = 0.55
const HURT_DURATION = 0.35

var health: int = 8
var is_attacking: bool = false
var has_dealt_damage: bool = false
var attack_cooldown_left: float = 0.0
var facing_direction: float = 1.0
var turn_target_direction: float = 1.0
var turn_time_left: float = 0.0
var is_hurt: bool = false
var hurt_time_left: float = 0.0
var is_dead: bool = false

@onready var player = get_tree().get_first_node_in_group("player")
@onready var skeleton_visual: AnimatedSprite2D = $SkeletonVisual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_area: Area2D = $DamageArea
@onready var damage_area_collision: CollisionShape2D = $DamageArea/CollisionShape2D
@onready var attack_sfx: AudioStreamPlayer = $AttackSFX
@onready var hurt_sfx: AudioStreamPlayer = $HurtSFX
@onready var death_sfx: AudioStreamPlayer = $DeathSFX


func take_damage(amount: int) -> void:
	if is_dead:
		return
	health -= amount
	if health <= 0:
		die()
		return
	hurt_sfx.play()
	# Heavy attacks cannot be interrupted once committed.
	if is_attacking:
		return
	is_attacking = false
	has_dealt_damage = false
	is_hurt = true
	hurt_time_left = HURT_DURATION
	velocity.x = 0
	skeleton_visual.play("hurt")


func die() -> void:
	if is_dead:
		return
	is_dead = true
	skeleton_visual.z_index = -1
	death_sfx.play()
	is_attacking = false
	is_hurt = false
	has_dealt_damage = false
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	damage_area.set_deferred("monitoring", false)
	damage_area_collision.set_deferred("disabled", true)
	skeleton_visual.play("death")


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return

	if not is_on_floor():
		velocity += get_gravity() * delta
	if attack_cooldown_left > 0.0:
		attack_cooldown_left -= delta

	var distance_to_player = global_position.distance_to(player.global_position)
	var direction = sign(player.global_position.x - global_position.x)

	if is_hurt:
		velocity.x = 0
		hurt_time_left -= delta
		if hurt_time_left <= 0.0:
			is_hurt = false
		move_and_slide()
		return

	if is_attacking:
		velocity.x = 0
		move_and_slide()
		return

	if direction != 0 and direction != facing_direction:
		if turn_target_direction != direction:
			turn_target_direction = direction
			turn_time_left = TURN_DELAY
		if turn_time_left > 0.0:
			turn_time_left -= delta
			velocity.x = 0
			skeleton_visual.play("idle")
			move_and_slide()
			return
		facing_direction = direction
		skeleton_visual.flip_h = facing_direction < 0
	else:
		turn_target_direction = facing_direction
		turn_time_left = 0.0

	if distance_to_player <= ATTACK_RANGE:
		velocity.x = 0
		if attack_cooldown_left <= 0.0:
			is_attacking = true
			has_dealt_damage = false
			skeleton_visual.play("attack")
		else:
			skeleton_visual.play("idle")
	elif distance_to_player <= DETECTION_RANGE:
		velocity.x = facing_direction * MOVE_SPEED
		skeleton_visual.play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0, MOVE_SPEED)
		skeleton_visual.play("idle")
	move_and_slide()


func _on_skeleton_visual_animation_finished() -> void:
	if skeleton_visual.animation == "attack":
		is_attacking = false
		attack_cooldown_left = ATTACK_COOLDOWN
	elif skeleton_visual.animation == "death":
		skeleton_visual.stop()
		skeleton_visual.frame = skeleton_visual.sprite_frames.get_frame_count("death") - 1
		set_physics_process(false)


func _on_skeleton_visual_frame_changed() -> void:
	if skeleton_visual == null or not is_instance_valid(player) or player.is_dead:
		return
	if skeleton_visual.animation == "attack" and skeleton_visual.frame == 1 and not has_dealt_damage:
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player <= ATTACK_RANGE and player.has_method("take_damage"):
			attack_sfx.play()
			player.take_damage(2, global_position)
			has_dealt_damage = true
