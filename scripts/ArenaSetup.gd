## ArenaSetup: 在运行时生成圆形擂台的碰撞体和视觉
## 挂载到 Arena 节点下的 ArenaWall (StaticBody2D) 上
extends StaticBody2D

@export var radius: float = 108.0         ## 擂台半径（竖向80% = 270/2*0.8 = 108px）
@export var bounce: float = 0.8           ## 弹性系数
@export var segments: int = 32            ## 圆形近似段数

func _ready() -> void:
	_build_arena()

func _build_arena() -> void:
	# 生成环形碰撞边界（用多个 CollisionShape2D + SegmentShape2D 围成一圈）
	for i in range(segments):
		var angle1 = TAU * i / segments
		var angle2 = TAU * (i + 1) / segments
		var seg_shape = SegmentShape2D.new()
		seg_shape.a = Vector2(cos(angle1), sin(angle1)) * radius
		seg_shape.b = Vector2(cos(angle2), sin(angle2)) * radius
		var col_shape = CollisionShape2D.new()
		col_shape.shape = seg_shape
		add_child(col_shape)

	# 设置物理材质（弹性）
	var phys_mat = PhysicsMaterial.new()
	phys_mat.bounce = bounce
	phys_mat.friction = 0.1
	physics_material_override = phys_mat

	# 视觉：在父节点的 ArenaVisual 下绘制圆形线框
	_draw_arena_visual()

func _draw_arena_visual() -> void:
	var visual = get_parent().get_node_or_null("ArenaVisual")
	if visual == null:
		return
	# 用 Line2D 画圆
	var line = Line2D.new()
	line.default_color = Color(0.6, 0.45, 0.2, 1.0)
	line.width = 1.5
	var pts = PackedVector2Array()
	for i in range(segments + 1):
		var angle = TAU * i / segments
		pts.append(Vector2(cos(angle), sin(angle)) * radius)
	line.points = pts
	visual.add_child(line)

	# 内填充
	var fill = Polygon2D.new()
	var fill_pts = PackedVector2Array()
	for i in range(segments):
		var angle = TAU * i / segments
		fill_pts.append(Vector2(cos(angle), sin(angle)) * (radius - 2.0))
	fill.polygon = fill_pts
	fill.color = Color(0.18, 0.14, 0.1, 1.0)
	fill.z_index = -1
	visual.add_child(fill)
