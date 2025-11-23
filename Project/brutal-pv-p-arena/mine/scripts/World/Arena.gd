extends Node3D
class_name Arena

## Арена для боя

@export var size: Vector2 = Vector2(20, 20)  # Размер арены
@export var wall_height: float = 3.0

func _ready():
	generate_arena()

func generate_arena():
	## Генерирует арену с препятствиями
	# Пол
	create_floor()
	
	# Стены
	create_walls()
	
	# Препятствия
	create_obstacles()
	
	# Освещение
	setup_lighting()

func create_floor():
	## Создает пол арены
	var floor_mesh = PlaneMesh.new()
	floor_mesh.size = size
	
	var floor_instance = MeshInstance3D.new()
	floor_instance.mesh = floor_mesh
	floor_instance.position = Vector3(0, 0, 0)
	
	# Материал пола
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.3, 0.3)
	material.roughness = 0.8
	floor_instance.material_override = material
	
	# Коллайдер для пола
	var static_body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(size.x, 0.1, size.y)
	collision.shape = shape
	collision.position = Vector3(0, -0.05, 0)
	static_body.add_child(collision)
	
	add_child(floor_instance)
	add_child(static_body)

func create_walls():
	## Создает стены вокруг арены
	var wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.4, 0.4, 0.4)
	wall_material.roughness = 0.7
	
	# Стены (4 стороны)
	var walls = [
		{"pos": Vector3(size.x/2, wall_height/2, 0), "size": Vector3(0.2, wall_height, size.y)},
		{"pos": Vector3(-size.x/2, wall_height/2, 0), "size": Vector3(0.2, wall_height, size.y)},
		{"pos": Vector3(0, wall_height/2, size.y/2), "size": Vector3(size.x, wall_height, 0.2)},
		{"pos": Vector3(0, wall_height/2, -size.y/2), "size": Vector3(size.x, wall_height, 0.2)}
	]
	
	for wall_data in walls:
		var wall_mesh = BoxMesh.new()
		wall_mesh.size = wall_data.size
		
		var wall_instance = MeshInstance3D.new()
		wall_instance.mesh = wall_mesh
		wall_instance.position = wall_data.pos
		wall_instance.material_override = wall_material
		
		# Коллайдер
		var static_body = StaticBody3D.new()
		var collision = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = wall_data.size
		collision.shape = shape
		static_body.add_child(collision)
		static_body.position = wall_data.pos
		
		add_child(wall_instance)
		add_child(static_body)

func create_obstacles():
	## Создает препятствия на арене
	var obstacle_count = 8
	
	for i in range(obstacle_count):
		var pos = Vector3(
			randf_range(-size.x/2 + 2, size.x/2 - 2),
			0,
			randf_range(-size.y/2 + 2, size.y/2 - 2)
		)
		
		# Случайный тип препятствия
		var obstacle_type = randi() % 3
		match obstacle_type:
			0:
				create_box_obstacle(pos)
			1:
				create_barrel_obstacle(pos)
			2:
				create_wall_obstacle(pos)

func create_box_obstacle(position: Vector3):
	## Создает коробку
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(1, 1, 1)
	
	var box_instance = MeshInstance3D.new()
	box_instance.mesh = box_mesh
	box_instance.position = position + Vector3(0, 0.5, 0)
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 0.3, 0.2)
	box_instance.material_override = material
	
	# Коллайдер
	var static_body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(1, 1, 1)
	collision.shape = shape
	collision.position = Vector3(0, 0.5, 0)
	static_body.add_child(collision)
	static_body.position = position
	
	add_child(box_instance)
	add_child(static_body)

func create_barrel_obstacle(position: Vector3):
	## Создает бочку
	var cylinder_mesh = CylinderMesh.new()
	cylinder_mesh.height = 1.0
	cylinder_mesh.top_radius = 0.5
	cylinder_mesh.bottom_radius = 0.5
	
	var barrel_instance = MeshInstance3D.new()
	barrel_instance.mesh = cylinder_mesh
	barrel_instance.position = position + Vector3(0, 0.5, 0)
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.2, 0.1)
	barrel_instance.material_override = material
	
	# Коллайдер
	var static_body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	var shape = CylinderShape3D.new()
	shape.height = 1.0
	shape.radius = 0.5
	collision.shape = shape
	collision.position = Vector3(0, 0.5, 0)
	static_body.add_child(collision)
	static_body.position = position
	
	add_child(barrel_instance)
	add_child(static_body)

func create_wall_obstacle(position: Vector3):
	## Создает стену-препятствие
	var wall_mesh = BoxMesh.new()
	wall_mesh.size = Vector3(2, 1.5, 0.2)
	
	var wall_instance = MeshInstance3D.new()
	wall_instance.mesh = wall_mesh
	wall_instance.position = position + Vector3(0, 0.75, 0)
	wall_instance.rotation.y = randf() * PI  # Случайный поворот
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.4, 0.4, 0.4)
	wall_instance.material_override = material
	
	# Коллайдер
	var static_body = StaticBody3D.new()
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(2, 1.5, 0.2)
	collision.shape = shape
	collision.position = Vector3(0, 0.75, 0)
	static_body.add_child(collision)
	static_body.position = position
	static_body.rotation.y = wall_instance.rotation.y
	
	add_child(wall_instance)
	add_child(static_body)

func setup_lighting():
	## Настраивает освещение арены
	# Направленный свет (солнце)
	var directional_light = DirectionalLight3D.new()
	directional_light.position = Vector3(5, 10, 5)
	directional_light.rotation_degrees = Vector3(-45, -45, 0)
	directional_light.light_energy = 0.8
	directional_light.shadow_enabled = true
	add_child(directional_light)
	
	# Дополнительные источники света
	for i in range(3):
		var point_light = OmniLight3D.new()
		point_light.position = Vector3(
			randf_range(-size.x/2, size.x/2),
			3,
			randf_range(-size.y/2, size.y/2)
		)
		point_light.light_energy = 0.5
		point_light.light_color = Color(1.0, 0.9, 0.7)  # Теплый свет
		add_child(point_light)
