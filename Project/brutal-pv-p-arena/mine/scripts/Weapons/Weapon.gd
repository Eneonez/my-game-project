extends Node3D
class_name Weapon

## Базовый класс оружия

enum WeaponType {
	KNIFE,
	AXE,
	SAW,
	BRASS_KNUCKLES
}

@export var weapon_type: WeaponType
@export var damage: float = 0.3
@export var attack_speed: float = 1.0  # Ударов в секунду
@export var weapon_range: float = 1.5
@export var can_block: bool = true
@export var block_duration: float = 0.3

@export var attack_animation: String = "attack"
@export var block_animation: String = "block"

var is_attacking: bool = false
var is_blocking: bool = false
var attack_cooldown: float = 0.0
var owner_character: CharacterBody3D

signal attack_hit(hit_position: Vector3, damage: float)
signal attack_started
signal attack_ended
signal block_started
signal block_ended

func _ready():
	pass

func _process(delta):
	if attack_cooldown > 0.0:
		attack_cooldown -= delta

func can_attack() -> bool:
	return not is_attacking and attack_cooldown <= 0.0

func start_attack():
	if not can_attack():
		return false
	
	is_attacking = true
	attack_cooldown = 1.0 / attack_speed
	attack_started.emit()
	
	# Анимация атаки
	if owner_character and owner_character.has_method("play_animation"):
		owner_character.play_animation(attack_animation)
	
	# Проверка попадания через короткое время
	await get_tree().create_timer(0.2).timeout
	check_hit()
	
	# Завершение атаки
	await get_tree().create_timer(0.3).timeout
	is_attacking = false
	attack_ended.emit()
	
	return true

func check_hit():
	## Проверяет попадание оружия
	if not owner_character:
		return
	
	# Используем Area3D для более точного определения попадания
	var space_state = get_world_3d().direct_space_state
	var forward = owner_character.transform.basis.z * -1.0
	var start_pos = owner_character.global_position + Vector3(0, 1.0, 0)  # На уровне груди
	var end_pos = start_pos + forward * weapon_range
	
	var query = PhysicsRayQueryParameters3D.create(start_pos, end_pos)
	query.exclude = [owner_character]
	query.collision_mask = 1  # Слой игроков
	
	var result = space_state.intersect_ray(query)
	if result:
		var hit_position = result.position
		var hit_body = result.collider
		
		# Проверяем, это ли игрок
		if hit_body.has_method("take_damage"):
			# Проверяем блок
			if hit_body.has_method("is_blocking") and hit_body.is_blocking():
				# Удар заблокирован
				return
			
			hit_body.take_damage(hit_position, damage, weapon_type_to_string())
			attack_hit.emit(hit_position, damage)

func start_block():
	if not can_block:
		return false
	
	is_blocking = true
	block_started.emit()
	
	if owner_character and owner_character.has_method("play_animation"):
		owner_character.play_animation(block_animation)
	
	# Блок длится определенное время
	await get_tree().create_timer(block_duration).timeout
	is_blocking = false
	block_ended.emit()
	
	return true

func weapon_type_to_string() -> String:
	match weapon_type:
		WeaponType.KNIFE:
			return "knife"
		WeaponType.AXE:
			return "axe"
		WeaponType.SAW:
			return "saw"
		WeaponType.BRASS_KNUCKLES:
			return "brass_knuckles"
		_:
			return "unknown"

func get_weapon_name() -> String:
	match weapon_type:
		WeaponType.KNIFE:
			return "Нож"
		WeaponType.AXE:
			return "Топор"
		WeaponType.SAW:
			return "Пила"
		WeaponType.BRASS_KNUCKLES:
			return "Кастет"
		_:
			return "Неизвестно"
