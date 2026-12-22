extends Node3D
class_name AsciiObject

const GREEN := Color(0.88, 0.90, 0.92)
const DIM_GREEN := Color(0.34, 0.36, 0.39)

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
	# Dense character field inspired by the reference image.
	var chars := ["@", "#", "%", "8", "&", "W", "M", "N", "H", "X", "+", "=", "-", ":", ".", " "]
	for y in range(height * 4):
		for x in range(width * 5):
			var noise := abs(hash(Vector2i(x * 17 + int(origin.x * 31.0), y * 23 + int(origin.y * 19.0)))) % 100
			var glyph_index := 0 if noise < 8 else (randi_range(0, 5) if noise < 34 else (randi_range(5, 11) if noise < 72 else randi_range(11, 14)))
			var brightness := 0.26 + float(noise) / 150.0
			var glyph_color := Color(brightness, brightness, brightness * 1.04)
			add_glyph(parent, chars[glyph_index], origin + Vector3(x * 0.082, y * 0.082, 0.0), glyph_color, 0.105)

static func build_tree(parent: Node3D, origin: Vector3) -> void:
	for y in range(4):
		add_glyph(parent, "|", origin + Vector3(0, y * 0.38, 0), Color(0.48, 0.49, 0.51))
	for p in [Vector3(-0.4, 1.4, 0), Vector3(0, 1.7, 0), Vector3(0.4, 1.4, 0), Vector3(-0.2, 2.0, 0), Vector3(0.25, 2.1, 0)]:
		add_glyph(parent, "Y", origin + p, Color(0.72, 0.73, 0.75))
