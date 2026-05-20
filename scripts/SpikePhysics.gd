## SpikePhysics: Phase 2.5 偏心力验证场景
## 用于调试 drift_scale，验证质心偏移产生预期走位
extends Node2D

const PhysicsResolverClass = preload("res://scripts/PhysicsResolver.gd")
const GridDataClass = preload("res://scripts/GridData.gd")

const ITEM_WALNUT   = preload("res://resources/items/item_walnut_core.tres")
const ITEM_DUMBBELL = preload("res://resources/items/item_dumbbell.tres")
const ITEM_CACTUS   = preload("res://resources/items/item_cactus_spike.tres")
const ITEM_WIND_OIL = preload("res://resources/items/item_wind_oil.tres")

## 在 Inspector 切换测试构筑
@export_enum("Symmetric", "EccentricRight", "EccentricMixed") var test_build: int = 0
## 偏心漂移系数（核心调参）
@export var drift_scale: float = 0.003

@onready var top_a = $TopA  # BattleTop
@onready var top_b = $TopB  # BattleTop（静态靶子）
@onready var label_info: Label = $UI/LabelInfo

func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	_apply_build()

func _apply_build() -> void:
	var grid = _build_grid_by_type(test_build)
	var result = PhysicsResolverClass.resolve(grid)
	top_a.drift_scale = drift_scale
	top_a.arena_center = $Arena.position
	top_a.setup(grid, result)

	# TopB 固定为铁王八流对称构筑
	var ai_grid = _build_grid_by_type(0)
	var ai_result = PhysicsResolverClass.resolve(ai_grid)
	top_b.drift_scale = drift_scale
	top_b.arena_center = $Arena.position
	top_b.setup(ai_grid, ai_result)

	label_info.text = "构筑: %s  质心偏移: (%.1f, %.1f)  总质量: %.1f\ndrift_scale: %.4f  (R键重置, 1/2/3切换构筑)" % [
		["对称", "右偏心", "混合"][test_build],
		result.center_of_mass.x,
		result.center_of_mass.y,
		result.total_mass,
		drift_scale
	]

func _build_grid_by_type(build_type: int):
	var gd = GridDataClass.new()
	match build_type:
		0:  # 对称
			gd.try_place(ITEM_WALNUT, 0, 3, 3)
			gd.try_place(ITEM_DUMBBELL, 0, 0, 0)
			gd.try_place(ITEM_DUMBBELL, 0, 0, 6)
			gd.try_place(ITEM_DUMBBELL, 0, 6, 0)
			gd.try_place(ITEM_DUMBBELL, 0, 6, 6)
		1:  # 右偏心（哑铃全堆右侧）
			gd.try_place(ITEM_WALNUT, 0, 3, 3)
			gd.try_place(ITEM_DUMBBELL, 0, 0, 6)
			gd.try_place(ITEM_DUMBBELL, 0, 3, 6)
			gd.try_place(ITEM_DUMBBELL, 0, 6, 6)
		2:  # 混合（右侧哑铃+左侧仙人掌刺）
			gd.try_place(ITEM_WALNUT, 0, 3, 3)
			gd.try_place(ITEM_DUMBBELL, 0, 0, 6)
			gd.try_place(ITEM_DUMBBELL, 0, 6, 6)
			gd.try_place(ITEM_CACTUS, 0, 0, 0)
			gd.try_place(ITEM_CACTUS, 0, 7, 0)
			gd.try_place(ITEM_WIND_OIL, 0, 7, 7)
	return gd

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_R:
				get_tree().reload_current_scene()
			KEY_1:
				test_build = 0
				_apply_build()
			KEY_2:
				test_build = 1
				_apply_build()
			KEY_3:
				test_build = 2
				_apply_build()
