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
	# Visible ground: the previous version only had an invisible collider.
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 100)
	ground_mesh.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.025, 0.026, 0.03)
	ground_material.roughness = 1.0
	ground_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	ground_mesh.material_override = ground_material
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(100, 1, 100)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.5
	ground.add_child(ground_collision)
	add_child(ground)

	# Large, solid ruined buildings with ASCII glyphs layered onto their fronts.
	for x in range(-18, 19, 6):
		for z in range(-18, 19, 6):
			if abs(x) < 4 and abs(z) < 4:
				continue
			var building := StaticBody3D.new()
			building.name = "RuinedBuilding"
			building.position = Vector3(x, 0, z)
			var height := randf_range(3.0, 7.0)
			var width := randf_range(3.2, 4.8)
			var depth := randf_range(2.5, 4.0)
			var mesh_instance := MeshInstance3D.new()
			var box_mesh := BoxMesh.new()
			box_mesh.size = Vector3(width, height, depth)
			mesh_instance.mesh = box_mesh
			mesh_instance.position.y = height * 0.5
			var wall_material := StandardMaterial3D.new()
			wall_material.albedo_color = Color(0.075, 0.078, 0.085)
			wall_material.roughness = 1.0
			mesh_instance.material_override = wall_material
			building.add_child(mesh_instance)
			var collision := CollisionShape3D.new()
			var collision_box := BoxShape3D.new()
			collision_box.size = Vector3(width, height, depth)
			collision.position.y = height * 0.5
			collision.shape = collision_box
			building.add_child(collision)
			add_child(building)

			# Ordinary 3D windows on the building facade.
			var window_rows := maxi(1, int(height / 1.65))
			var window_cols := maxi(1, int(width / 1.35))
			for wy in range(window_rows):
				for wx in range(window_cols):
					if randf() < 0.22:
						continue
					var window_mesh := MeshInstance3D.new()
					var window_box := BoxMesh.new()
					window_box.size = Vector3(0.58, 0.82, 0.07)
					window_mesh.mesh = window_box
					window_mesh.position = Vector3(-width * 0.5 + 0.75 + wx * 1.25, 0.9 + wy * 1.55, depth * 0.5 + 0.045)
					var glass := StandardMaterial3D.new()
					glass.albedo_color = Color(0.008, 0.012, 0.018) if randf() > 0.12 else Color(0.22, 0.19, 0.13)
					glass.roughness = 0.28
					window_mesh.material_override = glass
					building.add_child(window_mesh)


	# Physical rubble and broken concrete replace all floating ASCII debris.
	for i in range(170):
		var rubble := MeshInstance3D.new()
		var chunk := BoxMesh.new()
		var sx := randf_range(0.12, 0.75)
		var sy := randf_range(0.06, 0.28)
		var sz := randf_range(0.12, 0.65)
		chunk.size = Vector3(sx, sy, sz)
		rubble.mesh = chunk
		rubble.position = Vector3(randf_range(-42.0, 42.0), sy * 0.5, randf_range(-42.0, 42.0))
		rubble.rotation.y = randf_range(0.0, TAU)
		rubble.rotation.x = randf_range(-0.18, 0.18)
		var stone := StandardMaterial3D.new()
		var tone := randf_range(0.045, 0.13)
		stone.albedo_color = Color(tone, tone, tone * 1.08)
		stone.roughness = 1.0
		rubble.material_override = stone
		add_child(rubble)

	for i in range(18):
		var barrier := MeshInstance3D.new()
		var barrier_mesh := BoxMesh.new()
		barrier_mesh.size = Vector3(randf_range(1.2, 2.8), randf_range(0.45, 0.9), 0.32)
		barrier.mesh = barrier_mesh
		barrier.position = Vector3(randf_range(-24.0, 24.0), 0.35, randf_range(-24.0, 24.0))
		barrier.rotation.y = randf_range(0.0, TAU)
		var concrete := StandardMaterial3D.new()
		concrete.albedo_color = Color(0.11, 0.115, 0.12)
		concrete.roughness = 1.0
		barrier.material_override = concrete
		add_child(barrier)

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
	subtitle.text = "3D SURVIVAL HORROR"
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

