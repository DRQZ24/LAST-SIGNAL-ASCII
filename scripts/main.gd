extends Node3D

var player: SignalPlayer
var hud: CanvasLayer
var menu_layer: CanvasLayer
var health_label: Label
var ammo_label: Label
var message_label: Label
var pause_layer: CanvasLayer
var paused := false
var game_started := false
var spawn_clock := 0.0

func _ready() -> void:
	_setup_input()
	_setup_world()
	_build_city()
	_build_hud()
	_show_menu()

func _setup_input() -> void:
	_bind_key("move_forward", KEY_W)
	_bind_key("move_back", KEY_S)
	_bind_key("move_left", KEY_A)
	_bind_key("move_right", KEY_D)
	_bind_key("sprint", KEY_SHIFT)
	_bind_key("jump", KEY_SPACE)
	_bind_key("reload", KEY_R)
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("fire", mouse)

func _bind_key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _setup_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.004, 0.006)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.49, 0.52)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.035, 0.036, 0.042)
	env.fog_density = 0.012
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 0.32
	add_child(sun)

func _build_city() -> void:
	# Collision-only ground. The visible street is rendered with 3D text glyphs.
	var ground := StaticBody3D.new()
	ground.name = "AsciiGround"
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(100, 1, 100)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.5
	ground.add_child(ground_collision)
	add_child(ground)

	# Ruined city blocks: invisible collision volumes with character-built walls.
	for x in range(-22, 23, 11):
		for z in range(-22, 23, 11):
			if abs(x) < 5 and abs(z) < 5:
				continue
			var building := StaticBody3D.new()
			building.name = "AsciiRuinedBuilding"
			building.position = Vector3(x, 0, z)
			var height := randf_range(4.0, 7.5)
			var width := randf_range(3.8, 5.2)
			var depth := randf_range(3.8, 5.2)

			var collision := CollisionShape3D.new()
			var collision_box := BoxShape3D.new()
			collision_box.size = Vector3(width, height, depth)
			collision.position.y = height * 0.5
			collision.shape = collision_box
			building.add_child(collision)
			add_child(building)

			# Draw the two walls facing the central streets using actual 3D characters.
			if abs(z) >= abs(x):
				_add_ascii_building_face(building, width, height, depth, 0 if z > 0 else 1)
				_add_ascii_building_face(building, width, height, depth, 2 if x > 0 else 3)
			else:
				_add_ascii_building_face(building, width, height, depth, 2 if x > 0 else 3)
				_add_ascii_building_face(building, width, height, depth, 0 if z > 0 else 1)

			# A broken ASCII roofline gives the buildings a readable silhouette.
			var roof := Node3D.new()
			roof.position.y = height + 0.02
			roof.rotation.x = PI * 0.5
			building.add_child(roof)
			var roof_step := 0.30
			for rz in range(maxi(1, int(depth / roof_step))):
				for rx in range(maxi(1, int(width / roof_step))):
					if randf() < 0.24:
						continue
					var roof_glyphs := ["_", ".", "#", "/", "\\", "=", "^"]
					var roof_glyph := roof_glyphs[randi_range(0, roof_glyphs.size() - 1)]
					AsciiObject.add_glyph(
						roof,
						roof_glyph,
						Vector3(-width * 0.5 + rx * roof_step, -depth * 0.5 + rz * roof_step, 0),
						Color(0.28, 0.29, 0.31),
						0.34
					)

	# Character-based pavement: cracks, ash and scattered debris are also 3D glyphs.
	var ground_glyphs := [".", ".", ":", ";", "+", "_", "/", "\\", "%", "#"]
	for i in range(1100):
		var x := randf_range(-46.0, 46.0)
		var z := randf_range(-46.0, 46.0)
		var shade := randf_range(0.10, 0.36)
		var pavement_glyph := AsciiObject.add_glyph(
			self,
			ground_glyphs[randi_range(0, ground_glyphs.size() - 1)],
			Vector3(x, 0.018, z),
			Color(shade, shade, shade * 1.04),
			0.30
		)
		pavement_glyph.rotation.x = PI * 0.5

	# Bare trees and street-side silhouettes are composed from characters too.
	for tree_pos in [
		Vector3(-8, 0, -16), Vector3(8, 0, -19),
		Vector3(-17, 0, -7), Vector3(18, 0, 8),
		Vector3(-9, 0, 21), Vector3(12, 0, 24)
	]:
		AsciiObject.build_tree(self, tree_pos)

func _add_ascii_building_face(parent: Node3D, width: float, height: float, depth: float, facing: int) -> void:
	var face := Node3D.new()
	var span := width
	match facing:
		0:
			face.position = Vector3(0, 0, -depth * 0.5 - 0.025)
			face.rotation.y = 0.0
		1:
			face.position = Vector3(0, 0, depth * 0.5 + 0.025)
			face.rotation.y = PI
		2:
			span = depth
			face.position = Vector3(-width * 0.5 - 0.025, 0, 0)
			face.rotation.y = -PI * 0.5
		3:
			span = depth
			face.position = Vector3(width * 0.5 + 0.025, 0, 0)
			face.rotation.y = PI * 0.5
	parent.add_child(face)

	var cell := 0.22
	var columns := maxi(1, int(span / cell))
	var rows := maxi(1, int((height - 0.25) / cell))
	var wall_glyphs := ["@", "#", "%", "8", "&", "W", "M", "N", "H", "X", "+", "=", "-", ":", ".", "|"]
	for row in range(rows):
		for col in range(columns):
			if randf() < 0.045:
				continue
			var is_window_band := row % 9 == 3 or row % 9 == 4
			var glyph: String
			if is_window_band and col % 7 >= 2 and col % 7 <= 4:
				glyph = " " if randf() < 0.62 else "|"
			else:
				glyph = wall_glyphs[randi_range(0, wall_glyphs.size() - 1)]
			if glyph == " ":
				continue
			var shade := randf_range(0.26, 0.78)
			AsciiObject.add_glyph(
				face,
				glyph,
				Vector3(-span * 0.5 + col * cell, 0.28 + row * cell, 0),
				Color(shade, shade, shade * 1.035),
				0.38
			)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var top := Label.new()
	top.text = "LAST SIGNAL  //  SECTOR 07"
	top.position = Vector2(24, 20)
	top.add_theme_font_size_override("font_size", 18)
	top.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94))
	hud.add_child(top)
	health_label = Label.new()
	health_label.text = "HEALTH  100"
	health_label.position = Vector2(24, 650)
	health_label.add_theme_font_size_override("font_size", 18)
	health_label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	hud.add_child(health_label)
	ammo_label = Label.new()
	ammo_label.text = "AMMO  12 / 60"
	ammo_label.position = Vector2(24, 678)
	ammo_label.add_theme_font_size_override("font_size", 16)
	ammo_label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96))
	hud.add_child(ammo_label)
	message_label = Label.new()
	message_label.text = "SIGNAL LOST"
	message_label.position = Vector2(24, 48)
	message_label.add_theme_font_size_override("font_size", 13)
	message_label.add_theme_color_override("font_color", Color(0.85, 0.25, 0.20))
	hud.add_child(message_label)

func _show_menu() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.012, 0.008, 0.92)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(420, 250)
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)
	var title := Label.new()
	title.text = "LAST SIGNAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98))
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "3D ASCII SURVIVAL HORROR"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.66, 0.68, 0.72))
	column.add_child(subtitle)
	var start_button := Button.new()
	start_button.text = "НАЧАТЬ ИГРУ"
	start_button.custom_minimum_size = Vector2(0, 48)
	start_button.pressed.connect(_start_game)
	column.add_child(start_button)
	var controls := Label.new()
	controls.text = "WASD — движение   |   МЫШЬ — обзор\nЛКМ — огонь   |   R — перезарядка   |   SHIFT — бег"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color(0.58, 0.60, 0.64))
	column.add_child(controls)

func _start_game() -> void:
	if game_started:
		return
	game_started = true
	menu_layer.queue_free()
	player = SignalPlayer.new()
	player.position = Vector3(0, 0.15, 0)
	player.health_changed.connect(_on_health_changed)
	player.pause_requested.connect(_toggle_pause)
	player.ammo_changed.connect(_on_ammo_changed)
	add_child(player)
	for i in range(4):
		_spawn_zombie(Vector3(randf_range(-13.0, 13.0), 0.1, randf_range(-13.0, 13.0)))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	if not game_started:
		return
	spawn_clock += delta
	if spawn_clock >= 25.0:
		spawn_clock = 0.0
		_spawn_zombie(Vector3(randf_range(-20.0, 20.0), 0.1, randf_range(-20.0, 20.0)))

func _spawn_zombie(pos: Vector3) -> void:
	var infected := SignalZombie.new()
	infected.position = pos
	infected.target = player
	add_child(infected)

func _on_health_changed(value: int) -> void:
	health_label.text = "HEALTH  %03d" % value
	if value <= 0:
		message_label.text = "SIGNAL LOST  //  YOU DIED"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_ammo_changed(value: int, reserve: int) -> void:
	ammo_label.text = "AMMO  %02d / %02d" % [value, reserve]

 
func _toggle_pause() -> void:
	if not game_started:
		return
	if paused:
		_resume_game()
	else:
		_open_pause_menu()

func _open_pause_menu() -> void:
	if paused:
		return
	paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_layer = CanvasLayer.new()
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.layer = 20
	add_child(pause_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(380, 240)
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	column.add_child(title)
	var resume_button := Button.new()
	resume_button.text = "ПРОДОЛЖИТЬ"
	resume_button.custom_minimum_size.y = 48
	resume_button.pressed.connect(_resume_game)
	column.add_child(resume_button)
	var exit_button := Button.new()
	exit_button.text = "ВЫЙТИ ИЗ ИГРЫ"
	exit_button.custom_minimum_size.y = 44
	exit_button.pressed.connect(func(): get_tree().quit())
	column.add_child(exit_button)

func _resume_game() -> void:
	if not paused:
		return
	paused = false
	get_tree().paused = false
	if is_instance_valid(pause_layer):
		pause_layer.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

