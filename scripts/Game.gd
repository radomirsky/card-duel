extends Node2D

const DIALOGUE_LINES: PackedStringArray = [
	"Еее: О, ты как раз вовремя!",
	"Еее: Держи карту Дождя — на поле она тебе пригодится.",
	"Еее: Дальше может кто-то выскочить… Если что — бей по F. Удачи!",
]

@export var player_max_hp: int = 10
@export var enemy_max_hp: int = 12
@export var combat_delay_sec: float = 2.0

@onready var world: Node2D = $World
@onready var player := $World/Player
@onready var enemy := $World/Enemy
@onready var eee_npc: Node2D = $World/EeeNpc
@onready var backdrop: ColorRect = $World/Backdrop
@onready var battle_field: Sprite2D = $World/BattleField
@onready var player_hp_label: Label = $HUD/Panel/VBox/PlayerHP
@onready var enemy_hp_label: Label = $HUD/Panel/VBox/EnemyHP
@onready var hint_label: Label = $HUD/Panel/VBox/Hint
@onready var rain_card: Control = $HUD/CardHand
@onready var card_caption: Label = $HUD/CardHand/CardPanel/HBox/CardCaption
@onready var rain_card_icon: TextureRect = $HUD/CardHand/CardPanel/HBox/RainCardIcon
@onready var enemy_hp_bar_world: TextureProgressBar = $World/Enemy/HPBar
@onready var dialogue_root: CanvasLayer = $DialogueLayer
@onready var dialogue_text: Label = $DialogueLayer/Panel/Margin/VBox/Text
@onready var dialogue_hint: Label = $DialogueLayer/Panel/Margin/VBox/AdvanceHint

var player_hp: int
var enemy_hp: int
var game_over := false
var _near_eee := false
var _dialogue_open := false
var _dialogue_index := 0
var _gave_card := false
var _combat_started := false


func _ready() -> void:
	player_hp = player_max_hp
	enemy_hp = enemy_max_hp

	player.died.connect(_on_player_died)
	enemy.died.connect(_on_enemy_died)
	player.hit.connect(_on_player_hit)
	enemy.hit.connect(_on_enemy_hit)

	eee_npc.player_near_changed.connect(_on_eee_range_changed)

	player.set_target(null)
	player.set_hp(player_hp, player_max_hp)
	enemy.set_hp(enemy_hp, enemy_max_hp)

	enemy.visible = true
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	enemy.set_target(null)
	enemy.set_enabled(true)
	enemy_hp_bar_world.visible = false
	enemy_hp_label.visible = false

	battle_field.visible = false
	rain_card.visible = true
	_refresh_card_strip()
	dialogue_root.hide()

	_update_hud()


func _on_eee_range_changed(inside: bool) -> void:
	_near_eee = inside
	if not _gave_card and not _dialogue_open and not game_over:
		if inside:
			hint_label.text = "E — поговорить с Еее."
		else:
			hint_label.text = "Подойди к Еее. A/D — ходьба, пробел — прыжок."


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel") and not _dialogue_open:
		get_tree().quit()

	if Input.is_action_just_pressed("ui_accept") and game_over:
		_restart()

	if _dialogue_open and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact")):
		_advance_dialogue()
		return

	if (
		not _gave_card
		and not _dialogue_open
		and _near_eee
		and Input.is_action_just_pressed("interact")
	):
		_open_dialogue()


func _open_dialogue() -> void:
	_dialogue_open = true
	_dialogue_index = 0
	player.set_input_locked(true)
	dialogue_root.show()
	dialogue_hint.text = "Enter или E — дальше"
	_show_dialogue_line()


func _show_dialogue_line() -> void:
	if _dialogue_index < DIALOGUE_LINES.size():
		dialogue_text.text = DIALOGUE_LINES[_dialogue_index]
	else:
		_finish_dialogue()


func _advance_dialogue() -> void:
	_dialogue_index += 1
	if _dialogue_index >= DIALOGUE_LINES.size():
		_finish_dialogue()
	else:
		_show_dialogue_line()


func _finish_dialogue() -> void:
	_dialogue_open = false
	dialogue_root.hide()
	player.set_input_locked(false)
	_gave_card = true
	_refresh_card_strip()
	hint_label.text = "Карта Дождя внизу. Через пару секунд — поле и враг. Бой: F — удар."
	get_tree().create_timer(combat_delay_sec).timeout.connect(_start_combat)


func _start_combat() -> void:
	if _combat_started or game_over:
		return
	_combat_started = true
	backdrop.visible = false
	battle_field.visible = true
	enemy_hp_label.visible = true
	enemy_hp_bar_world.visible = true
	player.set_target(enemy)
	enemy.set_target(player)
	hint_label.text = "Поле боя! Подойди к врагу и жми F — удар. Esc — выход."


func _on_player_hit(damage: int) -> void:
	if game_over or not _combat_started:
		return
	enemy_hp = maxi(0, enemy_hp - damage)
	enemy.set_hp(enemy_hp, enemy_max_hp)
	_update_hud()
	if enemy_hp <= 0:
		enemy.die()


func _on_enemy_hit(damage: int) -> void:
	if game_over or not _combat_started:
		return
	player_hp = maxi(0, player_hp - damage)
	player.set_hp(player_hp, player_max_hp)
	_update_hud()
	if player_hp <= 0:
		player.die()


func _on_player_died() -> void:
	_end_game("Ты проиграл. Enter — перезапуск.")


func _on_enemy_died() -> void:
	_end_game("Победа! Enter — перезапуск.")


func _end_game(message: String) -> void:
	game_over = true
	player.set_enabled(false)
	enemy.set_enabled(false)
	hint_label.text = message


func _restart() -> void:
	get_tree().reload_current_scene()


func _update_hud() -> void:
	player_hp_label.text = "Игрок HP: %d/%d" % [player_hp, player_max_hp]
	enemy_hp_label.text = "Враг  HP: %d/%d" % [enemy_hp, enemy_max_hp]
	if not game_over and not _dialogue_open and not _near_eee and not _gave_card:
		hint_label.text = "Еeee слева, враг справа — оба на экране. Подойди к Еeee. A/D — ходьба, пробел — прыжок."


func _refresh_card_strip() -> void:
	if _gave_card:
		card_caption.text = "Карта Дождя:"
		rain_card_icon.modulate = Color.WHITE
	else:
		card_caption.text = "Карта — получишь у Еeee после разговора."
		rain_card_icon.modulate = Color(1, 1, 1, 0.35)
