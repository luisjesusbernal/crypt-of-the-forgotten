extends CanvasLayer

@onready var player = $"../Player"
@onready var mana_bar: ProgressBar = $ManaBar
@onready var health_label: Label = $HealthLabel
@onready var death_screen: ColorRect = $DeathScreen
@onready var pause_screen: ColorRect = $PauseScreen
@onready var mana_segments: HBoxContainer = $ManaSegments

const MANA_PER_SEGMENT: float = 20.0

var mana_segment_nodes: Array[ProgressBar] = []
var last_mana_segment_count: int = -1
var intro_hint: PanelContainer
var level_banner: Label
var hint_time_left: float = 14.0
var banner_time_left: float = 3.0

func _ready() -> void:
	mana_bar.max_value = player.max_mana
	mana_bar.value = player.mana
	death_screen.visible = false
	pause_screen.visible = false
	_add_level_guidance()
	
func _process(delta: float) -> void:
	if not get_tree().paused:
		if is_instance_valid(level_banner):
			banner_time_left -= delta
			level_banner.modulate.a = clampf(banner_time_left, 0.0, 1.0)
			if banner_time_left <= 0.0:
				level_banner.queue_free()
		if is_instance_valid(intro_hint):
			hint_time_left -= delta
			intro_hint.modulate.a = clampf(hint_time_left, 0.0, 1.0)
			if hint_time_left <= 0.0:
				intro_hint.queue_free()
	mana_bar.max_value = player.max_mana
	mana_bar.value = player.mana
	_update_mana_segments()
	var hearts = ""

	for i in range(player.max_health):
		if i < player.health:
			hearts += "♥ "
		else:
			hearts += "♡ "

	health_label.text = hearts
	
	if Input.is_action_just_pressed("pause") and not player.is_dead and not death_screen.visible:
		toggle_pause()

func _on_retry_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_exit_button_pressed() -> void:
	get_tree().paused = false
	GameState.reset_run()
	get_tree().change_scene_to_file("res://menus/MainMenu.tscn")

func show_death_screen() -> void:
	if is_instance_valid(intro_hint):
		intro_hint.hide()
	if is_instance_valid(level_banner):
		level_banner.hide()
	death_screen.visible = true


func _on_resume_button_pressed() -> void:
	get_tree().paused = false
	$PauseScreen.visible = false

func toggle_pause() -> void:
	var should_pause = not get_tree().paused

	get_tree().paused = should_pause
	pause_screen.visible = should_pause


func _on_restart_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
	
func _update_mana_segments() -> void:
	var segment_count := int(ceil(player.max_mana / MANA_PER_SEGMENT))

	if segment_count != last_mana_segment_count:
		for child in mana_segments.get_children():
			child.queue_free()

		mana_segment_nodes.clear()

		for i in range(segment_count):
			var segment := ProgressBar.new()

			segment.min_value = 0.0
			segment.max_value = MANA_PER_SEGMENT
			segment.show_percentage = false
			segment.custom_minimum_size = Vector2(24, 14)

			var bg_style := StyleBoxFlat.new()
			bg_style.bg_color = Color("1f2933")
			bg_style.border_width_left = 1
			bg_style.border_width_top = 1
			bg_style.border_width_right = 1
			bg_style.border_width_bottom = 1
			bg_style.border_color = Color("0b1220")
			bg_style.corner_radius_top_left = 2
			bg_style.corner_radius_top_right = 2
			bg_style.corner_radius_bottom_left = 2
			bg_style.corner_radius_bottom_right = 2

			var fill_style := StyleBoxFlat.new()
			fill_style.bg_color = Color("49a6ff")
			fill_style.corner_radius_top_left = 2
			fill_style.corner_radius_top_right = 2
			fill_style.corner_radius_bottom_left = 2
			fill_style.corner_radius_bottom_right = 2

			segment.add_theme_stylebox_override("background", bg_style)
			segment.add_theme_stylebox_override("fill", fill_style)

			mana_segments.add_child(segment)
			mana_segment_nodes.append(segment)

		last_mana_segment_count = segment_count

	for i in range(mana_segment_nodes.size()):
		mana_segment_nodes[i].value = clampf(
			player.mana - (i * MANA_PER_SEGMENT),
			0.0,
			MANA_PER_SEGMENT
		)


func _add_level_guidance() -> void:
	var scene_path: String = get_parent().scene_file_path
	var titles: Dictionary = {
		"res://main.tscn": "I  /  THE FORGOTTEN CRYPT",
		"res://levels/Level02.tscn": "II  /  ARCANE HALLS",
		"res://levels/Level03.tscn": "III  /  THE HEAVY GUARD",
		"res://levels/Level04.tscn": "IV  /  HALLS OF TRIALS",
		"res://levels/Level05.tscn": "V  /  THE FINAL DESCENT",
		"res://levels/BossArena.tscn": "THE GUARDIAN OF THE RUINS"
	}
	level_banner = Label.new()
	level_banner.text = str(titles.get(scene_path, "CRYPT OF THE FORGOTTEN"))
	level_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_banner.add_theme_font_size_override("font_size", 24)
	level_banner.add_theme_color_override("font_color", Color(0.98, 0.82, 0.51))
	level_banner.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05))
	level_banner.add_theme_constant_override("outline_size", 7)
	add_child(level_banner)
	move_child(level_banner, 0)
	level_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	level_banner.offset_left = -400.0
	level_banner.offset_right = 400.0
	level_banner.offset_top = 26.0
	level_banner.offset_bottom = 60.0

	if scene_path != "res://main.tscn" or GameState.has_checkpoint:
		return
	intro_hint = PanelContainer.new()
	intro_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.045, 0.04, 0.065, 0.90)
	panel_style.border_color = Color(0.65, 0.46, 0.27, 1.0)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_style.content_margin_left = 18.0
	panel_style.content_margin_right = 18.0
	panel_style.content_margin_top = 8.0
	panel_style.content_margin_bottom = 8.0
	intro_hint.add_theme_stylebox_override("panel", panel_style)
	var hint := Label.new()
	hint.text = "A / D  Move     SPACE  Double jump     SHIFT  Dash     S  Crouch\nLEFT CLICK  Sword     RIGHT CLICK  Magic     E  Interact     ESC  Controls"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 15)
	intro_hint.add_child(hint)
	add_child(intro_hint)
	move_child(intro_hint, 1)
	intro_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	intro_hint.offset_left = -345.0
	intro_hint.offset_right = 345.0
	intro_hint.offset_top = -84.0
	intro_hint.offset_bottom = -16.0
