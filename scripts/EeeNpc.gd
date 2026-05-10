extends Node2D

signal player_near_changed(inside: bool)

@onready var _zone: Area2D = $TalkZone
@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_align_sprite()
	_zone.body_entered.connect(_on_body_entered)
	_zone.body_exited.connect(_on_body_exited)


func _align_sprite() -> void:
	if _sprite.texture == null:
		return
	_sprite.centered = true
	_sprite.region_enabled = false
	var ts := _sprite.texture.get_size()
	var sc := _sprite.scale
	var world_h := ts.y * sc.y
	_sprite.position = Vector2(0, -world_h * 0.5)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_near_changed.emit(true)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_near_changed.emit(false)
