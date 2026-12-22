extends CharacterBody3D
class_name SignalPlayer

signal health_changed(value: int)
signal ammo_changed(value: int, reserve: int)
signal pause_requested

const SPEED := 4.5
const SPRINT_SPEED := 7.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.0022
const MAG_SIZE := 12

var health := 100
var ammo := MAG_SIZE
var reserve_ammo := 60
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera: Camera3D
var pitch := 0.0
var fire_cooldown := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.38
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	camera = Camera3D.new()
	camera.position.y = 1.62
	camera.current = true
	add_child(camera)
	_build_ascii_rifle()
	ammo_changed.emit(ammo, reserve_ammo)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY, -1.45, 1.45)
		camera.rotation.x = pitch
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			shoot()
	elif event.is_action_pressed("reload"):
		reload_weapon()
	elif event.is_action_pressed("ui_cancel"):
		pause_requested.emit()
func _physics_process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else SPEED
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	move_and_slide()

func shoot() -> void:
	if fire_cooldown > 0.0 or ammo <= 0:
		return
	fire_cooldown = 0.22
	ammo -= 1
	ammo_changed.emit(ammo, reserve_ammo)
	# Aim from the centre of the camera view.
	var from: Vector3 = camera.global_transform.origin
	var to: Vector3 = from - camera.global_transform.basis.z * 100.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_bodies = true
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var impact_point: Vector3 = hit.get("position", to)
	var muzzle: Vector3 = camera.global_transform.origin + camera.global_transform.basis.x * 0.22 - camera.global_transform.basis.y * 0.16 - camera.global_transform.basis.z * 0.58
	_spawn_bullet_tracer(muzzle, impact_point)
	if not hit.is_empty():
		var node := hit.get("collider") as Node
		while node != null:
			if node.has_method("take_damage"):
				node.take_damage(34)
				break
			node = node.get_parent()

func _spawn_bullet_tracer(start: Vector3, finish: Vector3) -> void:
	var tracer := Node3D.new()
	tracer.name = "BulletTracer"
	get_tree().current_scene.add_child(tracer)
	tracer.global_position = start
	tracer.look_at(finish, Vector3.UP)
	var streak := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.018, 0.018, 0.34)
	streak.mesh = box
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.92, 0.96, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.72, 0.86, 1.0)
	material.emission_energy_multiplier = 3.5
	streak.material_override = material
	streak.position.z = -0.13
	tracer.add_child(streak)
	var glow := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.035
	sphere.height = 0.07
	glow.mesh = sphere
	glow.material_override = material
	tracer.add_child(glow)
	var travel_time := clampf(start.distance_to(finish) / 95.0, 0.045, 0.22)
	var tween := create_tween()
	tween.tween_property(tracer, "global_position", finish, travel_time)
	tween.tween_callback(tracer.queue_free)

func reload_weapon() -> void:
	if ammo == MAG_SIZE or reserve_ammo <= 0:
		return
	var needed := MAG_SIZE - ammo
	var loaded := mini(needed, reserve_ammo)
	ammo += loaded
	reserve_ammo -= loaded
	ammo_changed.emit(ammo, reserve_ammo)

func take_damage(amount: int) -> void:
	health = maxi(0, health - amount)
	health_changed.emit(health)

func _build_ascii_rifle() -> void:
	var weapon := Node3D.new()
	weapon.name = "ASCII_Rifle"
	weapon.position = Vector3(0.28, -0.25, -0.48)
	camera.add_child(weapon)
	for i in range(8):
		AsciiObject.add_glyph(weapon, "=", Vector3(0, 0, -i * 0.075), Color(0.35, 0.85, 0.58), 0.24)
	for i in range(3):
		AsciiObject.add_glyph(weapon, "|", Vector3(0, -0.09, -0.18 - i * 0.06), Color(0.18, 0.48, 0.34), 0.22)
	AsciiObject.add_glyph(weapon, "╬", Vector3(0, 0.02, -0.12), Color(0.85, 0.25, 0.18), 0.20)
