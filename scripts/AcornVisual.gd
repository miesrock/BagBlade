## AcornVisual: 陀螺的橡子外观，使用 _draw() 绘制像素风橡子
## 挂载到 BattleTop 的 Visual 子节点上
extends Node2D

const BODY_RADIUS = 10.0
const CAP_RADIUS  = 11.5

## 由 BattleTop 设置，用于在橡子周围显示道具色点
var item_colors: Array = []
## 玩家陀螺用暖棕色，AI 可改为其他色调
var tint: Color = Color(1, 1, 1, 1)

func _draw() -> void:
	# ── 阴影 ──
	draw_circle(Vector2(1.0, 1.5), BODY_RADIUS, Color(0, 0, 0, 0.25))

	# ── 果身（暖棕） ──
	var body_color = Color(0.72, 0.45, 0.18) * tint
	draw_circle(Vector2.ZERO, BODY_RADIUS, body_color)

	# ── 果身高光 ──
	draw_circle(Vector2(-3.0, -3.5), 3.2, Color(0.88, 0.65, 0.35, 0.55))

	# ── 果帽（深棕，上半圆弧 + 封口） ──
	var cap_pts = PackedVector2Array()
	var cap_segs = 14
	for i in range(cap_segs + 1):
		var a = PI + PI * i / cap_segs   # 从左到右的上半弧
		cap_pts.append(Vector2(cos(a), sin(a)) * CAP_RADIUS)
	cap_pts.append(Vector2(CAP_RADIUS, 0))
	cap_pts.append(Vector2(-CAP_RADIUS, 0))
	draw_colored_polygon(cap_pts, Color(0.38, 0.20, 0.06) * tint)

	# ── 果帽竖纹理线 ──
	var line_color = Color(0.28, 0.13, 0.03, 0.6)
	for xi in range(-9, 10, 3):
		var x = float(xi)
		var y_end = -sqrt(max(0.0, CAP_RADIUS * CAP_RADIUS - x * x))
		draw_line(Vector2(x, 0.0), Vector2(x, y_end), line_color, 0.5)

	# ── 茎 ──
	draw_line(
		Vector2(0, -CAP_RADIUS),
		Vector2(0, -CAP_RADIUS - 4.0),
		Color(0.28, 0.14, 0.04) * tint,
		1.5
	)

	# ── 道具色点（围绕果身一圈，代表背包内容） ──
	var count = item_colors.size()
	for i in range(count):
		var a = TAU * i / float(max(count, 1)) - PI * 0.5
		var dot_pos = Vector2(cos(a), sin(a)) * (BODY_RADIUS - 2.5)
		draw_circle(dot_pos, 2.0, item_colors[i])
		draw_circle(dot_pos, 2.0, Color(0, 0, 0, 0.4))  # 点边框

func _process(_delta: float) -> void:
	queue_redraw()
