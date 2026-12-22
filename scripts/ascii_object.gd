extends Node3D
class_name AsciiObject

const GREEN := Color(0.25, 0.95, 0.62)
const DIM_GREEN := Color(0.10, 0.42, 0.29)

static func add_glyph(parent: Node3D, glyph: String, position: Vector3, color: Color = GREEN, size: float = 0.34) -> Label3D:
	var label := Label3D.new()
	label.text = glyph
	label.position = position
	label.font_size = int(32.0 * size / 0.34)
	label.pixel_size = 0.004
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.modulate = color
	label.outline_size = 0
	parent.add_child(label)
	return label

static func build_wall(parent: Node3D, origin: Vector3, width: int, height: int) -> void:
	for y in range(height):
		for x in range(width):
			var glyph := "#" if (x + y) % 3 != 0 else "▓"
			add_glyph(parent, glyph, origin + Vector3(x * 0.42, y * 0.42, 0.0), DIM_GREEN)

static func build_tree(parent: Node3D, origin: Vector3) -> void:
	for y in range(4):
		add_glyph(parent, "|", origin + Vector3(0, y * 0.38, 0), Color(0.35, 0.55, 0.30))
	for p in [Vector3(-0.4, 1.4, 0), Vector3(0, 1.7, 0), Vector3(0.4, 1.4, 0), Vector3(-0.2, 2.0, 0), Vector3(0.25, 2.1, 0)]:
		add_glyph(parent, "Y", origin + p, Color(0.18, 0.62, 0.34))
