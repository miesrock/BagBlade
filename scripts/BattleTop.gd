## BattleTop: 战斗陀螺刚体，管理物理状态和零件脱落
class_name BattleTop
extends RigidBody2D

const PhysicsResolverClass = preload("res://scripts/PhysicsResolver.gd")
const AcornVisualScript = preload("res://scripts/AcornVisual.gd")
const CELL_SIZE = 16

# ── 可在 Inspector 调整的参数 ──
@export var drift_scale: float = 0.001
@export var arena_pull_force: float = 200.0
@export var hit_impulse_threshold: float = 200.0
@export var max_hp: float = 1000.0         ## 最大生命值
@export var acorn_tint: Color = Color(1, 1, 1, 1)

var arena_center: Vector2 = Vector2.ZERO

var resolver_result
var grid_data
var current_hp: float = 300.0

var _shape_needs_update: bool = false
var _is_dead: bool = false
var _initialized: bool = false

signal top_died(top)
signal item_detached(top, instance_id: int)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var visual_node: Node2D = $Visual

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	freeze = true  # 初始冻结，等 setup() 完成后才激活

# ───────────────────────────── 初始化 ──────────────────────────────

## 注入物理参数并启动陀螺
func setup(p_grid_data, p_resolver_result) -> void:
	grid_data = p_grid_data
	resolver_result = p_resolver_result
	current_hp = max_hp
	_apply_physics_params()
	angular_velocity = PhysicsResolverClass.calc_initial_angular_velocity(resolver_result)
	_rebuild_visual()
	freeze = false
	_initialized = true

func _apply_physics_params() -> void:
	mass = resolver_result.total_mass
	center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = resolver_result.center_of_mass
	inertia = 0.0
	# 固定圆形碰撞体，不随背包形状变化
	if collision_shape.shape == null:
		var circle = CircleShape2D.new()
		circle.radius = 14.0
		collision_shape.shape = circle

# ───────────────────────────── 物理循环 ──────────────────────────────

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if not _initialized or _is_dead:
		return

	var omega = state.angular_velocity

	# ── 偏心离心力 ──
	# F = transform.basis_xform(com_offset) × ω² × mass × drift_scale
	if center_of_mass.length_squared() > 0.01:
		var com_world_dir = state.transform.basis_xform(center_of_mass).normalized()
		var force_magnitude = center_of_mass.length() * omega * omega * mass * drift_scale
		state.apply_central_force(com_world_dir * force_magnitude)

	# ── 擂台向心引力（随距离增强，碰撞带向心分力）──
	var to_center = arena_center - state.transform.origin
	var dist = to_center.length()
	if dist > 1.0:
		# 距离越远力越大，确保两个橙子总会向中心汇聚
		state.apply_central_force(to_center.normalized() * arena_pull_force * (1.0 + dist / 30.0))

func _physics_process(_delta: float) -> void:
	if _shape_needs_update:
		_shape_needs_update = false
		var new_result = PhysicsResolverClass.resolve(grid_data)
		resolver_result = new_result
		mass = new_result.total_mass
		center_of_mass = new_result.center_of_mass
		inertia = 0.0
		# 圆形碰撞体不变，只更新质心和质量
		_rebuild_visual()

# ───────────────────────────── 碰撞与零件脱落 ────────────────────────

func _on_body_entered(body: Node) -> void:
	if _is_dead or not body is BattleTop:
		return
	var other := body as BattleTop

	var rel_vel = linear_velocity - other.linear_velocity
	var impulse = rel_vel.length() * mass
	if impulse < hit_impulse_threshold:
		return

	# 碰撞参与双方都受伤（冲量比例）
	var dmg = impulse * 0.014
	current_hp -= dmg
	if current_hp <= 0.0:
		_die()
		return

	_try_detach_outer_item(impulse)

func _try_detach_outer_item(impulse: float) -> void:
	# 找到离碰撞方向最近的外圈道具并扣耐久
	if grid_data == null or grid_data.placed_items.is_empty():
		return

	# 简化：找耐久最低的非核心道具
	var target_entry = null
	var lowest_dur = INF
	for entry in grid_data.placed_items:
		if entry["item"].is_core:
			continue
		if entry["current_durability"] < 0:  # 无限耐久
			continue
		if entry["current_durability"] < lowest_dur:
			lowest_dur = entry["current_durability"]
			target_entry = entry

	if target_entry == null:
		return

	target_entry["current_durability"] -= impulse
	if target_entry["current_durability"] <= 0:
		var iid = target_entry["instance_id"]
		grid_data.remove_item(iid)
		_shape_needs_update = true
		emit_signal("item_detached", self, iid)

# ───────────────────────────── 死亡 ────────────────────────────────

func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	emit_signal("top_died", self)

func is_dead() -> bool:
	return _is_dead

# ───────────────────────────── 可视化重建 ─────────────────────────────

func _rebuild_visual() -> void:
	for child in visual_node.get_children():
		child.queue_free()

	var acorn = AcornVisualScript.new()
	acorn.tint = acorn_tint

	# 收集道具颜色作为圆点标记
	if grid_data != null:
		for entry in grid_data.placed_items:
			if not entry["item"].is_core:
				acorn.item_colors.append(entry["item"].color)

	visual_node.add_child(acorn)
