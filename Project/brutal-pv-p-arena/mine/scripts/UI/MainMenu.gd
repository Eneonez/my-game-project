extends Control
class_name MainMenu

## Главное меню игры

var single_player_button: Button
var host_button: Button
var join_button: Button
var address_input: LineEdit
var status_label: Label
var network_manager: NetworkManager

func _ready():
	# NetworkManager должен быть в автозагрузке
	network_manager = NetworkManager
	
	# Получаем узлы безопасным способом
	single_player_button = get_node_or_null("VBoxContainer/SinglePlayerButton")
	host_button = get_node_or_null("VBoxContainer/HostButton")
	join_button = get_node_or_null("VBoxContainer/JoinButton")
	address_input = get_node_or_null("VBoxContainer/AddressInput")
	status_label = get_node_or_null("VBoxContainer/StatusLabel")
	
	# Подключаем кнопки
	if single_player_button:
		single_player_button.pressed.connect(_on_single_player_pressed)
	if host_button:
		host_button.pressed.connect(_on_host_pressed)
	if join_button:
		join_button.pressed.connect(_on_join_pressed)
	
	network_manager.connection_succeeded.connect(_on_connection_succeeded)
	network_manager.connection_failed.connect(_on_connection_failed)
	network_manager.player_connected.connect(_on_player_connected)
	
	if address_input:
		address_input.text = "127.0.0.1"
	if status_label:
		status_label.text = "Выберите действие"

func _on_single_player_pressed():
	status_label.text = "Загрузка одиночной игры..."
	await get_tree().create_timer(0.5).timeout
	load_game_scene(true)  # true = одиночный режим

func _on_host_pressed():
	status_label.text = "Запуск сервера..."
	if network_manager.start_host():
		status_label.text = "Ожидание игрока..."
	else:
		status_label.text = "Ошибка запуска сервера"

func _on_join_pressed():
	var address = address_input.text
	if address.is_empty():
		address = "127.0.0.1"
	
	status_label.text = "Подключение к " + address + "..."
	if network_manager.start_client(address):
		status_label.text = "Подключение..."
	else:
		status_label.text = "Ошибка подключения"

func _on_connection_succeeded():
	status_label.text = "Подключено! Загрузка игры..."
	await get_tree().create_timer(1.0).timeout
	load_game_scene(false)  # false = сетевой режим

func _on_connection_failed():
	status_label.text = "Ошибка подключения"

func _on_player_connected(_player_id: int):
	if network_manager.is_host:
		status_label.text = "Игрок подключен! Загрузка игры..."
		await get_tree().create_timer(1.0).timeout
		load_game_scene(false)  # false = сетевой режим

func load_game_scene(single_player: bool = false):
	## Загружает сцену игры
	# Сохраняем режим игры в метаданных дерева сцены
	get_tree().set_meta("single_player_mode", single_player)
	
	# Загружаем сцену напрямую
	var error = get_tree().change_scene_to_file("res://scenes/Game.tscn")
	if error != OK:
		if status_label:
			status_label.text = "Ошибка загрузки сцены игры: " + str(error)
		print("Ошибка загрузки сцены Game.tscn: ", error)
