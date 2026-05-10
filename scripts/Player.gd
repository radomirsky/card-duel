extends CharacterBody2D

signal hit(damage: int)
signal died

@export var move_speed: float = 220.0
@export var damage: int = 2
@export var attack_cooldown: float = 0.35
@export var attack_active_time: float = 0.10
@export var walk_cycle_speed: float = 14.0
@export var walk_leg_amplitude: float = 5.0
@export var gravity: float = 1400.0
@export var jump_velocity: float = 480.0
@export var max_fall_speed: float = 900.0

@onready var visual: Node2D = $Visual
@onready var body_sprite: Sprite2D = $Visual/BodySprite
@onready var legs_root: Node2D = $Visual/Legs
@onready var attack_area: Area2D = $Visual/AttackArea
@onready var attack_timer: Timer = $AttackTimer
@onready var cooldown_timer: Timer = $CooldownTimer
@onready var hp_bar: TextureProgressBar = $HPBar
@onready var left_leg: Node2D = $Visual/Legs/LeftLeg
@onready var right_leg: Node2D = $Visual/Legs/RightLeg
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _enabled := true
var _target: Node2D
var _walk_t := 0.0
var _left_leg_base_y := 0.0
var _right_leg_base_y := 0.0
var _facing := 1.0
var _input_locked := false


func _ready() -> void:
	add_to_group("player")
	attack_area.monitoring = false
	attack_timer.timeout.connect(_on_attack_timeout)
	cooldown_timer.timeout.connect(_on_cooldown_timeout)
	_align_visual_to_texture()
	_left_leg_base_y = left_leg.position.y
	_right_leg_base_y = right_leg.position.y
	_apply_facing()


func _align_visual_to_texture() -> void:
	if body_sprite.texture == null:
		return
	body_sprite.centered = true
	body_sprite.region_enabled = false
	var ts := body_sprite.texture.get_size()
	var sc := body_sprite.scale
	var world_h := ts.y * sc.y
	var world_w := ts.x * sc.x
	# Низ текстуры — у линии ног (локальный y = 0 у CharacterBody2D).
	body_sprite.position = Vector2(0, -world_h * 0.5)
	body_sprite.z_index = 0
	legs_root.z_index = 2
	# Ноги поверх статичных ног на картинке — анимируются отдельно.
	legs_root.position = Vector2(0, 0)
	left_leg.position = Vector2(-world_w * 0.11, 4)
	right_leg.position = Vector2(world_w * 0.11, 4)
	var rect := collision_shape.shape as RectangleShape2D
	if rect != null:
		var col_w := minf(world_w * 0.34, 110.0)
		var col_h := world_h * 0.82
		rect.size = Vector2(col_w, col_h)
		collision_shape.position = Vector2(0, -col_h * 0.5)
	attack_area.position = Vector2(world_w * 0.22 + 18.0, -world_h * 0.42)
	var bar_h := 10.0
	hp_bar.offset_top = -world_h - 18.0
	hp_bar.offset_bottom = -world_h - 18.0 + bar_h
	hp_bar.offset_left = -48.0
	hp_bar.offset_right = 48.0
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam:
		# Камера чуть выше центра персонажа — голова и ноги помещаются в кадр.
		cam.position = Vector2(0, -world_h * 0.38)
		cam.zoom = Vector2(0.88, 0.88)
		cam.limit_top = int(-world_h - 280)
		cam.limit_bottom = 520


func set_target(t: Node2D) -> void:
	_target = t


func set_input_locked(v: bool) -> void:
	_input_locked = v
	if _input_locked:
		velocity.x = 0.0


func set_enabled(v: bool) -> void:
	_enabled = v
	if not _enabled:
		velocity = Vector2.ZERO
		attack_area.monitoring = false


func set_hp(current_hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp


func die() -> void:
	died.emit()


func _physics_process(delta: float) -> void:
	if not _enabled:
		return

	var input_x := 0.0
	if not _input_locked:
		input_x = Input.get_axis("ui_left", "ui_right")

	velocity.x = input_x * move_speed
	velocity.y += gravity * delta
	velocity.y = minf(velocity.y, max_fall_speed)

	if not _input_locked and is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = -jump_velocity

	move_and_slide()

	if input_x != 0.0:
		_facing = signf(input_x)
		_apply_facing()

	var on_ground := is_on_floor()
	var moving_h := on_ground and absf(input_x) > 0.1
	if moving_h:
		_update_walk_anim(delta, true)
	else:
		_update_walk_anim(delta, false)

	if (
		not _input_locked
		and Input.is_action_just_pressed("attack")
		and cooldown_timer.is_stopped()
	):
		_start_attack()


func _apply_facing() -> void:
	visual.scale.x = _facing * absf(visual.scale.x) if visual.scale.x != 0.0 else _facing


func _update_walk_anim(delta: float, moving: bool) -> void:
	if not moving:
		_walk_t = 0.0
		left_leg.position.y = _left_leg_base_y
		right_leg.position.y = _right_leg_base_y
		return

	_walk_t += delta * walk_cycle_speed
	var s := sin(_walk_t) * walk_leg_amplitude
	left_leg.position.y = _left_leg_base_y - s
	right_leg.position.y = _right_leg_base_y + s


func _start_attack() -> void:
	attack_area.monitoring = true
	attack_timer.start(attack_active_time)
	cooldown_timer.start(attack_cooldown)


func _on_attack_timeout() -> void:
	attack_area.monitoring = false


func _on_cooldown_timeout() -> void:
	pass


func _on_attack_body_entered(body: Node) -> void:
	if not attack_area.monitoring:
		return
	if body == _target:
		hit.emit(damage)
