extends Weapon
class_name Knife

## Нож - быстрое оружие, низкий урон

func _ready():
	weapon_type = WeaponType.KNIFE
	damage = 0.25
	attack_speed = 2.0
	weapon_range = 1.2
	can_block = true
	block_duration = 0.2
	attack_animation = "knife_attack"
	block_animation = "knife_block"
