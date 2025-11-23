extends Weapon
class_name Saw

## Пила - средний урон, множественные раны

func _ready():
	weapon_type = WeaponType.SAW
	damage = 0.5
	attack_speed = 1.5
	weapon_range = 1.5
	can_block = false
	block_duration = 0.0
	attack_animation = "saw_attack"
	block_animation = ""

func check_hit():
	## Пила наносит множественные удары
	if not owner_character:
		return
	
	var space_state = get_world_3d().direct_space_state
	
	# Несколько проверок попадания для эффекта пилы
	for i in range(3):
		var query = PhysicsRayQueryParameters3D.create(
			owner_character.global_position,
			owner_character.global_position + owner_character.transform.basis.z * -weapon_range
		)
		query.exclude = [owner_character]
		
		var result = space_state.intersect_ray(query)
		if result:
			var hit_position = result.position
			var hit_body = result.collider
			
			if hit_body.has_method("take_damage"):
				hit_body.take_damage(hit_position, damage * 0.5, weapon_type_to_string())
				attack_hit.emit(hit_position, damage * 0.5)
		
		await get_tree().create_timer(0.1).timeout
