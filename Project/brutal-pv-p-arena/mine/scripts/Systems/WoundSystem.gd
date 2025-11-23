extends Node
class_name WoundSystem

## Система управления ранениями персонажа

signal wound_added(wound: Wound)
signal part_destroyed(part: BodyPart.PartType)
signal death_occurred

@export var body_parts: Array[BodyPart] = []
@export var wounds: Array[Wound] = []
@export var blood_loss: float = 0.0  # Общая потеря крови (0.0 - 1.0)
@export var consciousness: float = 1.0  # Сознание (0.0 = потеря сознания)
@export var is_dead: bool = false
@export var destroyed_parts: Array[BodyPart.PartType] = []

var character: CharacterBody3D
var blood_particle_system: GPUParticles3D
var wound_markers: Array[Node3D] = []
var wound_mesh_instances: Array[MeshInstance3D] = []
var pain_sound_timer: float = 0.0
var pain_sound_interval: float = 2.0

func _ready():
	# Инициализация частей тела
	body_parts = [
		BodyPart.new(BodyPart.PartType.HEAD, Vector3(0, 1.7, 0)),
		BodyPart.new(BodyPart.PartType.TORSO, Vector3(0, 1.2, 0)),
		BodyPart.new(BodyPart.PartType.LEFT_ARM, Vector3(-0.4, 1.3, 0)),
		BodyPart.new(BodyPart.PartType.RIGHT_ARM, Vector3(0.4, 1.3, 0)),
		BodyPart.new(BodyPart.PartType.LEFT_LEG, Vector3(-0.2, 0.6, 0)),
		BodyPart.new(BodyPart.PartType.RIGHT_LEG, Vector3(0.2, 0.6, 0))
	]

func _process(delta):
	if is_dead:
		return
	
	# Обновление кровотечения
	update_bleeding(delta)
	
	# Обновление сознания
	update_consciousness(delta)
	
	# Проверка смерти
	check_death()
	
	# Воспроизведение стонов при критических ранах
	if not is_dead and consciousness < 0.5:
		play_pain_sound(delta)

func apply_wound(hit_position: Vector3, weapon_type: String, damage: float) -> Wound:
	## Применяет рану на основе позиции удара
	if is_dead:
		return null
	
	# Определяем часть тела по позиции
	var body_part = get_body_part_at_position(hit_position)
	if body_part == null:
		body_part = body_parts[1]  # По умолчанию туловище
	
	# Определяем тип раны по оружию
	var wound_type = Wound.WoundType.CUT
	match weapon_type:
		"knife":
			wound_type = Wound.WoundType.STAB
		"axe":
			wound_type = Wound.WoundType.CUT
			damage *= 1.5
		"saw":
			wound_type = Wound.WoundType.CUT
			damage *= 0.8
	
	# Критический удар в голову = мгновенная смерть
	if body_part.part_type == BodyPart.PartType.HEAD and damage > 0.3:
		is_dead = true
		blood_loss = 1.0
		consciousness = 0.0
		death_occurred.emit()
		return null
	
	# Создаем рану
	var wound = Wound.new(body_part.part_type, wound_type, hit_position, damage)
	wounds.append(wound)
	
	# Создаем визуальный маркер раны
	create_wound_marker(wound)
	
	# Увеличиваем потерю крови
	blood_loss += wound.bleeding_rate * 0.1
	
	# Если конечность получила критический урон - уничтожаем её
	if wound.severity > 0.7:
		if body_part.affects_movement or body_part.affects_attack:
			if not destroyed_parts.has(body_part.part_type):
				destroyed_parts.append(body_part.part_type)
				part_destroyed.emit(body_part.part_type)
	
	wound_added.emit(wound)
	return wound

func get_body_part_at_position(position: Vector3) -> BodyPart:
	## Находит ближайшую часть тела к позиции
	var closest_part: BodyPart = null
	var closest_distance = INF
	
	for part in body_parts:
		var distance = position.distance_to(part.position)
		if distance < closest_distance:
			closest_distance = distance
			closest_part = part
	
	return closest_part

func update_bleeding(delta: float):
	## Обновляет кровотечение
	var total_bleeding = 0.0
	for wound in wounds:
		if wound.is_bleeding:
			total_bleeding += wound.bleeding_rate
	
	blood_loss += total_bleeding * delta
	
	# Ограничиваем потерю крови
	blood_loss = clamp(blood_loss, 0.0, 1.0)
	
	# Если потеря крови критическая - смерть
	if blood_loss >= 0.95:
		is_dead = true
		death_occurred.emit()

func update_consciousness(delta: float):
	## Обновляет уровень сознания
	# Потеря сознания от боли при критических ранах
	var pain_level = 0.0
	for wound in wounds:
		if wound.severity > 0.6:
			pain_level += wound.severity * 0.1
	
	# Потеря сознания от потери крови
	pain_level += blood_loss * 0.3
	
	consciousness -= pain_level * delta
	consciousness = clamp(consciousness, 0.0, 1.0)
	
	# Если сознание упало до 0 - персонаж падает
	if consciousness <= 0.0 and not is_dead:
		# Персонаж теряет сознание, но не умирает сразу
		pass

func check_death():
	## Проверяет условия смерти
	if is_dead:
		return
	
	# Смерть от потери крови
	if blood_loss >= 0.95:
		is_dead = true
		death_occurred.emit()
	
	# Смерть от критических ранений
	var critical_wounds = 0
	for wound in wounds:
		if wound.severity > 0.8 and wound.body_part == BodyPart.PartType.TORSO:
			critical_wounds += 1
	
	if critical_wounds >= 2:
		is_dead = true
		death_occurred.emit()

func can_move() -> bool:
	## Проверяет, может ли персонаж двигаться
	if is_dead or consciousness <= 0.0:
		return false
	
	for part_type in destroyed_parts:
		var part = get_body_part_by_type(part_type)
		if part and part.affects_movement:
			return false
	
	return true

func can_attack() -> bool:
	## Проверяет, может ли персонаж атаковать
	if is_dead or consciousness <= 0.0:
		return false
	
	for part_type in destroyed_parts:
		var part = get_body_part_by_type(part_type)
		if part and part.affects_attack:
			return false
	
	return true

func get_body_part_by_type(part_type: BodyPart.PartType) -> BodyPart:
	for part in body_parts:
		if part.part_type == part_type:
			return part
	return null

func get_blood_loss_percentage() -> float:
	return blood_loss

func get_consciousness_percentage() -> float:
	return consciousness

func play_pain_sound(delta: float):
	## Воспроизводит стоны при боли
	pain_sound_timer += delta
	if pain_sound_timer >= pain_sound_interval:
		pain_sound_timer = 0.0
		if character and character.has_method("play_pain_sound"):
			character.play_pain_sound()

func create_wound_marker(wound: Wound):
	## Создает визуальный маркер раны на модели персонажа
	if not character:
		return
	
	# Создаем простой меш для раны
	var wound_mesh = SphereMesh.new()
	wound_mesh.radius = 0.05 * wound.severity
	wound_mesh.height = 0.1 * wound.severity
	
	var wound_instance = MeshInstance3D.new()
	wound_instance.mesh = wound_mesh
	wound_instance.position = wound.position
	
	# Материал раны (красный)
	var material = StandardMaterial3D.new()
	match wound.wound_type:
		Wound.WoundType.STAB:
			material.albedo_color = Color(0.8, 0.0, 0.0)  # Ярко-красный для колотых ран
		Wound.WoundType.CUT:
			material.albedo_color = Color(0.6, 0.0, 0.0)  # Темно-красный для порезов
		Wound.WoundType.BRUISE:
			material.albedo_color = Color(0.3, 0.1, 0.2)  # Фиолетовый для синяков
		_:
			material.albedo_color = Color(0.5, 0.0, 0.0)
	
	material.emission_enabled = true
	material.emission = material.albedo_color * 0.3
	wound_instance.material_override = material
	
	# Добавляем к персонажу
	character.add_child(wound_instance)
	wound_mesh_instances.append(wound_instance)

