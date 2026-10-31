extends CharacterBody2D

const MOVE_SPEED = 78.0
const MELEE_RANGE = 105.0
const ATTACK_COOLDOWN = 1.15
const HURT_DURATION = 0.5
const PROJECTILE_SCENE = preload("res://enemies/enemy_projectile.tscn")

var max_health: int = 30
var health: int = 30
var is_attacking: bool = false
var has_dealt_damage: bool = false
var is_hurt: bool = false
var is_dead: bool = false
var hurt_time_left: float = 0.0
var attack_cooldown_left: float = 1.0
var facing_direction: float = -1.0
var attack_mode: String = "melee"
var attack_counter: int = 0

@onready var player = get_tree().get_first_node_in_group("player")
@onready var skeleton_visual: AnimatedSprite2D = $SkeletonVisual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_area: Area2D = $DamageArea
@onready var damage_area_collision: CollisionShape2D = $DamageArea/CollisionShape2D
@onready var attack_sfx: AudioStreamPlayer = $AttackSFX
@onready var hurt_sfx: AudioStreamPlayer = $HurtSFX
@onready var death_sfx: AudioStreamPlayer = $DeathSFX
@onready var health_bar: ProgressBar = $BossHealthBar


func _ready() -> void:
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health


func take_damage(amount: int) -> void:
	if is_dead:
		return
	health = max(health - amount, 0)
	health_bar.value = health
	if health <= 0:
		die()
		return
	hurt_sfx.play()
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
	death_sfx.play()
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	damage_area.monitoring = false
	damage_area_collision.set_deferred("disabled", true)
	health_bar.visible = false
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

	if attack_cooldown_left <= 0.0:
		attack_counter += 1
		if distance_to_player <= MELEE_RANGE and attack_counter % 3 != 0:
			attack_mode = "melee"
		else:
			attack_mode = "ranged"
		is_attacking = true
		has_dealt_damage = false
		skeleton_visual.play("attack")
	else:
		var phase_speed := MOVE_SPEED if health > max_health / 2 else MOVE_SPEED * 1.35
		if distance_to_player > MELEE_RANGE * 0.8:
			velocity.x = facing_direction * phase_speed
			skeleton_visual.play("walk")
		else:
			velocity.x = 0
			skeleton_visual.play("idle")

	move_and_slide()


func _shoot_spread() -> void:
	if player == null or not is_instance_valid(player):
		return
	var origin := global_position + Vector2(70.0 * facing_direction, -18.0)
	var base_direction: Vector2 = ((player as Node2D).global_position - origin).normalized()
	var angles: Array[float] = [-0.16, 0.0, 0.16]
	if health <= max_health / 2:
		angles = [-0.28, -0.14, 0.0, 0.14, 0.28]

	for angle in angles:
		var projectile = PROJECTILE_SCENE.instantiate()
		get_tree().current_scene.add_child(projectile)
		projectile.global_position = origin
		projectile.direction = base_direction.rotated(angle)
		projectile.speed = 430.0
		projectile.damage = 1
		projectile.get_node("FireballVisual").modulate = Color(1.0, 0.35, 0.15, 1.0)
		projectile.get_node("FireballVisual").flip_h = facing_direction < 0
	attack_sfx.play()


func _on_skeleton_visual_frame_changed() -> void:
	if skeleton_visual == null or skeleton_visual.animation != "attack" or skeleton_visual.frame != 1 or has_dealt_damage:
		return
	has_dealt_damage = true
	if attack_mode == "ranged":
		_shoot_spread()
	elif player != null and global_position.distance_to(player.global_position) <= MELEE_RANGE:
		attack_sfx.play()
		if player.has_method("take_damage"):
			player.take_damage(2, global_position)


func _on_skeleton_visual_animation_finished() -> void:
	if skeleton_visual.animation == "attack":
		is_attacking = false
		attack_cooldown_left = 0.75 if health <= max_health / 2 else ATTACK_COOLDOWN
	elif skeleton_visual.animation == "death":
		skeleton_visual.stop()
		skeleton_visual.frame = skeleton_visual.sprite_frames.get_frame_count("death") - 1
		set_physics_process(false)
		await get_tree().create_timer(1.5).timeout
		GameState.has_checkpoint = false
		get_tree().change_scene_to_file("res://menus/Ending.tscn")
