extends Weapon
class_name Axe

## Топор - медленное оружие, высокий урон, большие раны

func _ready():
	weapon_type = WeaponType.AXE
	damage = 0.4
	attack_speed = 1.2
	weapon_range = 1.8
	can_block = true
	block_duration = 0.4
	attack_animation = "axe_attack"
	block_animation = "axe_block"

