extends CharacterBody2D

const MOVE_SPEED = 85.0
const MELEE_RANGE = 155.0
const MELEE_HEIGHT = 92.0
const ATTACK_COOLDOWN = 1.0
const PHASE_TWO_COOLDOWN = 0.68
const PROJECTILE_SCENE = preload("res://enemies/enemy_projectile.tscn")
const PHASE_ONE_COLOR = Color(1.0, 0.74, 0.68)
const PHASE_TWO_COLOR = Color(1.0, 0.43, 0.30)
const WINDUP_COLOR = Color(1.0, 0.93, 0.62)

var max_health: int = 30
var health: int = 30
var is_attacking: bool = false
var has_dealt_damage: bool = false
var is_dead: bool = false
var attack_cooldown_left: float = 0.8
var hit_flash_left: float = 0.0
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
	skeleton_visual.flip_h = true
	skeleton_visual.modulate = PHASE_ONE_COLOR
	skeleton_visual.play("idle")


func take_damage(amount: int) -> void:
	if is_dead:
		return
	health = maxi(health - amount, 0)
	health_bar.value = health
	if health == 0:
		die()
		return
	# Super armor: damage still counts, but no hit can cancel a boss attack.
	hurt_sfx.play()
	hit_flash_left = 0.12


func die() -> void:
	if is_dead:
		return
	is_dead = true
	is_attacking = false
	death_sfx.play()
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	damage_area.set_deferred("monitoring", false)
	damage_area_collision.set_deferred("disabled", true)
	health_bar.hide()
	$BossName.hide()
	# Remove leftover enemy projectiles before the victory transition.
	for projectile in get_tree().get_nodes_in_group("enemy_projectile"):
		projectile.queue_free()
	skeleton_visual.z_index = -1
	skeleton_visual.modulate = Color.WHITE
	skeleton_visual.speed_scale = 1.0
	skeleton_visual.play("death")


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if not is_on_floor():
		velocity += get_gravity() * delta
	if player.is_dead:
		velocity.x = 0.0
		move_and_slide()
		return

	hit_flash_left = maxf(0.0, hit_flash_left - delta)
	var phase_two: bool = health * 2 <= max_health
	var base_color: Color = PHASE_TWO_COLOR if phase_two else PHASE_ONE_COLOR
	if hit_flash_left > 0.0:
		skeleton_visual.modulate = Color(1.0, 1.0, 1.0)
	elif is_attacking and not has_dealt_damage:
		skeleton_visual.modulate = WINDUP_COLOR
	else:
		skeleton_visual.modulate = base_color

	if is_attacking:
		velocity.x = 0.0
		move_and_slide()
		return

	attack_cooldown_left = maxf(0.0, attack_cooldown_left - delta)
	var offset: Vector2 = player.global_position - global_position
	var distance_x: float = absf(offset.x)
	if distance_x > 1.0:
		facing_direction = signf(offset.x)
		skeleton_visual.flip_h = facing_direction < 0.0

	if attack_cooldown_left <= 0.0:
		attack_counter += 1
		# Close-range pressure always triggers a telegraphed slam; ranged attacks
		# are reserved for a player who has moved away.
		attack_mode = "melee" if distance_x <= MELEE_RANGE else "ranged"
		is_attacking = true
		has_dealt_damage = false
		velocity.x = 0.0
		skeleton_visual.speed_scale = 1.15 if phase_two else 1.0
		skeleton_visual.play("attack")
		skeleton_visual.set_frame_and_progress(0, 0.0)
	elif distance_x > MELEE_RANGE * 0.72:
		velocity.x = facing_direction * MOVE_SPEED * (1.3 if phase_two else 1.0)
		skeleton_visual.play("walk")
	else:
		velocity.x = 0.0
		skeleton_visual.play("idle")
	move_and_slide()


func _shoot_spread() -> void:
	if not is_instance_valid(player) or player.is_dead:
		return
	var origin: Vector2 = global_position + Vector2(70.0 * facing_direction, -18.0)
	var base_direction: Vector2 = (player.global_position - origin).normalized()
	if base_direction.is_zero_approx():
		base_direction = Vector2(facing_direction, 0.0)
	var angles: Array[float] = [-0.16, 0.0, 0.16]
	if health * 2 <= max_health:
		angles = [-0.28, -0.14, 0.0, 0.14, 0.28]
	for angle in angles:
		var projectile = PROJECTILE_SCENE.instantiate()
		get_tree().current_scene.add_child(projectile)
		projectile.global_position = origin
		projectile.direction = base_direction.rotated(angle)
		projectile.speed = 410.0
		projectile.damage = 1
		projectile.get_node("FireballVisual").modulate = Color(1.0, 0.35, 0.15, 1.0)
		projectile.get_node("FireballVisual").flip_h = facing_direction < 0.0


func _on_skeleton_visual_frame_changed() -> void:
	if skeleton_visual == null or is_dead or not is_attacking or has_dealt_damage:
		return
	if skeleton_visual.animation != "attack" or skeleton_visual.frame != 3:
		return
	has_dealt_damage = true
	attack_sfx.play()
	if not is_instance_valid(player) or player.is_dead:
		return
	if attack_mode == "ranged":
		_shoot_spread()
	else:
		var offset: Vector2 = player.global_position - global_position
		if absf(offset.x) <= MELEE_RANGE and absf(offset.y) <= MELEE_HEIGHT:
			# A committed, avoidable slam pushes the player out of sword range.
			player.take_damage(2, global_position, 680.0)


func _on_skeleton_visual_animation_finished() -> void:
	if skeleton_visual.animation == "attack" and not is_dead:
		is_attacking = false
		skeleton_visual.speed_scale = 1.0
		attack_cooldown_left = PHASE_TWO_COOLDOWN if health * 2 <= max_health else ATTACK_COOLDOWN
	elif skeleton_visual.animation == "death":
		skeleton_visual.stop()
		skeleton_visual.frame = skeleton_visual.sprite_frames.get_frame_count("death") - 1
		set_physics_process(false)
		await get_tree().create_timer(1.5, false).timeout
		if is_instance_valid(player) and not player.is_dead:
			GameState.has_checkpoint = false
			get_tree().change_scene_to_file("res://menus/Ending.tscn")
