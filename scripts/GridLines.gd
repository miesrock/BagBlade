## GridLines: 在背包整备界面绘制 8×8 网格线
extends Node2D

const GRID_COLS = 8
const CELL_SIZE = 16
const GRID_SIZE_PX = CELL_SIZE * GRID_COLS

func _draw() -> void:
	var line_color = Color(0.5, 0.4, 0.25, 0.6)
	# 横线
	for i in range(GRID_COLS + 1):
		var y = i * CELL_SIZE
		draw_line(Vector2(0, y), Vector2(GRID_SIZE_PX, y), line_color, 0.5)
	# 竖线
	for i in range(GRID_COLS + 1):
		var x = i * CELL_SIZE
		draw_line(Vector2(x, 0), Vector2(x, GRID_SIZE_PX), line_color, 0.5)
