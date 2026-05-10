extends CharacterBody2D

signal hit(damage: int)
signal died

@export var move_speed: float = 160.0
@export var damage: int = 1
@export var attack_range: float = 64.0
@export var attack_cooldown: float = 0.6
@export var gravity: float = 1400.0
@export var max_fall_speed: float = 900.0

@onready var cooldown_timer: Timer = $CooldownTimer
@onready var hp_bar: TextureProgressBar = $HPBar
@onready var body_sprite: Sprite2D = $Visual/BodySprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _enabled := true
var _target: Node2D


func _ready() -> void:
	cooldown_timer.timeout.connect(_on_cooldown_timeout)
	_align_visual()


func _align_visual() -> void:
	if body_sprite.texture == null:
		return
	body_sprite.centered = true
	body_sprite.region_enabled = false
	var ts := body_sprite.texture.get_size()
	var sc := body_sprite.scale
	var world_h := ts.y * sc.y
	var world_w := ts.x * sc.x
	body_sprite.position = Vector2(0, -world_h * 0.5)
	var rect := collision_shape.shape as RectangleShape2D
	if rect != null:
		var col_w := minf(world_w * 0.34, 110.0)
		var col_h := world_h * 0.82
		rect.size = Vector2(col_w, col_h)
		collision_shape.position = Vector2(0, -col_h * 0.5)
	var bar_h := 10.0
	hp_bar.offset_top = -world_h - 18.0
	hp_bar.offset_bottom = -world_h - 18.0 + bar_h


func set_target(t: Node2D) -> void:
	_target = t


func set_enabled(v: bool) -> void:
	_enabled = v
	if not _enabled:
		velocity = Vector2.ZERO


func set_hp(current_hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp


func die() -> void:
	died.emit()


func _physics_process(delta: float) -> void:
	if not _enabled:
		return

	velocity.y += gravity * delta
	velocity.y = minf(velocity.y, max_fall_speed)

	if _target != null:
		var to_x := _target.global_position.x - global_position.x
		var dist_x := absf(to_x)
		if dist_x > attack_range:
			velocity.x = signf(to_x) * move_speed
		else:
			velocity.x = 0.0
			if is_on_floor() and cooldown_timer.is_stopped():
				hit.emit(damage)
				cooldown_timer.start(attack_cooldown)
	else:
		velocity.x = 0.0

	move_and_slide()


func _on_cooldown_timeout() -> void:
	pass
