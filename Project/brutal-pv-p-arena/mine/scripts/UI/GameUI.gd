extends Control
class_name GameUI

## Минимальный UI игры

@onready var weapon_panel: Panel = $WeaponPanel
@onready var weapon_label: Label = $WeaponPanel/WeaponLabel
@onready var stamina_bar: ProgressBar = $StaminaBar
@onready var death_overlay: Panel = $DeathOverlay
@onready var death_label: Label = $DeathOverlay/DeathLabel

var player: Player = null

func _ready():
	death_overlay.visible = false
	update_weapon_display()

func set_player(p: Player):
	player = p
	if player and player.wound_system:
		player.wound_system.death_occurred.connect(_on_player_death)

func _process(_delta):
	if not player:
		return
	
	# Обновляем выносливость
	if stamina_bar:
		var stamina_percent = player.stamina / player.STAMINA_MAX
		stamina_bar.value = stamina_percent * 100
	
	# Обновляем оружие
	update_weapon_display()

func update_weapon_display():
	if not player or not weapon_label:
		return
	
	if player.current_weapon:
		weapon_label.text = player.current_weapon.get_weapon_name()
	else:
		weapon_label.text = "Нет оружия"

func _on_player_death():
	## Показывает экран смерти
	if death_overlay:
		death_overlay.visible = true
		death_label.text = "ВЫ УМЕРЛИ"
