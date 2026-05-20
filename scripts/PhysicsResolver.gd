## PhysicsResolver: 将背包网格数据转换为物理参数的静态工具类
class_name PhysicsResolver
extends RefCounted

const CELL_SIZE = 16  # 每格对应的物理世界像素尺寸

## 物理解算结果数据包
class ResolverResult:
	var total_mass: float = 0.0
	var center_of_mass: Vector2 = Vector2.ZERO  # 相对于陀螺旋转中心的局部偏移
	var convex_hull_points: PackedVector2Array  # 凸包顶点（局部坐标）
	var wind_oil_count: int = 0  # 风油精数量（用于计算初始转速）

## 主入口：输入 GridData，返回 ResolverResult
static func resolve(grid_data) -> ResolverResult:
	var result = ResolverResult.new()

	if grid_data == null or grid_data.placed_items.is_empty():
		return result

	# ── Step 1: 以网格中心为原点建立坐标系 ──
	# 网格中心格 = (3.5, 3.5)（8x8 网格，从0开始）
	var grid_center = Vector2(3.5, 3.5)

	var all_points: PackedVector2Array = PackedVector2Array()
	var weighted_sum = Vector2.ZERO
	var total_mass = 0.0
	var wind_oil_count = 0

	for entry in grid_data.placed_items:
		var item = entry["item"]
		var m = item.mass

		if item.id == "wind_oil":
			wind_oil_count += entry["cells"].size()

		for cell in entry["cells"]:
			# 每格中心在网格坐标系中的位置
			var row = float(cell[0])
			var col = float(cell[1])
			var cell_center_grid = Vector2(col + 0.5, row + 0.5)

			# 转换为以网格中心为原点的局部坐标（单位：格）
			var local_pos_grid = cell_center_grid - grid_center

			# 转换为像素坐标
			var local_pos_px = local_pos_grid * CELL_SIZE

			# 质量加权累加
			weighted_sum += local_pos_px * m
			total_mass += m

			# 收集该格的四个顶点用于凸包
			var v_tl = Vector2(col, row) - grid_center
			var v_tr = Vector2(col + 1.0, row) - grid_center
			var v_bl = Vector2(col, row + 1.0) - grid_center
			var v_br = Vector2(col + 1.0, row + 1.0) - grid_center
			all_points.append(v_tl * CELL_SIZE)
			all_points.append(v_tr * CELL_SIZE)
			all_points.append(v_bl * CELL_SIZE)
			all_points.append(v_br * CELL_SIZE)

	result.total_mass = total_mass
	result.wind_oil_count = wind_oil_count

	# ── Step 2: 质心偏移 ──
	if total_mass > 0.0:
		result.center_of_mass = weighted_sum / total_mass
	else:
		result.center_of_mass = Vector2.ZERO

	# ── Step 3: 凸包生成 ──
	if all_points.size() >= 3:
		result.convex_hull_points = Geometry2D.convex_hull(all_points)
	else:
		result.convex_hull_points = all_points

	return result

## 计算初始角速度（转速）
## 基础 15 rad/s，每个风油精 +3
static func calc_initial_angular_velocity(resolver_result: ResolverResult) -> float:
	return 15.0 + resolver_result.wind_oil_count * 3.0
