@tool
class_name Block
extends StaticBody2D
## Solid rectangle obstacle. Set `size` in the inspector; the collision shape
## is built at runtime from it, and the rect is drawn in both editor and game.

@export var size := Vector2(64, 64):
	set(v):
		size = v
		queue_redraw()
@export var color := Color("3b4252"):
	set(v):
		color = v
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _draw() -> void:
	var rect := Rect2(-size * 0.5, size)
	draw_rect(rect, color)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), color.lightened(0.15))
	draw_rect(rect, color.darkened(0.3), false, 2.0)
