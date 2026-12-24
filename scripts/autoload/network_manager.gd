extends Node

signal status_changed(message: String)
signal room_state_changed(state: Dictionary)
signal room_joined
signal game_started(game_id: String)
signal session_ended
signal connection_failed(reason: String)

const GAME_PORT: int = 9010
const DISCOVERY_PORT: int = 9011
const MAX_CLIENTS: int = 4095
const DISCOVERY_INTERVAL: float = 0.8
const SEARCH_DURATION: float = 3.0
const CONNECTION_TIMEOUT: float = 12.0
const PROTOCOL_VERSION: int = 1

var room_code: String = ""
var selected_game: String = ""
var local_player_name: String = "بازیکن"
var players: Dictionary = {}
var is_host: bool = false
var is_searching: bool = false
var game_has_started: bool = false

var _udp_listener: PacketPeerUDP
var _udp_sender: PacketPeerUDP
var _advertise_elapsed: float = 0.0
var _search_elapsed: float = 0.0
var _pending_code: String = ""
var _found_address: String = ""
var _found_port: int = GAME_PORT
var _joined_once: bool = false
var _awaiting_connection: bool = false
var _connection_elapsed: float = 0.0


func _ready() -> void:
	randomize()
	_udp_listener = PacketPeerUDP.new()
	var listen_error: int = _udp_listener.bind(DISCOVERY_PORT, "*")
	if listen_error != OK:
		push_warning("MiniVerse: UDP discovery could not bind port %d (error %d)." % [DISCOVERY_PORT, listen_error])
	_udp_sender = PacketPeerUDP.new()
	_udp_sender.set_broadcast_enabled(true)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func _exit_tree() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	if _udp_listener != null:
		_udp_listener.close()
		_udp_listener = null
	if _udp_sender != null:
		_udp_sender.close()
		_udp_sender = null


func _process(delta: float) -> void:
	_poll_discovery()
	if _awaiting_connection:
		_connection_elapsed += delta
		if _connection_elapsed >= CONNECTION_TIMEOUT:
			_awaiting_connection = false
			if multiplayer.multiplayer_peer != null:
				multiplayer.multiplayer_peer.close()
				multiplayer.multiplayer_peer = null
			connection_failed.emit("زمان اتصال تمام شد. میزبان، IP و فایروال را بررسی کنید.")
	if is_host and not game_has_started and multiplayer.multiplayer_peer != null:
		_advertise_elapsed += delta
		if _advertise_elapsed >= DISCOVERY_INTERVAL:
			_advertise_elapsed = 0.0
			_broadcast_room()
	if is_searching:
		_search_elapsed += delta
		if _search_elapsed >= SEARCH_DURATION:
			is_searching = false
			if not _found_address.is_empty():
				_connect_to_address(_found_address, _found_port)
			else:
				connection_failed.emit("اتاق پیدا نشد. هر دو دستگاه باید روی یک شبکه Wi-Fi باشند؛ IP میزبان را نیز می‌توانید دستی وارد کنید.")


func host_room(game_id: String, player_name: String) -> bool:
	stop_session(false)
	selected_game = game_id
	game_has_started = false
	local_player_name = _clean_player_name(player_name)
	room_code = _generate_room_code()
	var peer := ENetMultiplayerPeer.new()
	var error: int = peer.create_server(GAME_PORT, MAX_CLIENTS)
	if error != OK:
		connection_failed.emit("ساخت اتاق ناموفق بود. ممکن است پورت %d در حال استفاده باشد." % GAME_PORT)
		return false
	multiplayer.multiplayer_peer = peer
	is_host = true
	players.clear()
	players[str(multiplayer.get_unique_id())] = local_player_name
	_advertise_elapsed = DISCOVERY_INTERVAL
	_emit_room_state()
	status_changed.emit("اتاق ساخته شد؛ منتظر ورود بازیکنان هستیم.")
	return true


func join_room(code: String, player_name: String, manual_ip: String = "") -> void:
	stop_session(false)
	local_player_name = _clean_player_name(player_name)
	_pending_code = code.strip_edges()
	_found_address = ""
	_found_port = GAME_PORT
	_joined_once = false
	if not _pending_code.is_valid_int() or _pending_code.length() != 6:
		connection_failed.emit("کد اتاق باید دقیقاً ۶ رقم باشد.")
		return
	if not manual_ip.strip_edges().is_empty():
		_connect_to_address(manual_ip.strip_edges(), GAME_PORT)
		return
	is_searching = true
	_search_elapsed = 0.0
	status_changed.emit("در حال جست‌وجوی اتاق در شبکه محلی…")


func _connect_to_address(address: String, port: int) -> void:
	var peer := ENetMultiplayerPeer.new()
	var error: int = peer.create_client(address, port)
	if error != OK:
		connection_failed.emit("اتصال آغاز نشد. آدرس IP و شبکه را بررسی کنید.")
		return
	multiplayer.multiplayer_peer = peer
	_awaiting_connection = true
	_connection_elapsed = 0.0
	status_changed.emit("اتاق پیدا شد؛ در حال اتصال…")


func _poll_discovery() -> void:
	if _udp_listener == null:
		return
	while _udp_listener.get_available_packet_count() > 0:
		var packet_text: String = _udp_listener.get_packet().get_string_from_utf8()
		var data: Variant = JSON.parse_string(packet_text)
		if typeof(data) != TYPE_DICTIONARY:
			continue
		if int(data.get("protocol", -1)) != PROTOCOL_VERSION:
			continue
		if str(data.get("kind", "")) != "miniverse_room":
			continue
		if is_searching and str(data.get("code", "")) == _pending_code:
			_found_address = _udp_listener.get_packet_ip()
			_found_port = int(data.get("port", GAME_PORT))


func _broadcast_room() -> void:
	if not is_host or room_code.is_empty():
		return
	var packet := {
		"kind": "miniverse_room",
		"protocol": PROTOCOL_VERSION,
		"code": room_code,
		"game": selected_game,
		"port": GAME_PORT,
		"players": players.size()
	}
	_udp_sender.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	_udp_sender.put_packet(JSON.stringify(packet).to_utf8_buffer())


func _on_connected_to_server() -> void:
	_awaiting_connection = false
	_connection_elapsed = 0.0
	status_changed.emit("اتصال برقرار شد؛ ورود به اتاق…")
	register_player.rpc_id(1, local_player_name, _pending_code)


func _on_connection_failed() -> void:
	_awaiting_connection = false
	_connection_elapsed = 0.0
	multiplayer.multiplayer_peer = null
	is_host = false
	connection_failed.emit("اتصال به میزبان ناموفق بود. کد، IP و فایروال دستگاه میزبان را بررسی کنید.")


func _on_server_disconnected() -> void:
	_awaiting_connection = false
	_connection_elapsed = 0.0
	is_host = false
	players.clear()
	room_state_changed.emit(players)
	session_ended.emit()
	status_changed.emit("ارتباط با میزبان قطع شد.")


func _on_peer_connected(_peer_id: int) -> void:
	# Do not publish room details until the joining peer proves it has the correct code.
	pass


func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host:
		return
	players.erase(str(peer_id))
	_emit_room_state()


@rpc("any_peer", "call_remote", "reliable")
func register_player(player_name: String, requested_code: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 1:
		return
	if game_has_started:
		reject_join.rpc_id(sender_id, "بازی شروع شده و ورود بازیکن جدید بسته است.")
		multiplayer.multiplayer_peer.disconnect_peer(sender_id)
		return
	if requested_code != room_code:
		reject_join.rpc_id(sender_id, "کد اتاق با میزبان مطابقت ندارد.")
		multiplayer.multiplayer_peer.disconnect_peer(sender_id)
		return
	players[str(sender_id)] = _clean_player_name(player_name)
	_emit_room_state()


@rpc("authority", "call_remote", "reliable")
func reject_join(reason: String) -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_host = false
	connection_failed.emit(reason)


func _emit_room_state() -> void:
	if is_host and multiplayer.multiplayer_peer != null:
		receive_room_state.rpc(players, room_code, selected_game)
	else:
		room_state_changed.emit(players.duplicate(true))


@rpc("authority", "call_local", "reliable")
func receive_room_state(state: Dictionary, received_code: String, received_game: String) -> void:
	players = state.duplicate(true)
	room_code = received_code
	selected_game = received_game
	room_state_changed.emit(players.duplicate(true))
	if not is_host and not _joined_once:
		_joined_once = true
		room_joined.emit()


func start_game() -> bool:
	if not is_host or multiplayer.multiplayer_peer == null or game_has_started:
		return false
	game_has_started = true
	begin_game.rpc(selected_game)
	return true


@rpc("authority", "call_local", "reliable")
func begin_game(game_id: String) -> void:
	game_started.emit(game_id)


func stop_session(emit_end: bool = true) -> void:
	is_searching = false
	_awaiting_connection = false
	_connection_elapsed = 0.0
	_advertise_elapsed = 0.0
	_pending_code = ""
	_found_address = ""
	_joined_once = false
	is_host = false
	game_has_started = false
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	players.clear()
	room_code = ""
	selected_game = ""
	room_state_changed.emit(players)
	if emit_end:
		session_ended.emit()


func get_local_ip_addresses() -> PackedStringArray:
	var result := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.contains(".") and not address.begins_with("127.") and not address.begins_with("169.254."):
			result.append(address)
	return result


func _generate_room_code() -> String:
	return "%06d" % randi_range(100000, 999999)


func _clean_player_name(value: String) -> String:
	var cleaned := value.strip_edges()
	if cleaned.is_empty():
		return "بازیکن"
	return cleaned.substr(0, 18)
