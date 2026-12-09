@tool
extends Node2D
## Floor with a grid, centered on this node. Purely visual.

@export var arena_size := Vector2(2000, 1400):
	set(v):
		arena_size = v
		queue_redraw()
@export var cell_size := 64.0:
	set(v):
		cell_size = maxf(v, 8.0)
		queue_redraw()
@export var floor_color := Color("23272e"):
	set(v):
		floor_color = v
		queue_redraw()
@export var line_color := Color(1, 1, 1, 0.05):
	set(v):
		line_color = v
		queue_redraw()


func _draw() -> void:
	var half := arena_size * 0.5
	draw_rect(Rect2(-half, arena_size), floor_color)
	var x := -half.x
	while x <= half.x:
		draw_line(Vector2(x, -half.y), Vector2(x, half.y), line_color, 1.0)
		x += cell_size
	var y := -half.y
	while y <= half.y:
		draw_line(Vector2(-half.x, y), Vector2(half.x, y), line_color, 1.0)
		y += cell_size
