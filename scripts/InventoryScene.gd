extends Node2D

## InventoryScene: 背包整备界面控制器

const GridDataClass = preload("res://scripts/GridData.gd")
const CELL_SIZE = 16
const GRID_COLS = 8
const GRID_SIZE_PX = CELL_SIZE * GRID_COLS  # 128px

# 道具资源路径
const ITEM_PATHS = [
	"res://resources/items/item_walnut_core.tres",
	"res://resources/items/item_dumbbell.tres",
	"res://resources/items/item_cactus_spike.tres",
	"res://resources/items/item_wind_oil.tres",
]

var grid_data  # GridData
var available_items: Array = []

# 拖拽状态
var dragging_item = null       # ItemResource
var dragging_rotation: int = 0
var drag_preview_node: Node2D = null

# 网格左上角在屏幕的像素坐标（在 _ready 中根据场景布局计算）
var grid_origin: Vector2

@onready var grid_container: Node2D = $UI/GridContainer
@onready var canvas_layer: CanvasLayer = $UI
@onready var item_palette: HBoxContainer = $UI/ItemPalette
@onready var btn_battle: Button = $UI/BtnBattle
@onready var label_hint: Label = $UI/LabelHint

func _ready() -> void:
	grid_data = GridDataClass.new()
	# GridContainer 是 CanvasLayer 的子节点，.position 就是屏幕坐标
	grid_origin = grid_container.position

	_load_items()
	_build_palette()
	_redraw_grid()

	btn_battle.disabled = true
	btn_battle.pressed.connect(_on_battle_pressed)
	label_hint.text = "请先放置坚果核心"

func _load_items() -> void:
	for path in ITEM_PATHS:
		var res = load(path)
		if res:
			available_items.append(res)

func _build_palette() -> void:
	for item in available_items:
		var btn = Button.new()
		btn.text = item.display_name
		btn.custom_minimum_size = Vector2(60, 20)
		btn.pressed.connect(_on_palette_item_selected.bind(item))
		item_palette.add_child(btn)

# ───────────────────────────── 输入处理 ─────────────────────────────

func _input(event: InputEvent) -> void:
	if dragging_item == null:
		return

	if event is InputEventMouseMotion:
		_update_drag_preview(event.position)

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			# 右键旋转
			dragging_rotation = (dragging_rotation + 1) % 4
			_update_drag_preview(event.position)

		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			# 左键放置
			var cell = _global_pos_to_cell(event.position)
			if cell:
				_try_place_dragging(cell[0], cell[1])
			else:
				_cancel_drag()

# ───────────────────────────── 拖拽逻辑 ─────────────────────────────

func _on_palette_item_selected(item) -> void:
	# 核桃核心只能放一个
	if item.is_core and grid_data.has_core():
		label_hint.text = "核心已放置，不能重复放！"
		return
	_start_drag(item)

func _start_drag(item) -> void:
	dragging_item = item
	dragging_rotation = 0

	if drag_preview_node:
		drag_preview_node.queue_free()
	drag_preview_node = _build_item_visual(item, dragging_rotation, true)
	# 加到 CanvasLayer 才能显示在 Background 之上
	canvas_layer.add_child(drag_preview_node)
	label_hint.text = "左键放置 / 右键旋转 / ESC取消"

func _cancel_drag() -> void:
	dragging_item = null
	if drag_preview_node:
		drag_preview_node.queue_free()
		drag_preview_node = null

func _update_drag_preview(screen_pos: Vector2) -> void:
	if drag_preview_node == null:
		return
	drag_preview_node.queue_free()
	drag_preview_node = _build_item_visual(dragging_item, dragging_rotation, true)
	canvas_layer.add_child(drag_preview_node)

	var cell = _global_pos_to_cell(screen_pos)
	if cell:
		drag_preview_node.position = _cell_to_global(cell[0], cell[1])
	else:
		drag_preview_node.position = screen_pos

func _try_place_dragging(row: int, col: int) -> void:
	if grid_data.try_place(dragging_item, dragging_rotation, row, col):
		dragging_item = null
		if drag_preview_node:
			drag_preview_node.queue_free()
			drag_preview_node = null
		_redraw_grid()
		_check_battle_ready()
	else:
		label_hint.text = "放不下！换个位置试试"

# ───────────────────────────── 坐标工具 ─────────────────────────────

func _global_pos_to_cell(global_pos: Vector2):
	var local = global_pos - grid_origin
	var col = int(local.x / CELL_SIZE)
	var row = int(local.y / CELL_SIZE)
	if col < 0 or col >= GRID_COLS or row < 0 or row >= GRID_COLS:
		return null
	return [row, col]

func _cell_to_global(row: int, col: int) -> Vector2:
	return grid_origin + Vector2(col * CELL_SIZE, row * CELL_SIZE)

# ───────────────────────────── 渲染 ─────────────────────────────────

func _redraw_grid() -> void:
	# 清除旧的道具可视节点
	for child in grid_container.get_children():
		child.queue_free()

	# 重绘已放置道具
	for entry in grid_data.placed_items:
		var vis = _build_item_visual(entry["item"], entry["rotation_steps"], false)
		vis.position = Vector2(
			entry["origin_col"] * CELL_SIZE,
			entry["origin_row"] * CELL_SIZE
		)
		grid_container.add_child(vis)

	# 更新提示
	if grid_data.has_core():
		label_hint.text = "继续摆放道具，满意后点击进入战斗"
	else:
		label_hint.text = "请先放置坚果核心"

func _build_item_visual(item, rotation_steps: int, is_preview: bool) -> Node2D:
	var node = Node2D.new()
	var layout = item.get_rotated_layout(rotation_steps)
	var color = item.color
	if is_preview:
		color.a = 0.6

	for r in range(layout.size()):
		for c in range(layout[r].size()):
			if layout[r][c] == 1:
				var rect = ColorRect.new()
				rect.size = Vector2(CELL_SIZE - 1, CELL_SIZE - 1)
				rect.position = Vector2(c * CELL_SIZE, r * CELL_SIZE)
				rect.color = color
				node.add_child(rect)
	return node

# ───────────────────────────── 战斗跳转 ─────────────────────────────

func _check_battle_ready() -> void:
	btn_battle.disabled = not grid_data.has_core()

func _on_battle_pressed() -> void:
	# 将 grid_data 存入 autoload 或场景切换参数后跳转
	InventoryBus.grid_data = grid_data
	get_tree().change_scene_to_file("res://scenes/battle.tscn")

# ESC 取消拖拽
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		_cancel_drag()
