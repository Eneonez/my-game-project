extends Weapon
class_name BrassKnuckles

## Кастет - оглушение, быстрые удары

@export var stun_duration: float = 1.5  # Длительность оглушения
@export var stun_chance: float = 0.3  # Шанс оглушения

func _ready():
	weapon_type = WeaponType.BRASS_KNUCKLES
	damage = 0.2
	attack_speed = 2.5  # Очень быстрое оружие
	weapon_range = 1.0
	can_block = false
	block_duration = 0.0
	attack_animation = "brass_knuckles_attack"
	block_animation = ""

func check_hit():
	## Проверяет попадание кастета с шансом оглушения
	if not owner_character:
		return
	
	# Используем улучшенную систему попадания из базового класса
	var space_state = get_world_3d().direct_space_state
	var forward = owner_character.transform.basis.z * -1.0
	var start_pos = owner_character.global_position + Vector3(0, 1.0, 0)  # На уровне груди
	var end_pos = start_pos + forward * range
	
	var query = PhysicsRayQueryParameters3D.create(start_pos, end_pos)
	query.exclude = [owner_character]
	query.collision_mask = 1  # Слой игроков
	
	var result = space_state.intersect_ray(query)
	if result:
		var hit_position = result.position
		var hit_body = result.collider
		
		if hit_body.has_method("take_damage"):
			# Проверяем блок
			if hit_body.has_method("is_blocking") and hit_body.is_blocking():
				# Удар заблокирован
				return
			
			hit_body.take_damage(hit_position, damage, weapon_type_to_string())
			attack_hit.emit(hit_position, damage)
			
			# Проверяем оглушение
			if randf() < stun_chance and hit_body.has_method("apply_stun"):
				hit_body.apply_stun(stun_duration)

