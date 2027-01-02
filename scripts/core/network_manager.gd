extends Node

signal lobby_status_changed(text: String)
signal relay_room_created(room_code: String, invite_link: String)
signal player_joined(peer_id: int)
signal player_left(peer_id: int)
signal connection_failed_msg(reason: String)
signal match_ready()

const DEFAULT_PORT := 8910
const DEFAULT_RELAY_URL := "wss://saat-aath-relay.onrender.com"
const RelayPeer := preload("res://scripts/core/relay_multiplayer_peer.gd")

var is_multiplayer: bool = false
var is_host: bool = false
var is_relay_mode: bool = false
var room_password: String = ""
var room_code: String = ""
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

## Hosts a 2-player room through the WebSocket Relay (works in Web/itch.io & Desktop).
func host_via_relay(relay_url: String, password: String, requested_code: String = "") -> Error:
	leave_game()
	var url := normalize_ws_url(relay_url)
	if url.is_empty():
		connection_failed_msg.emit("Please enter a valid Relay URL (e.g. wss://... or ws://localhost:8910).")
		return ERR_INVALID_PARAMETER

	room_password = password.strip_edges()
	var peer := RelayPeer.new()
	peer.relay_room_created.connect(func(code: String) -> void:
		room_code = code
		var link := build_relay_invite_link(url, code)
		relay_room_created.emit(code, link)
		lobby_status_changed.emit("Room %s ready! Share the Room Code / Link & Password." % code)
	)
	peer.relay_error.connect(func(reason: String) -> void:
		connection_failed_msg.emit(reason)
		leave_game()
	)

	var err := peer.connect_as_host(url, room_password, requested_code)
	if err != OK:
		connection_failed_msg.emit("Could not connect to relay %s (error %d)." % [url, err])
		return err

	get_tree().get_multiplayer().multiplayer_peer = peer
	is_multiplayer = true
	is_host = true
	is_relay_mode = true
	_authenticated = true
	remote_peer_id = 0
	lobby_status_changed.emit("Connecting to relay %s..." % url)
	return OK

## Joins a 2-player room through the WebSocket Relay (works in Web/itch.io & Desktop).
func join_via_relay(relay_url: String, code_or_link: String, password: String) -> Error:
	leave_game()
	var parsed := parse_relay_join_input(relay_url, code_or_link)
	var url := str(parsed.get("relay_url", ""))
	var code := str(parsed.get("room_code", ""))
	if url.is_empty() or code.is_empty():
		connection_failed_msg.emit("Enter a valid Room Code (or Invite Link) and Relay URL.")
		return ERR_INVALID_PARAMETER

	room_password = password.strip_edges()
	room_code = code
	var peer := RelayPeer.new()
	peer.relay_joined.connect(func(_c: String) -> void:
		_authenticated = true
		remote_peer_id = 1
		lobby_status_changed.emit("Joined room %s! Starting match..." % code)
		match_ready.emit()
	)
	peer.relay_error.connect(func(reason: String) -> void:
		connection_failed_msg.emit(reason)
		leave_game()
	)

	var err := peer.connect_as_client(url, code, room_password)
	if err != OK:
		connection_failed_msg.emit("Could not connect to relay %s (error %d)." % [url, err])
		return err

	get_tree().get_multiplayer().multiplayer_peer = peer
	is_multiplayer = true
	is_host = false
	is_relay_mode = true
	_authenticated = false
	remote_peer_id = 1
	lobby_status_changed.emit("Joining room %s..." % code)
	return OK

## Direct WebSocket server (Desktop/LAN).
func host_game(port: int, password: String) -> Error:
	leave_game()
	if OS.has_feature("web"):
		connection_failed_msg.emit("Browser tabs cannot listen as a direct server. Use Relay mode instead!")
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
	is_relay_mode = false
	_authenticated = true
	remote_peer_id = 0
	lobby_status_changed.emit("Server listening on port %d. Waiting for 2nd player to join..." % port)
	return OK

## Direct WebSocket client (Desktop/LAN).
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
	is_relay_mode = false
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
	is_relay_mode = false
	_authenticated = false
	room_code = ""
	remote_peer_id = 0

static func normalize_ws_url(raw: String) -> String:
	var s := raw.strip_edges()
	if s.is_empty():
		return ""
	if s.begins_with("ws://") or s.begins_with("wss://"):
		return s
	if s.begins_with("https://"):
		return "wss://" + s.substr(8)
	if s.begins_with("http://"):
		return "ws://" + s.substr(7)
	return "wss://" + s

static func build_relay_invite_link(relay_url: String, code: String) -> String:
	if OS.has_feature("web"):
		var base := str(JavaScriptBridge.eval("window.location.origin + window.location.pathname"))
		return "%s?room=%s&relay=%s" % [base, code.uri_encode(), relay_url.uri_encode()]
	return "saat-aath://join?room=%s&relay=%s" % [code.uri_encode(), relay_url.uri_encode()]

static func parse_relay_join_input(default_relay: String, raw_input: String) -> Dictionary:
	var s := raw_input.strip_edges()
	var out_relay := normalize_ws_url(default_relay)
	var out_code := ""

	if "room=" in s:
		var r_idx := s.find("room=")
		var after := s.substr(r_idx + 5)
		var amp := after.find("&")
		if amp != -1:
			after = after.substr(0, amp)
		out_code = after.uri_decode().strip_edges().to_upper()
		if "relay=" in s:
			var rel_idx := s.find("relay=")
			var rel_after := s.substr(rel_idx + 6)
			var rel_amp := rel_after.find("&")
			if rel_amp != -1:
				rel_after = rel_after.substr(0, rel_amp)
			var decoded_rel := rel_after.uri_decode().strip_edges()
			if not decoded_rel.is_empty():
				out_relay = normalize_ws_url(decoded_rel)
	else:
		out_code = s.to_upper()

	return {
		"relay_url": out_relay,
		"room_code": out_code,
	}

## Parses a direct invite URL, ws:// / wss:// URL, or host:port into a WebSocket URL.
static func parse_join_link(raw: String) -> String:
	var s := raw.strip_edges()
	if s.is_empty():
		return ""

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

static func get_url_join_params() -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var search := str(JavaScriptBridge.eval("window.location.search || ''"))
	if "room=" in search:
		return parse_relay_join_input(DEFAULT_RELAY_URL, search)
	if "join=" in search:
		return {"direct_url": parse_join_link(search)}
	return {}

# --- Peer Connection & Direct Auth RPCs ---

func _on_peer_connected(id: int) -> void:
	if not is_host:
		return
	if is_relay_mode:
		remote_peer_id = id
		lobby_status_changed.emit("Player joined room %s! Starting match..." % room_code)
		player_joined.emit(id)
		match_ready.emit()
	else:
		lobby_status_changed.emit("Player %d connecting, verifying password..." % id)

func _on_peer_disconnected(id: int) -> void:
	if id == remote_peer_id and _authenticated:
		remote_peer_id = 0
		player_left.emit(id)

func _on_connected_to_server() -> void:
	if not is_host and not is_relay_mode:
		lobby_status_changed.emit("Verifying room password...")
		_rpc_authenticate.rpc_id(1, room_password)

func _on_connection_failed() -> void:
	if not is_host and not is_relay_mode:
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
	if not is_host or is_relay_mode:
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
