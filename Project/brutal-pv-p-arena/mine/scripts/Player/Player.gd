extends CharacterBody3D
class_name Player

## Игрок с системой ранений, оружия и управления

@export var MOUSE_SENSITIVITY = 0.003  # Чувствительность мыши
@export var DASH_SPEED = 10.0
@export var DASH_DURATION = 0.3
@export var DASH_COOLDOWN = 2.0
@export var STAMINA_MAX = 100.0
@export var STAMINA_DASH_COST = 30.0
@export var STAMINA_REGEN = 20.0

@export var player_name: String = "Player"
@export var is_local: bool = true
@export var player_id: int = 1

# Компоненты
@onready var wound_system = $WoundSystem
@onready var blood_system = $BloodSystem
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var ragdoll: Node3D = $Ragdoll
@onready var animator: PlayerAnimator = $PlayerAnimator

# Оружие
var weapons: Array[Weapon] = []
var current_weapon_index: int = 0
var current_weapon: Weapon = null

# Оглушение
var is_stunned: bool = false
var stun_timer: float = 0.0

# Движение
var move_direction: Vector3 = Vector3.ZERO
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var is_dashing: bool = false
var stamina: float

# Сеть
var is_network_master: bool = false

func _ready():
	stamina = STAMINA_MAX
	# Инициализация систем
	wound_system = $WoundSystem
	blood_system = $BloodSystem
	camera_pivot = $CameraPivot
	camera = $CameraPivot/Camera3D
	mesh_instance = $MeshInstance3D
	animation_player = $AnimationPlayer
	ragdoll = $Ragdoll
	
	if wound_system:
		wound_system.character = self
		wound_system.death_occurred.connect(_on_death)
		wound_system.part_destroyed.connect(_on_part_destroyed)
	
	# Создаем базовое оружие
	create_default_weapons()
	equip_weapon(0)
	
	# Настройка камеры для локального игрока
	if is_local:
		camera.current = true
		# GTA5 стиль: камера сзади персонажа
		
		# Лок камеры - скрыть курсор и захватить его
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		print("Player ", player_id, ": Камера активирована и захвачена")
	
	# Создаем простую модель персонажа если её нет
	if not mesh_instance.mesh:
		setup_skeleton_materials()
	
	# Инициализируем кости скелета
	setup_skeleton_bones()

func _input(event: InputEvent):
	## Обработка ввода мыши
	if not is_local:
		return
	
	if event is InputEventMouseMotion:
		var mouse_motion = event as InputEventMouseMotion
		# Вращение камеры по мыши
		camera_pivot.rotate_y(-mouse_motion.relative.x * MOUSE_SENSITIVITY)
		camera_pivot.rotation.x = clamp(
			camera_pivot.rotation.x - mouse_motion.relative.y * MOUSE_SENSITIVITY,
			-PI/2.2, -PI/6  # От -80° до -30°
		)
		get_tree().root.set_input_as_handled()  # Не пропускаем дальше

func _physics_process(delta):
	# Только локальный игрок управляется через ввод
	if not is_local:
		return
	
	# Обновление таймеров
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta
	
	# Регенерация выносливости
	if not is_dashing:
		stamina = min(stamina + STAMINA_REGEN * delta, STAMINA_MAX)
	
	# Обновление оглушения
	if is_stunned:
		stun_timer -= delta
		if stun_timer <= 0.0:
			is_stunned = false
	
	# Обработка ввода
	handle_input(delta)
	
	# Движение (не работает если оглушен)
	if wound_system and wound_system.can_move() and not is_stunned:
		handle_movement(delta)
	else:
		velocity = Vector3.ZERO
	
	# Применяем движение
	move_and_slide()
	
	# Обновляем кровавые следы
	if blood_system and wound_system:
		blood_system.update_blood_trails(self, delta)
	
	# Синхронизация по сети
	if multiplayer.is_server() or multiplayer.get_unique_id() == player_id:
		if multiplayer.has_multiplayer_peer():
			rpc("sync_position", global_position, rotation)
			# Синхронизация ран
			if wound_system:
				var wounds_data = []
				for wound in wound_system.wounds:
					wounds_data.append({
						"body_part": wound.body_part,
						"wound_type": wound.wound_type,
						"position": wound.position,
						"severity": wound.severity
					})
					rpc("sync_wounds", wounds_data)
					rpc("sync_blood_loss", wound_system.blood_loss, wound_system.consciousness)

func handle_input(_delta):
	## Обработка ввода игрока
	if is_dead():
		return
	
	# Движение относительно камеры (как в GTA5)
	move_direction = Vector3.ZERO
	var camera_basis = camera_pivot.global_transform.basis
	
	if Input.is_action_pressed("move_forward"):
		move_direction -= camera_basis.z
	if Input.is_action_pressed("move_backward"):
		move_direction += camera_basis.z
	if Input.is_action_pressed("move_left"):
		move_direction -= camera_basis.x
	if Input.is_action_pressed("move_right"):
		move_direction += camera_basis.x
	
	move_direction.y = 0.0  # Игнорируем вертикальное направление
	move_direction = move_direction.normalized()
	
	# Поворот персонажа в направлении движения
	if move_direction.length() > 0.1:
		var target_angle = atan2(move_direction.x, -move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 0.1)
	
	# Рывок
	if Input.is_action_just_pressed("dash") and can_dash():
		start_dash()
	
	# Атака (не работает если оглушен)
	if Input.is_action_just_pressed("attack") and current_weapon:
		if wound_system and wound_system.can_attack() and not is_stunned:
			if animator:
				animator.play_attack_animation()
			current_weapon.start_attack()
	
	# Блок
	if Input.is_action_pressed("block") and current_weapon:
		if not current_weapon.is_blocking and not is_stunned:
			current_weapon.start_block()
	elif Input.is_action_just_released("block") and current_weapon:
		if current_weapon.is_blocking:
			current_weapon.is_blocking = false
			current_weapon.block_ended.emit()
	
	# Смена оружия
	if Input.is_action_just_pressed("weapon_1"):
		equip_weapon(0)
	elif Input.is_action_just_pressed("weapon_2"):
		equip_weapon(1)
	elif Input.is_action_just_pressed("weapon_3"):
		equip_weapon(2)
	elif Input.is_action_just_pressed("weapon_4"):
		equip_weapon(3)
	
	# Выход на Escape
	if Input.is_action_just_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func handle_movement(delta: float):
	## Обработка движения
	if is_dashing:
		velocity = move_direction * DASH_SPEED
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false
	else:
		velocity = move_direction * SPEED
	
	# Поворот персонажа в направлении движения
	if move_direction.length() > 0.1:
		var target_rotation = atan2(move_direction.x, move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 10.0 * delta)

func start_dash():
	## Начинает рывок
	if stamina >= STAMINA_DASH_COST and dash_cooldown_timer <= 0.0:
		is_dashing = true
		dash_timer = DASH_DURATION
		dash_cooldown_timer = DASH_COOLDOWN
		stamina -= STAMINA_DASH_COST

func can_dash() -> bool:
	return stamina >= STAMINA_DASH_COST and dash_cooldown_timer <= 0.0 and not is_dashing

func create_default_weapons():
	## Создает стандартный набор оружия
	weapons.clear()
	
	var knife = Knife.new()
	knife.owner_character = self
	knife.attack_hit.connect(_on_weapon_hit)
	add_child(knife)
	weapons.append(knife)
	
	var axe = Axe.new()
	axe.owner_character = self
	axe.attack_hit.connect(_on_weapon_hit)
	add_child(axe)
	weapons.append(axe)
	
	var saw = Saw.new()
	saw.owner_character = self
	saw.attack_hit.connect(_on_weapon_hit)
	add_child(saw)
	weapons.append(saw)
	
	var brass_knuckles = BrassKnuckles.new()
	brass_knuckles.owner_character = self
	brass_knuckles.attack_hit.connect(_on_weapon_hit)
	add_child(brass_knuckles)
	weapons.append(brass_knuckles)
	
	# Скрываем все оружие кроме первого
	for i in range(weapons.size()):
		weapons[i].visible = (i == 0)

func equip_weapon(index: int):
	## Экипирует оружие по индексу
	if index < 0 or index >= weapons.size():
		return
	
	if current_weapon:
		current_weapon.visible = false
	
	current_weapon_index = index
	current_weapon = weapons[index]
	current_weapon.visible = true

func take_damage(hit_position: Vector3, damage: float, weapon_type: String):
	## Получает урон от оружия
	if is_dead():
		return
	
	# Проигрываем анимацию получения урона
	if animator:
		animator.play_hit_animation()
	
	# Применяем рану
	var wound = wound_system.apply_wound(hit_position, weapon_type, damage)
	if wound:
		# Создаем эффекты крови
		var direction = (hit_position - global_position).normalized()
		blood_system.create_blood_fountain(hit_position, direction, wound.severity)
		blood_system.create_blood_splatter(hit_position, Vector3.UP, wound.severity * 0.5)
		
		# Окрашиваем оружие и одежду кровью
		stain_with_blood(hit_position, wound.severity)
		
		# Звук удара
		play_hit_sound(weapon_type)
		
		# Синхронизация по сети
		if multiplayer.has_multiplayer_peer():
			rpc("sync_wound_applied", hit_position, weapon_type, damage)

func play_hit_sound(weapon_type: String):
	## Воспроизводит звук удара
	if not has_node("HitSound"):
		var audio_player = AudioStreamPlayer3D.new()
		audio_player.name = "HitSound"
		audio_player.max_distance = 20.0
		add_child(audio_player)
	
	var audio_player = $HitSound as AudioStreamPlayer3D
	if audio_player:
		# В реальной игре здесь были бы реальные звуковые файлы
		# Пока просто логируем
		print("Звук удара: ", weapon_type)
		# audio_player.stream = load("res://sounds/hit_" + weapon_type + ".ogg")
		# audio_player.play()

func play_animation(anim_name: String):
	## Воспроизводит анимацию
	if animation_player and animation_player.has_animation(anim_name):
		animation_player.play(anim_name)

func is_dead() -> bool:
	return wound_system and wound_system.is_dead

func is_blocking() -> bool:
	## Проверяет, блокирует ли игрок
	return current_weapon and current_weapon.is_blocking

func _on_death():
	## Обработка смерти
	# Активируем ragdoll
	if ragdoll:
		activate_ragdoll()
	
	# Создаем лужу крови
	blood_system.create_blood_splatter(global_position, Vector3.UP, 2.0)
	
	# Звук смерти
	play_death_sound()
	
	# Отключаем управление
	set_physics_process(false)

func activate_ragdoll():
	## Активирует ragdoll физику с конвульсиями
	if not mesh_instance:
		return
	
	# Отключаем CharacterBody3D физику
	set_physics_process(false)
	
	# Создаем RigidBody3D для ragdoll
	var rigid_body = RigidBody3D.new()
	rigid_body.position = global_position
	rigid_body.rotation = rotation
	
	# Копируем меш
	var ragdoll_mesh = mesh_instance.mesh.duplicate()
	var ragdoll_mesh_instance = MeshInstance3D.new()
	ragdoll_mesh_instance.mesh = ragdoll_mesh
	if mesh_instance.material_override:
		ragdoll_mesh_instance.material_override = mesh_instance.material_override
	rigid_body.add_child(ragdoll_mesh_instance)
	
	# Коллайдер
	var collision = CollisionShape3D.new()
	var capsule_shape = CapsuleShape3D.new()
	capsule_shape.height = 1.8
	capsule_shape.radius = 0.3
	collision.shape = capsule_shape
	rigid_body.add_child(collision)
	
	# Добавляем в сцену
	get_parent().add_child(rigid_body)
	
	# Конвульсии - случайные импульсы
	start_convulsions(rigid_body)
	
	# Скрываем оригинальную модель
	mesh_instance.visible = false

func start_convulsions(rigid_body: RigidBody3D):
	## Создает конвульсии при смерти
	var convulsion_count = 5
	var convulsion_duration = 2.0
	
	for i in range(convulsion_count):
		await get_tree().create_timer(convulsion_duration / convulsion_count).timeout
		if is_instance_valid(rigid_body):
			# Случайный импульс
			var impulse = Vector3(
				randf_range(-2.0, 2.0),
				randf_range(0.0, 1.0),
				randf_range(-2.0, 2.0)
			)
			rigid_body.apply_impulse(impulse)

func play_death_sound():
	## Воспроизводит звук смерти
	if not has_node("DeathSound"):
		var audio_player = AudioStreamPlayer3D.new()
		audio_player.name = "DeathSound"
		audio_player.max_distance = 30.0
		add_child(audio_player)
	
	var audio_player = $DeathSound as AudioStreamPlayer3D
	if audio_player:
		# В реальной игре здесь был бы реальный звуковой файл
		print("Звук смерти")
		# audio_player.stream = load("res://sounds/death.ogg")
		# audio_player.play()

func _on_part_destroyed(part: BodyPart.PartType):
	## Обработка уничтожения части тела
	print("Часть тела уничтожена: ", part)

func _on_weapon_hit(hit_position: Vector3, damage: float):
	## Обработка попадания оружия
	pass

func get_wound_system() -> WoundSystem:
	## Возвращает систему ранений (для BloodSystem)
	return wound_system

func play_pain_sound():
	## Воспроизводит звук боли/стона
	if not has_node("PainSound"):
		var audio_player = AudioStreamPlayer3D.new()
		audio_player.name = "PainSound"
		audio_player.max_distance = 15.0
		add_child(audio_player)
	
	var audio_player = $PainSound as AudioStreamPlayer3D
	if audio_player:
		# В реальной игре здесь был бы реальный звуковой файл
		print("Звук боли")
		# audio_player.stream = load("res://sounds/pain.ogg")
		# audio_player.play()

func stain_with_blood(hit_position: Vector3, severity: float):
	## Окрашивает оружие и одежду кровью
	# Окрашиваем оружие
	if current_weapon:
		stain_weapon(current_weapon, severity)
	
	# Окрашиваем одежду (модель персонажа)
	if mesh_instance and mesh_instance.material_override:
		var material = mesh_instance.material_override as StandardMaterial3D
		if material:
			# Добавляем красный оттенок к материалу
			var blood_tint = Color(0.1 * severity, 0.0, 0.0, 0.0)
			material.albedo_color = material.albedo_color.lerp(
				material.albedo_color + blood_tint,
				0.3 * severity
			)

func stain_weapon(weapon: Weapon, severity: float):
	## Окрашивает оружие кровью
	# В реальной игре здесь была бы система изменения текстуры оружия
	# Пока просто логируем
	print("Оружие окрашено кровью: ", weapon.get_weapon_name(), " (серьезность: ", severity, ")")

@rpc("any_peer", "reliable")
func sync_wound_applied(hit_pos: Vector3, wpn_type: String, dmg: float):
	## Синхронизирует применение раны по сети
	# Применяем рану на всех клиентах
	if not is_local:
		take_damage(hit_pos, dmg, wpn_type)

func apply_stun(duration: float):
	## Применяет оглушение
	is_stunned = true
	stun_timer = duration
	print("Игрок оглушен на ", duration, " секунд")

func setup_skeleton_bones():
	## Инициализирует кости скелета
	var skeleton = get_node_or_null("Skeleton3D")
	if not skeleton:
		print("Skeleton3D не найден!")
		return
	
	# Если кости уже созданы, не создавим их заново
	if skeleton.get_bone_count() > 0:
		return
	
	# Создаем кости
	var bone_names = ["Torso", "Head", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]
	for i in range(bone_names.size()):
		skeleton.add_bone(bone_names[i])
		skeleton.set_bone_parent(i, -1 if i == 0 else 0)
	
	# Правильные позиции костей (анатомически корректные)
	skeleton.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)))        # Torso - центр
	skeleton.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)))      # Head - на плечах
	skeleton.set_bone_rest(2, Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.1, 0)))  # LeftArm - левое плечо
	skeleton.set_bone_rest(3, Transform3D(Basis.IDENTITY, Vector3(0.25, 0.1, 0)))   # RightArm - правое плечо
	skeleton.set_bone_rest(4, Transform3D(Basis.IDENTITY, Vector3(-0.12, -0.65, 0))) # LeftLeg - левая нога
	skeleton.set_bone_rest(5, Transform3D(Basis.IDENTITY, Vector3(0.12, -0.65, 0))) # RightLeg - правая нога

func setup_skeleton_materials():
	## Настраивает материалы для костей скелета
	# Материал серого манекена
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.6, 0.6, 0.6)  # Серый цвет
	
	# Применяем материал ко всем костям
	var skeleton = get_node_or_null("Skeleton3D")
	if skeleton:
		for child in skeleton.get_children():
			if child is BoneAttachment3D:
				for mesh_child in child.get_children():
					if mesh_child is MeshInstance3D:
						mesh_child.material_override = material

# Сетевые функции
@rpc("any_peer", "unreliable")
func sync_position(pos: Vector3, rot: Vector3):
	if not is_network_master:
		global_position = pos
		rotation = rot

@rpc("any_peer", "unreliable")
func sync_wounds(wounds_data: Array):
	## Синхронизирует раны между клиентами
	if not wound_system:
		return
	
	# Обновляем раны (упрощенная версия - просто синхронизируем количество)
	# В полной версии здесь была бы более детальная синхронизация
	pass

@rpc("any_peer", "unreliable")
func sync_blood_loss(blood: float, consciousness_level: float):
	## Синхронизирует потерю крови и сознание
	if wound_system:
		wound_system.blood_loss = blood
		wound_system.consciousness = consciousness_level
