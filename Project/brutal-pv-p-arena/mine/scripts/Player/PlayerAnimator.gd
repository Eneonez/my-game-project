extends Node
class_name PlayerAnimator

## Система анимаций для персонажа

@onready var animation_player: AnimationPlayer = get_parent().animation_player
@onready var player: Player = get_parent()

var current_animation: String = "idle"
var is_playing_animation: bool = false

func _ready():
	if not animation_player:
		animation_player = get_parent().get_node_or_null("AnimationPlayer")
		if not animation_player:
			print("AnimationPlayer не найден!")
			return
	
	# Создаем все анимации
	create_animations()

func _process(_delta):
	# Обновляем текущую анимацию в зависимости от состояния
	update_animation()

func create_animations():
	## Создает все необходимые анимации
	
	# Проверяем, есть ли уже анимации
	if animation_player.get_animation_list().size() > 0:
		return  # Анимации уже есть
	
	# Создаем AnimationLibrary если её нет
	var lib = AnimationLibrary.new()
	
	# IDLE анимация (стояние на месте)
	var idle_anim = Animation.new()
	idle_anim.length = 2.0
	add_idle_frames(idle_anim)
	lib.add_animation("idle", idle_anim)
	
	# WALK анимация (ходьба)
	var walk_anim = Animation.new()
	walk_anim.length = 0.8
	add_walk_frames(walk_anim)
	lib.add_animation("walk", walk_anim)
	
	# RUN анимация (бег)
	var run_anim = Animation.new()
	run_anim.length = 0.5
	add_run_frames(run_anim)
	lib.add_animation("run", run_anim)
	
	# DASH анимация (рывок)
	var dash_anim = Animation.new()
	dash_anim.length = 0.3
	add_dash_frames(dash_anim)
	lib.add_animation("dash", dash_anim)
	
	# ATTACK анимация (атака мечом/ножом)
	var attack_anim = Animation.new()
	attack_anim.length = 0.6
	add_attack_frames(attack_anim)
	lib.add_animation("attack", attack_anim)
	
	# BLOCK анимация (защита)
	var block_anim = Animation.new()
	block_anim.length = 0.4
	add_block_frames(block_anim)
	lib.add_animation("block", block_anim)
	
	# HIT анимация (получение урона)
	var hit_anim = Animation.new()
	hit_anim.length = 0.3
	add_hit_frames(hit_anim)
	lib.add_animation("hit", hit_anim)
	
	# DEATH анимация (смерть)
	var death_anim = Animation.new()
	death_anim.length = 1.0
	add_death_frames(death_anim)
	lib.add_animation("death", death_anim)
	
	# Добавляем библиотеку в AnimationPlayer
	animation_player.add_animation_library("", lib)

func add_idle_frames(anim: Animation):
	## Спокойное стояние - небольшое покачивание
	var track = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(track, "Skeleton3D/BoneAttachment3D2/Head:position")
	
	# Легкое покачивание головы
	anim.track_insert_key(track, 0.0, Vector3(0, 0, 0))
	anim.track_insert_key(track, 1.0, Vector3(0.05, 0, 0))
	anim.track_insert_key(track, 2.0, Vector3(0, 0, 0))

func add_walk_frames(anim: Animation):
	## Ходьба - движение ног и тела
	var body_track = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(body_track, "Skeleton3D/BoneAttachment3D/Torso:position")
	
	# Волнообразное движение тела
	anim.track_insert_key(body_track, 0.0, Vector3(0, -0.05, 0))
	anim.track_insert_key(body_track, 0.2, Vector3(0, 0, 0))
	anim.track_insert_key(body_track, 0.4, Vector3(0, -0.05, 0))
	anim.track_insert_key(body_track, 0.6, Vector3(0, 0, 0))
	anim.track_insert_key(body_track, 0.8, Vector3(0, -0.05, 0))
	
	# Анимация левой ноги
	var left_leg_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(left_leg_track, "Skeleton3D/BoneAttachment3D4/LeftLeg:rotation")
	anim.track_insert_key(left_leg_track, 0.0, Quaternion.from_euler(Vector3(0.3, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.2, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.4, Quaternion.from_euler(Vector3(-0.3, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.6, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.8, Quaternion.from_euler(Vector3(0.3, 0, 0)))
	
	# Анимация правой ноги (противоположно)
	var right_leg_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(right_leg_track, "Skeleton3D/BoneAttachment3D5/RightLeg:rotation")
	anim.track_insert_key(right_leg_track, 0.0, Quaternion.from_euler(Vector3(-0.3, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.2, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.4, Quaternion.from_euler(Vector3(0.3, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.6, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.8, Quaternion.from_euler(Vector3(-0.3, 0, 0)))

func add_run_frames(anim: Animation):
	## Бег - более быстрые движения
	var body_track = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(body_track, "Skeleton3D/BoneAttachment3D/Torso:position")
	
	# Более интенсивное движение
	anim.track_insert_key(body_track, 0.0, Vector3(0, -0.1, 0))
	anim.track_insert_key(body_track, 0.125, Vector3(0, 0.05, 0))
	anim.track_insert_key(body_track, 0.25, Vector3(0, -0.1, 0))
	anim.track_insert_key(body_track, 0.375, Vector3(0, 0.05, 0))
	anim.track_insert_key(body_track, 0.5, Vector3(0, -0.1, 0))
	
	# Быстрое движение ног
	var left_leg_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(left_leg_track, "Skeleton3D/BoneAttachment3D4/LeftLeg:rotation")
	anim.track_insert_key(left_leg_track, 0.0, Quaternion.from_euler(Vector3(0.6, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.125, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.25, Quaternion.from_euler(Vector3(-0.6, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.375, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(left_leg_track, 0.5, Quaternion.from_euler(Vector3(0.6, 0, 0)))
	
	# Анимация правой ноги
	var right_leg_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(right_leg_track, "Skeleton3D/BoneAttachment3D5/RightLeg:rotation")
	anim.track_insert_key(right_leg_track, 0.0, Quaternion.from_euler(Vector3(-0.6, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.125, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.25, Quaternion.from_euler(Vector3(0.6, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.375, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.5, Quaternion.from_euler(Vector3(-0.6, 0, 0)))
	
	# Анимация правой ноги
	var right_leg_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(right_leg_track, "Skeleton3D/BoneAttachment3D6/RightLeg:rotation")
	anim.track_insert_key(right_leg_track, 0.0, Quaternion.from_euler(Vector3(-0.6, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.125, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.25, Quaternion.from_euler(Vector3(0.6, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.375, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(right_leg_track, 0.5, Quaternion.from_euler(Vector3(-0.6, 0, 0)))

func add_dash_frames(anim: Animation):
	## Рывок - резкое ускорение вперед с наклоном
	var body_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(body_track, "Skeleton3D/BoneAttachment3D/Torso:rotation")
	
	# Небольшой наклон вперед
	anim.track_insert_key(body_track, 0.0, Quaternion.from_euler(Vector3(0.2, 0, 0)))
	anim.track_insert_key(body_track, 0.3, Quaternion.from_euler(Vector3(0, 0, 0)))

func add_attack_frames(anim: Animation):
	## Атака - размах оружия
	var right_arm_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(right_arm_track, "Skeleton3D/BoneAttachment3D3/RightArm:rotation")
	
	# Замах назад
	anim.track_insert_key(right_arm_track, 0.0, Quaternion.from_euler(Vector3(0, 0, 0.3)))
	# Размах вперед
	anim.track_insert_key(right_arm_track, 0.2, Quaternion.from_euler(Vector3(-0.5, 0, -0.5)))
	# Возврат
	anim.track_insert_key(right_arm_track, 0.4, Quaternion.from_euler(Vector3(0.2, 0, 0.1)))
	anim.track_insert_key(right_arm_track, 0.6, Quaternion.from_euler(Vector3(0, 0, 0)))
	
	# Поворот тела при атаке
	var body_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(body_track, "Skeleton3D/BoneAttachment3D/Torso:rotation")
	anim.track_insert_key(body_track, 0.0, Quaternion.from_euler(Vector3(0, 0.1, 0)))
	anim.track_insert_key(body_track, 0.2, Quaternion.from_euler(Vector3(0, -0.2, 0)))
	anim.track_insert_key(body_track, 0.4, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(body_track, 0.6, Quaternion.from_euler(Vector3(0, 0, 0)))

func add_block_frames(anim: Animation):
	## Защита - поза защиты
	var right_arm_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(right_arm_track, "Skeleton3D/BoneAttachment3D3/RightArm:rotation")
	
	# Поднятие руки вверх для защиты
	anim.track_insert_key(right_arm_track, 0.0, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(right_arm_track, 0.2, Quaternion.from_euler(Vector3(-0.8, 0, 0.3)))
	anim.track_insert_key(right_arm_track, 0.4, Quaternion.from_euler(Vector3(-0.8, 0, 0.3)))

func add_hit_frames(anim: Animation):
	## Получение урона - отброс назад
	var body_track = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(body_track, "MeshInstance3D:position")
	
	# Отброс назад
	anim.track_insert_key(body_track, 0.0, Vector3(0, 0, 0))
	anim.track_insert_key(body_track, 0.1, Vector3(0, 0, -0.3))
	anim.track_insert_key(body_track, 0.3, Vector3(0, 0, 0))

func add_death_frames(anim: Animation):
	## Смерть - падение
	var body_track = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(body_track, "Skeleton3D/BoneAttachment3D/Torso:rotation")
	
	# Падение набок
	anim.track_insert_key(body_track, 0.0, Quaternion.from_euler(Vector3(0, 0, 0)))
	anim.track_insert_key(body_track, 0.5, Quaternion.from_euler(Vector3(1.5, 0, 0.2)))
	anim.track_insert_key(body_track, 1.0, Quaternion.from_euler(Vector3(1.5, 0, 0.2)))

func update_animation():
	## Обновляет текущую анимацию на основе состояния
	
	if player.is_dead():
		play_animation("death")
		return
	
	if player.is_dashing:
		play_animation("dash")
		return
	
	var move_speed = player.move_direction.length()
	
	if move_speed < 0.1:
		# Стояние
		play_animation("idle")
	elif move_speed < 0.5:
		# Ходьба
		play_animation("walk")
	else:
		# Бег
		play_animation("run")

func play_animation(anim_name: String):
	## Проигрывает анимацию
	if not animation_player:
		animation_player = get_parent().get_node_or_null("AnimationPlayer")
		if not animation_player:
			return
	
	if current_animation != anim_name:
		current_animation = anim_name
		
		if animation_player.has_animation(anim_name):
			animation_player.play(anim_name)
		else:
			print("Анимация не найдена: ", anim_name)

func play_attack_animation():
	## Проигрывает анимацию атаки
	animation_player.play("attack")

func play_block_animation():
	## Проигрывает анимацию защиты
	animation_player.play("block")

func play_hit_animation():
	## Проигрывает анимацию получения урона
	animation_player.play("hit")
