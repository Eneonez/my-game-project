extends Node
class_name BloodSystem

## Система крови: частицы, следы, окрашивание

@export var blood_particle_scene: PackedScene
@export var blood_splatter_scene: PackedScene
@export var blood_trail_scene: PackedScene

var blood_pools: Array[Node3D] = []
var blood_trails: Array[Node3D] = []
var max_blood_pools: int = 50
var max_blood_trails: int = 100
var last_trail_position: Vector3 = Vector3.ZERO
var trail_timer: float = 0.0
var trail_interval: float = 0.3  # Интервал между следами

func _ready():
	# Создаем пулы для переиспользования объектов
	pass

func create_blood_fountain(position: Vector3, direction: Vector3, intensity: float = 1.0):
	## Создает фонтан крови при ударе
	var particles = create_blood_particles(position)
	if particles:
		particles.emitting = true
		particles.amount = int(100 * intensity)
		particles.direction = direction
		particles.initial_velocity_min = 2.0 * intensity
		particles.initial_velocity_max = 5.0 * intensity
		
		# Автоматически удаляем через 5 секунд
		await get_tree().create_timer(5.0).timeout
		if is_instance_valid(particles):
			particles.queue_free()

func create_blood_splatter(position: Vector3, normal: Vector3, size: float = 1.0):
	## Создает кровавое пятно на поверхности
	var splatter = create_blood_splatter_mesh(position, normal, size)
	if splatter:
		blood_pools.append(splatter)
		
		# Ограничиваем количество луж
		if blood_pools.size() > max_blood_pools:
			var old_pool = blood_pools.pop_front()
			if is_instance_valid(old_pool):
				old_pool.queue_free()

func create_blood_trail(start_pos: Vector3, end_pos: Vector3, width: float = 0.1):
	## Создает кровавый след между точками
	var trail = create_blood_trail_mesh(start_pos, end_pos, width)
	if trail:
		blood_trails.append(trail)
		
		# Ограничиваем количество следов
		if blood_trails.size() > max_blood_trails:
			var old_trail = blood_trails.pop_front()
			if is_instance_valid(old_trail):
				old_trail.queue_free()

func create_blood_particles(position: Vector3) -> GPUParticles3D:
	## Создает систему частиц крови
	var particles = GPUParticles3D.new()
	particles.position = position
	
	# Настройка частиц
	var process_material = ParticleProcessMaterial.new()
	process_material.direction = Vector3(0, -1, 0)
	process_material.initial_velocity_min = 2.0
	process_material.initial_velocity_max = 5.0
	process_material.gravity = Vector3(0, -9.8, 0)
	process_material.scale_min = 0.1
	process_material.scale_max = 0.3
	
	# Цвет крови
	var color_ramp = Gradient.new()
	color_ramp.colors = PackedColorArray([Color(0.8, 0.0, 0.0, 1.0), Color(0.5, 0.0, 0.0, 0.0)])
	process_material.color_ramp = color_ramp
	
	particles.process_material = process_material
	particles.amount = 100
	particles.lifetime = 2.0
	particles.emitting = false
	
	# Добавляем в сцену
	var scene = get_tree().current_scene
	if scene:
		scene.add_child(particles)
	
	return particles

func create_blood_splatter_mesh(position: Vector3, normal: Vector3, size: float) -> MeshInstance3D:
	## Создает меш кровавого пятна
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.position = position
	
	# Создаем простой круглый меш
	var plane = PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.material = create_blood_material()
	
	mesh_instance.mesh = plane
	
	# Ориентируем по нормали
	mesh_instance.look_at(position + normal, Vector3.UP)
	mesh_instance.rotate_object_local(Vector3.RIGHT, PI / 2)
	
	var scene = get_tree().current_scene
	if scene:
		scene.add_child(mesh_instance)
	
	return mesh_instance

func create_blood_trail_mesh(start_pos: Vector3, end_pos: Vector3, width: float) -> MeshInstance3D:
	## Создает меш кровавого следа
	var mesh_instance = MeshInstance3D.new()
	
	# Создаем простой прямоугольный меш
	var quad = QuadMesh.new()
	quad.size = Vector2(width, start_pos.distance_to(end_pos))
	quad.material = create_blood_material()
	
	mesh_instance.mesh = quad
	mesh_instance.position = (start_pos + end_pos) / 2.0
	mesh_instance.look_at(end_pos, Vector3.UP)
	
	var scene = get_tree().current_scene
	if scene:
		scene.add_child(mesh_instance)
	
	return mesh_instance

func create_blood_material() -> StandardMaterial3D:
	## Создает материал крови
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.6, 0.0, 0.0, 0.8)
	material.roughness = 0.9
	material.metallic = 0.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material

func stain_character(character: Node3D, wound_position: Vector3):
	## Окрашивает персонажа кровью (упрощенная версия)
	# В реальной игре здесь бы была система окрашивания текстуры
	# Пока просто создаем визуальный эффект
	if character and character.has_method("add_blood_stain"):
		character.add_blood_stain(wound_position)

func update_blood_trails(character: CharacterBody3D, delta: float):
	## Обновляет кровавые следы при движении раненных персонажей
	if not character:
		return
	
	# Проверяем, есть ли кровотечение
	var has_bleeding = false
	var wound_system = null
	
	if character.has_method("get_wound_system"):
		wound_system = character.get_wound_system()
	elif character.has_node("WoundSystem"):
		wound_system = character.get_node("WoundSystem") as WoundSystem
	
	if wound_system:
		for wound in wound_system.wounds:
			if wound.is_bleeding:
				has_bleeding = true
				break
	
	if not has_bleeding:
		last_trail_position = character.global_position
		return
	
	# Создаем следы с интервалом
	trail_timer += delta
	if trail_timer >= trail_interval:
		trail_timer = 0.0
		var current_pos = character.global_position
		
		# Инициализируем первую позицию
		if last_trail_position == Vector3.ZERO:
			last_trail_position = current_pos
		
		if last_trail_position.distance_to(current_pos) > 0.5:
			create_blood_trail(last_trail_position, current_pos, 0.15)
			last_trail_position = current_pos

