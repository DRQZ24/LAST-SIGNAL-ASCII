extends CharacterBody3D
class_name SignalZombie

var target: Node3D
var health := 100
var speed := 1.65
var attack_timer := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.38
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	_build_ascii_body()

func _physics_process(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	if is_instance_valid(target):
		var offset := target.global_position - global_position
		offset.y = 0
		if offset.length() > 1.35:
			var direction := offset.normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			look_at(global_position + direction, Vector3.UP)
		else:
			velocity.x = move_toward(velocity.x, 0, speed)
			velocity.z = move_toward(velocity.z, 0, speed)
			if attack_timer <= 0.0 and target.has_method("take_damage"):
				target.take_damage(8)
				attack_timer = 1.1
	move_and_slide()

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()
	else:
		_set_glyph_color(Color(1.0, 0.35, 0.3))
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(self):
			_set_glyph_color(Color(0.82, 0.16, 0.19))

func _set_glyph_color(color: Color) -> void:
	for child in get_children():
		if child is Label3D:
			child.modulate = color

func _build_ascii_body() -> void:
	var glyphs := ["Z", "X", "@", "/", "|", "\\"]
	var points := [
		Vector3(0, 1.65, 0), Vector3(0, 1.28, 0), Vector3(-0.25, 1.05, 0),
		Vector3(0.25, 1.05, 0), Vector3(-0.18, 0.62, 0), Vector3(0.18, 0.62, 0),
		Vector3(-0.38, 1.12, 0), Vector3(0.38, 1.12, 0), Vector3(0, 0.25, 0)
	]
	for i in range(points.size()):
		AsciiObject.add_glyph(self, glyphs[i % glyphs.size()], points[i], Color(0.82, 0.16, 0.19), 0.42)
