extends Node

## Менеджер сетевого взаимодействия (P2P LAN)

signal player_connected(player_id: int)
signal player_disconnected(player_id: int)
signal connection_failed
signal connection_succeeded

const PORT = 7777
const MAX_PLAYERS = 2

var players: Dictionary = {}
var is_host: bool = false
var peer: ENetMultiplayerPeer = null

func _ready():
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func start_host() -> bool:
	## Запускает сервер (хост)
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_PLAYERS)
	if error != OK:
		print("Ошибка создания сервера: ", error)
		connection_failed.emit()
		return false
	
	multiplayer.multiplayer_peer = peer
	is_host = true
	print("Сервер запущен на порту ", PORT)
	connection_succeeded.emit()
	
	# Добавляем хост как игрока
	add_player(1, "Host")
	
	return true

func start_client(address: String = "127.0.0.1") -> bool:
	## Подключается к серверу
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, PORT)
	if error != OK:
		print("Ошибка подключения: ", error)
		connection_failed.emit()
		return false
	
	multiplayer.multiplayer_peer = peer
	is_host = false
	print("Подключение к ", address, ":", PORT)
	
	return true

func disconnect_from_server():
	## Отключается от сервера
	if peer:
		peer.close()
		peer = null
	players.clear()
	is_host = false

func _on_peer_connected(player_id: int):
	## Обработка подключения игрока
	print("Игрок подключен: ", player_id)
	player_connected.emit(player_id)
	
	# Синхронизируем существующих игроков
	if is_host:
		rpc_id(player_id, "sync_existing_players", players)

func _on_peer_disconnected(player_id: int):
	## Обработка отключения игрока
	print("Игрок отключен: ", player_id)
	players.erase(player_id)
	player_disconnected.emit(player_id)

func _on_connected_to_server():
	## Обработка успешного подключения к серверу
	print("Подключено к серверу")
	connection_succeeded.emit()
	add_player(multiplayer.get_unique_id(), "Client")

func _on_connection_failed():
	## Обработка неудачного подключения
	print("Не удалось подключиться")
	connection_failed.emit()

func _on_server_disconnected():
	## Обработка отключения сервера
	print("Сервер отключен")
	players.clear()
	is_host = false

func add_player(player_id: int, player_name: String):
	## Добавляет игрока в список
	players[player_id] = {
		"id": player_id,
		"name": player_name,
		"connected": true
	}

@rpc("any_peer", "reliable")
func sync_existing_players(existing_players: Dictionary):
	## Синхронизирует существующих игроков
	players = existing_players

func get_player_count() -> int:
	return players.size()

func is_network_connected() -> bool:
	## Проверяет, установлено ли сетевое подключение
	return peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
