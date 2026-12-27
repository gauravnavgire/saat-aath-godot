extends Node

signal lobby_status_changed(text: String)
signal player_joined(peer_id: int)
signal player_left(peer_id: int)
signal connection_failed_msg(reason: String)
signal match_ready()

const DEFAULT_PORT := 8910

var is_multiplayer: bool = false
var is_host: bool = false
var room_password: String = ""
var remote_peer_id: int = 0

var _signals_connected: bool = false
var _authenticated: bool = false

func _ready() -> void:
	_ensure_multiplayer_signals()

func _ensure_multiplayer_signals() -> void:
	if _signals_connected:
		return
	_signals_connected = true
	var mp := get_tree().get_multiplayer()
	mp.peer_connected.connect(_on_peer_connected)
	mp.peer_disconnected.connect(_on_peer_disconnected)
	mp.connected_to_server.connect(_on_connected_to_server)
	mp.connection_failed.connect(_on_connection_failed)
	mp.server_disconnected.connect(_on_server_disconnected)

func host_game(port: int, password: String) -> Error:
	leave_game()
	if OS.has_feature("web"):
		connection_failed_msg.emit("Browser tabs cannot listen as a server. Run the Desktop build to host, or join an existing host!")
		return ERR_UNAVAILABLE

	room_password = password.strip_edges()
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_server(port)
	if err != OK:
		connection_failed_msg.emit("Could not start server on port %d (error %d)." % [port, err])
		return err

	get_tree().get_multiplayer().multiplayer_peer = peer
	is_multiplayer = true
	is_host = true
	_authenticated = true
	remote_peer_id = 0
	lobby_status_changed.emit("Server listening on port %d. Waiting for 2nd player to join..." % port)
	return OK

func join_game(link_or_address: String, password: String) -> Error:
	leave_game()
	var ws_url := parse_join_link(link_or_address)
	if ws_url.is_empty():
		connection_failed_msg.emit("Please enter a valid host link or address (e.g. wss://... or 127.0.0.1:8910).")
		return ERR_INVALID_PARAMETER

	room_password = password.strip_edges()
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_client(ws_url)
	if err != OK:
		connection_failed_msg.emit("Could not connect to %s (error %d)." % [ws_url, err])
		return err

	get_tree().get_multiplayer().multiplayer_peer = peer
	is_multiplayer = true
	is_host = false
	_authenticated = false
	remote_peer_id = 1
	lobby_status_changed.emit("Connecting to %s..." % ws_url)
	return OK

func leave_game() -> void:
	var mp := get_tree().get_multiplayer()
	if mp.multiplayer_peer != null:
		mp.multiplayer_peer.close()
		mp.multiplayer_peer = null
	is_multiplayer = false
	is_host = false
	_authenticated = false
	remote_peer_id = 0

## Parses an invite URL, ws:// / wss:// URL, or host:port into a WebSocket URL.
static func parse_join_link(raw: String) -> String:
	var s := raw.strip_edges()
	if s.is_empty():
		return ""

	# Extract ?join=... or &join=... from web/custom invite links
	var join_idx := s.find("join=")
	if join_idx != -1:
		var after := s.substr(join_idx + 5)
		var amp := after.find("&")
		if amp != -1:
			after = after.substr(0, amp)
		s = after.uri_decode().strip_edges()

	if s.begins_with("ws://") or s.begins_with("wss://"):
		return s

	if s.begins_with("https://"):
		return "wss://" + s.substr(8)
	if s.begins_with("http://"):
		return "ws://" + s.substr(7)

	# Plain host or host:port
	if ":" in s:
		return "ws://" + s
	return "ws://%s:%d" % [s, DEFAULT_PORT]

static func build_invite_link(host_or_tunnel: String, port: int) -> String:
	var h := host_or_tunnel.strip_edges()
	if h.is_empty():
		h = "YOUR_PUBLIC_IP_OR_TUNNEL"
	if h.begins_with("ws://") or h.begins_with("wss://"):
		return h
	if ":" in h:
		return "ws://" + h
	return "ws://%s:%d" % [h, port]

static func get_url_join_param() -> String:
	if not OS.has_feature("web"):
		return ""
	var search := str(JavaScriptBridge.eval("window.location.search || ''"))
	if "join=" in search:
		return parse_join_link(search)
	return ""

# --- Peer Connection & Password Auth RPCs ---

func _on_peer_connected(id: int) -> void:
	if is_host:
		lobby_status_changed.emit("Player %d connecting, verifying password..." % id)

func _on_peer_disconnected(id: int) -> void:
	if id == remote_peer_id and _authenticated:
		remote_peer_id = 0
		player_left.emit(id)

func _on_connected_to_server() -> void:
	if not is_host:
		lobby_status_changed.emit("Verifying room password...")
		_rpc_authenticate.rpc_id(1, room_password)

func _on_connection_failed() -> void:
	if not is_host:
		connection_failed_msg.emit("Could not reach host. Check the link/address.")
		leave_game()

func _on_server_disconnected() -> void:
	if not is_host:
		var was_auth := _authenticated
		remote_peer_id = 0
		_authenticated = false
		if was_auth:
			player_left.emit(1)
		else:
			connection_failed_msg.emit("Disconnected from host.")
			leave_game()

@rpc("any_peer", "reliable")
func _rpc_authenticate(provided_password: String) -> void:
	if not is_host:
		return
	var sender_id := get_tree().get_multiplayer().get_remote_sender_id()
	if remote_peer_id != 0 and remote_peer_id != sender_id:
		_rpc_auth_rejected.rpc_id(sender_id, "Room is already full (2/2 players).")
		_disconnect_soon(sender_id)
		return
	if provided_password != room_password:
		lobby_status_changed.emit("Rejected player %d: wrong password." % sender_id)
		_rpc_auth_rejected.rpc_id(sender_id, "Incorrect room password.")
		_disconnect_soon(sender_id)
		return

	remote_peer_id = sender_id
	_rpc_auth_accepted.rpc_id(sender_id)
	lobby_status_changed.emit("Player joined! Starting match...")
	player_joined.emit(sender_id)
	match_ready.emit()

@rpc("authority", "reliable")
func _rpc_auth_accepted() -> void:
	if is_host:
		return
	_authenticated = true
	remote_peer_id = 1
	lobby_status_changed.emit("Connected! Starting match...")
	match_ready.emit()

@rpc("authority", "reliable")
func _rpc_auth_rejected(reason: String) -> void:
	if is_host:
		return
	connection_failed_msg.emit(reason)
	leave_game()

func _disconnect_soon(peer_id: int) -> void:
	await get_tree().create_timer(0.15).timeout
	var mp := get_tree().get_multiplayer()
	if mp.multiplayer_peer != null and mp.get_peers().has(peer_id):
		mp.multiplayer_peer.disconnect_peer(peer_id)
