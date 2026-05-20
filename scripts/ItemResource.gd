class_name ItemResource
extends Resource

## 道具唯一标识符
@export var id: String = ""

## 道具显示名称
@export var display_name: String = ""

## 道具质量（影响总质量和质心计算）
@export var mass: float = 1.0

## 道具耐久（-1 = 无限）
@export var durability: int = 100

## 占格布局，二维数组，1表示占用，0表示空
## 例如 2x2 道具: [[1,1],[1,1]]
@export var layout: Array = [[1]]

## 道具颜色（用于 MVP 阶段的色块渲染）
@export var color: Color = Color.WHITE

## 是否为必须放置的核心（如核桃核心）
@export var is_core: bool = false

## 获取道具占用的宽度（列数）
func get_width() -> int:
	if layout.is_empty():
		return 0
	return layout[0].size()

## 获取道具占用的高度（行数）
func get_height() -> int:
	return layout.size()

## 将 layout 旋转 90 度（顺时针）
func get_rotated_layout(rotation_steps: int) -> Array:
	var result = layout.duplicate(true)
	for _i in range(rotation_steps % 4):
		result = _rotate_layout_cw(result)
	return result

func _rotate_layout_cw(src: Array) -> Array:
	if src.is_empty():
		return src
	var rows = src.size()
	var cols = src[0].size()
	var dst = []
	for c in range(cols):
		var row = []
		for r in range(rows - 1, -1, -1):
			row.append(src[r][c])
		dst.append(row)
	return dst
