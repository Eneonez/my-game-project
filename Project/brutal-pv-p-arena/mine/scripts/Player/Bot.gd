extends Player

## Бот для одиночного режима

var target: Player = null
var attack_cooldown: float = 0.0
var move_timer: float = 0.0
var attack_range: float = 2.0
var detection_range: float = 15.0

func _ready():
	super._ready()
	# Бот не является локальным игроком
	is_local = false
	player_name = "Bot"
	
	# Находим цель (игрока)
	call_deferred("find_target")

func _physics_process(delta):
	if is_dead():
		return
	
	# Обновляем таймеры
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	
	if move_timer > 0.0:
		move_timer -= delta
	
	# Находим цель если её нет
	if not target or not is_instance_valid(target) or target.is_dead():
		find_target()
	
	# Если есть цель, действуем
	if target and is_instance_valid(target) and not target.is_dead():
		handle_bot_behavior(delta)
	else:
		# Нет цели - просто стоим
		velocity = Vector3.ZERO
		move_and_slide()

func find_target():
	## Находит ближайшего игрока как цель
	var min_distance = INF
	var closest_player: Player = null
	
	var player_nodes = get_tree().get_nodes_in_group("players")
	for node in player_nodes:
		if node is Player and node != self and not node.is_dead():
			var distance = global_position.distance_to(node.global_position)
			if distance < min_distance and distance < detection_range:
				min_distance = distance
				closest_player = node
	
	target = closest_player

func handle_bot_behavior(delta: float):
	## Обрабатывает поведение бота
	if not target:
		return
	
	var distance_to_target = global_position.distance_to(target.global_position)
	
	# Если близко - атакуем
	if distance_to_target <= attack_range:
		if attack_cooldown <= 0.0 and current_weapon:
			if wound_system and wound_system.can_attack() and not is_stunned:
				current_weapon.start_attack()
				attack_cooldown = 1.5  # Кулдаун между атаками
		else:
			# Стоим на месте при атаке
			velocity = Vector3.ZERO
	# Если далеко - движемся к цели
	elif distance_to_target > attack_range:
		move_towards_target(delta)
	
	# Поворачиваемся к цели
	look_at_target()

func move_towards_target(delta: float):
	## Движется к цели
	if not target or not wound_system or not wound_system.can_move() or is_stunned:
		velocity = Vector3.ZERO
		return
	
	var direction = (target.global_position - global_position).normalized()
	direction.y = 0  # Не двигаемся по Y
	
	move_direction = direction
	
	# Иногда используем рывок
	if can_dash() and randf() < 0.1:  # 10% шанс использовать рывок
		start_dash()
	
	# Обычное движение
	if is_dashing:
		velocity = move_direction * DASH_SPEED
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false
	else:
		velocity = move_direction * SPEED
	
	# Поворот в направлении движения
	if move_direction.length() > 0.1:
		var target_rotation = atan2(move_direction.x, move_direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 10.0 * delta)
	
	move_and_slide()
	
	# Обновляем выносливость
	if not is_dashing:
		stamina = min(stamina + STAMINA_REGEN * delta, STAMINA_MAX)

func look_at_target():
	## Поворачивается лицом к цели
	if not target:
		return
	
	var direction = (target.global_position - global_position).normalized()
	direction.y = 0
	
	if direction.length() > 0.1:
		var target_rotation = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 5.0)

func _on_weapon_hit(hit_position: Vector3, damage: float):
	## Обработка попадания оружия бота
	# Бот не обрабатывает попадания сам, это делает Player
	pass
