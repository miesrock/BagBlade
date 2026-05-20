## BattleScene: 战斗场景控制器
extends Node2D

const GridDataClass = preload("res://scripts/GridData.gd")
const PhysicsResolverClass = preload("res://scripts/PhysicsResolver.gd")

# 道具资源
const ITEM_WALNUT  = preload("res://resources/items/item_walnut_core.tres")
const ITEM_DUMBBELL = preload("res://resources/items/item_dumbbell.tres")
const ITEM_CACTUS  = preload("res://resources/items/item_cactus_spike.tres")
const ITEM_WIND_OIL = preload("res://resources/items/item_wind_oil.tres")

@onready var player_top = $PlayerTop  # BattleTop
@onready var ai_top = $AITop  # BattleTop
@onready var result_panel: Control = $UI/ResultPanel
@onready var result_label: Label = $UI/ResultPanel/Label
@onready var btn_retry: Button = $UI/ResultPanel/BtnRetry
@onready var player_hp_bar: ProgressBar = $UI/PlayerHPBar
@onready var ai_hp_bar: ProgressBar = $UI/AIHPBar

func _ready() -> void:
	result_panel.hide()
	btn_retry.pressed.connect(_on_retry)
	# 等两帧物理帧，确保 ArenaSetup 的碰撞体已注册到物理引擎
	await get_tree().physics_frame
	await get_tree().physics_frame
	_start_battle()

func _start_battle() -> void:
	var arena_center = $Arena.global_position

	var player_grid = InventoryBus.grid_data
	if player_grid == null:
		player_grid = _build_default_player_grid()

	var player_result = PhysicsResolverClass.resolve(player_grid)
	player_top.arena_center = arena_center
	player_top.setup(player_grid, player_result)
	player_top.top_died.connect(_on_top_died)
	# 初始线速度朝擂台中心冲击
	player_top.linear_velocity = (arena_center - player_top.global_position).normalized() * 30.0

	var ai_grid = _build_ai_grid()
	var ai_result = PhysicsResolverClass.resolve(ai_grid)
	ai_top.arena_center = arena_center
	ai_top.setup(ai_grid, ai_result)
	ai_top.top_died.connect(_on_top_died)
	ai_top.linear_velocity = (arena_center - ai_top.global_position).normalized() * 30.0

func _process(_delta: float) -> void:
	if not player_top.is_dead():
		player_hp_bar.value = player_top.current_hp / player_top.max_hp * 100.0
	if not ai_top.is_dead():
		ai_hp_bar.value = ai_top.current_hp / ai_top.max_hp * 100.0

# ── 铁王八流 AI 构筑 ──
# 核心(2x2)放中央(3,3)，四角各放一个哑铃(2x2)
func _build_ai_grid():
	var gd = GridDataClass.new()
	gd.try_place(ITEM_WALNUT, 0, 3, 3)    # 核心居中
	gd.try_place(ITEM_DUMBBELL, 0, 0, 0)  # 左上哑铃
	gd.try_place(ITEM_DUMBBELL, 0, 0, 6)  # 右上哑铃
	gd.try_place(ITEM_DUMBBELL, 0, 6, 0)  # 左下哑铃
	gd.try_place(ITEM_DUMBBELL, 0, 6, 6)  # 右下哑铃
	return gd

# ── 默认玩家构筑（无背包数据时使用，方便独立测试战斗场景）──
func _build_default_player_grid():
	var gd = GridDataClass.new()
	gd.try_place(ITEM_WALNUT, 0, 3, 3)
	gd.try_place(ITEM_DUMBBELL, 0, 0, 0)  # 偏左上，产生质心偏移
	gd.try_place(ITEM_CACTUS, 0, 0, 7)
	gd.try_place(ITEM_WIND_OIL, 0, 7, 7)
	return gd

# ── 胜负判定 ──
var _battle_ended: bool = false

func _on_top_died(top) -> void:
	if _battle_ended:
		return
	_battle_ended = true
	result_panel.show()
	if top == player_top:
		result_label.text = "💀 你输了！"
	else:
		result_label.text = "🏆 你赢了！"

func _on_retry() -> void:
	get_tree().change_scene_to_file("res://scenes/inventory.tscn")
