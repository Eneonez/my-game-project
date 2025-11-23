extends Node
class_name GameManager

## Менеджер игры

signal round_started
signal round_ended(winner_id: int)
signal game_over

@export var round_time: float = 300.0  # 5 минут
@export var max_rounds: int = 3

var current_round: int = 0
var players: Array[Player] = []
var alive_players: Array[Player] = []
var round_timer: float = 0.0
var is_round_active: bool = false
var single_player_mode: bool = false
var bot: Node = null

func _ready():
	# Проверяем режим игры из метаданных дерева сцены
	if get_tree().has_meta("single_player_mode"):
		single_player_mode = get_tree().get_meta("single_player_mode")
		get_tree().remove_meta("single_player_mode")
	
	# Находим всех игроков
	call_deferred("find_players")
	
	# Если одиночный режим, создаем бота
	if single_player_mode:
		call_deferred("create_bot")
	
	# Запускаем раунд через задержку для инициализации
	await get_tree().create_timer(2.0).timeout
	print("GameManager: Инициализация завершена, начинаю раунд")
	start_round()

func _process(delta):
	if is_round_active:
		round_timer -= delta
		if round_timer <= 0.0:
			end_round_timeout()
		
		check_round_end()
	
	# Отладка: выводим статус игроков в лог каждые 10 сек
	if is_round_active and fmod(round_timer, 10.0) < delta:
		print("GameManager: Раунд ", current_round, " - осталось времени: ", round_timer, "с")

func find_players():
	## Находит всех игроков в сцене
	players.clear()
	var player_nodes = get_tree().get_nodes_in_group("players")
	print("GameManager: Найдено игроков в группе: ", player_nodes.size())
	for node in player_nodes:
		if node is Player:
			players.append(node)
			print("GameManager: Добавлен игрок: ", node.player_id)
			if node.wound_system:
				if not node.wound_system.death_occurred.is_connected(_on_player_death):
					node.wound_system.death_occurred.connect(_on_player_death.bind(node))

func start_round():
	## Начинает раунд
	current_round += 1
	is_round_active = true
	round_timer = round_time
	
	# Сбрасываем состояние игроков
	for player in players:
		if player.wound_system:
			player.wound_system.is_dead = false
			player.wound_system.blood_loss = 0.0
			player.wound_system.consciousness = 1.0
			player.wound_system.wounds.clear()
			player.wound_system.destroyed_parts.clear()
	
	alive_players = players.duplicate()
	round_started.emit()
	print("Раунд ", current_round, " начат!")

func check_round_end():
	## Проверяет условия окончания раунда
	alive_players.clear()
	for player in players:
		if not player.is_dead():
			alive_players.append(player)
	
	# Если остался один игрок - он победил
	if alive_players.size() == 1:
		end_round(alive_players[0].player_id)
	elif alive_players.size() == 0:
		# Ничья
		end_round(-1)

func end_round(winner_id: int):
	## Заканчивает раунд
	is_round_active = false
	round_ended.emit(winner_id)
	
	if winner_id >= 0:
		print("Раунд окончен! Победитель: Игрок ", winner_id)
	else:
		print("Раунд окончен! Ничья")
	
	# Проверяем, нужно ли начинать следующий раунд
	if current_round < max_rounds:
		await get_tree().create_timer(5.0).timeout
		start_round()
	else:
		game_over.emit()

func end_round_timeout():
	## Заканчивает раунд по таймауту
	# Победитель - игрок с наименьшей потерей крови
	var winner: Player = null
	var min_blood_loss = INF
	
	for player in players:
		if not player.is_dead():
			var blood_loss = player.wound_system.get_blood_loss_percentage()
			if blood_loss < min_blood_loss:
				min_blood_loss = blood_loss
				winner = player
	
	if winner:
		end_round(winner.player_id)
	else:
		end_round(-1)

func _on_player_death(player: Player):
	## Обработка смерти игрока
	check_round_end()

func create_bot():
	## Создает бота для одиночного режима
	var bot_script = load("res://scripts/Player/Bot.gd")
	if bot_script:
		var players_node = get_node_or_null("Players")
		if players_node:
			var player2 = players_node.get_node_or_null("Player2")
			if player2:
				player2.set_script(bot_script)
				bot = player2
				print("Бот создан для одиночного режима")
