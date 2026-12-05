extends CharacterBody2D

const MOVE_SPEED = 70.0
const DETECTION_RANGE = 520.0
const PREFERRED_RANGE = 260.0
const TOO_CLOSE_RANGE = 150.0
const ATTACK_COOLDOWN = 1.55
const HURT_DURATION = 0.45
const PROJECTILE_SCENE = preload("res://enemies/enemy_projectile.tscn")

var health: int = 3
var is_attacking: bool = false
var has_fired: bool = false
var attack_cooldown_left: float = 0.0
var facing_direction: float = 1.0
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
	is_attacking = false
	has_fired = false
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

	var offset: Vector2 = player.global_position - global_position
	var distance_to_player := offset.length()
	if absf(offset.x) > 1.0:
		facing_direction = signf(offset.x)
		skeleton_visual.flip_h = facing_direction < 0

	if distance_to_player <= DETECTION_RANGE:
		if attack_cooldown_left <= 0.0 and distance_to_player <= PREFERRED_RANGE + 80.0:
			is_attacking = true
			has_fired = false
			velocity.x = 0
			skeleton_visual.play("attack")
		elif distance_to_player < TOO_CLOSE_RANGE:
			velocity.x = -facing_direction * MOVE_SPEED
			skeleton_visual.play("walk")
		elif distance_to_player > PREFERRED_RANGE:
			velocity.x = facing_direction * MOVE_SPEED
			skeleton_visual.play("walk")
		else:
			velocity.x = 0
			skeleton_visual.play("idle")
	else:
		velocity.x = move_toward(velocity.x, 0, MOVE_SPEED)
		skeleton_visual.play("idle")

	move_and_slide()


func _shoot_projectile() -> void:
	if player == null or not is_instance_valid(player):
		return

	var projectile = PROJECTILE_SCENE.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector2(45.0 * facing_direction, -10.0)
	projectile.direction = (player.global_position - projectile.global_position).normalized()
	projectile.speed = 380.0
	projectile.damage = 1
	projectile.get_node("FireballVisual").flip_h = facing_direction < 0
	attack_sfx.play()


func _on_skeleton_visual_frame_changed() -> void:
	if skeleton_visual == null or not is_instance_valid(player) or player.is_dead:
		return
	if skeleton_visual.animation == "attack" and skeleton_visual.frame == 1 and not has_fired:
		has_fired = true
		_shoot_projectile()


func _on_skeleton_visual_animation_finished() -> void:
	if skeleton_visual.animation == "attack":
		is_attacking = false
		attack_cooldown_left = ATTACK_COOLDOWN
	elif skeleton_visual.animation == "death":
		skeleton_visual.stop()
		skeleton_visual.frame = skeleton_visual.sprite_frames.get_frame_count("death") - 1
		set_physics_process(false)
