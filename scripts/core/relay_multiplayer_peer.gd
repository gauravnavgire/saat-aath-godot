class_name RelayMultiplayerPeer
extends MultiplayerPeerExtension

signal relay_room_created(room_code: String)
signal relay_joined(room_code: String)
signal relay_error(reason: String)

enum Mode { NONE, HOST, CLIENT }

var _ws := WebSocketPeer.new()
var _mode: Mode = Mode.NONE
var _connection_status: MultiplayerPeer.ConnectionStatus = MultiplayerPeer.CONNECTION_DISCONNECTED
var _unique_id: int = 0
var _target_peer: int = 0
var _transfer_channel: int = 0
var _transfer_mode: MultiplayerPeer.TransferMode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _refuse_new_connections: bool = false

var _room_code: String = ""
var _requested_code: String = ""
var _password: String = ""
var _handshake_sent: bool = false
var _joined_ok: bool = false
var _incoming_packets: Array[PackedByteArray] = []

func connect_as_host(relay_url: String, password: String, requested_code: String = "") -> Error:
	_reset()
	_mode = Mode.HOST
	_unique_id = 1
	_password = password
	_requested_code = requested_code
	_connection_status = MultiplayerPeer.CONNECTION_CONNECTING
	var err := _ws.connect_to_url(relay_url)
	if err != OK:
		_connection_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	return err

func connect_as_client(relay_url: String, room_code: String, password: String) -> Error:
	_reset()
	_mode = Mode.CLIENT
	_unique_id = 2
	_room_code = room_code.strip_edges().to_upper()
	_password = password
	_connection_status = MultiplayerPeer.CONNECTION_CONNECTING
	var err := _ws.connect_to_url(relay_url)
	if err != OK:
		_connection_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	return err

func _reset() -> void:
	if _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_ws.close()
	_ws = WebSocketPeer.new()
	_mode = Mode.NONE
	_connection_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_unique_id = 0
	_room_code = ""
	_requested_code = ""
	_password = ""
	_handshake_sent = false
	_joined_ok = false
	_incoming_packets.clear()

# --- MultiplayerPeerExtension overrides ---

func _poll() -> void:
	if _mode == Mode.NONE:
		return

	_ws.poll()
	var state := _ws.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not _handshake_sent:
			_handshake_sent = true
			if _mode == Mode.HOST:
				_ws.send_text(JSON.stringify({
					"type": "create",
					"password": _password,
					"roomCode": _requested_code,
				}))
			elif _mode == Mode.CLIENT:
				_ws.send_text(JSON.stringify({
					"type": "join",
					"roomCode": _room_code,
					"password": _password,
				}))

		while _ws.get_available_packet_count() > 0:
			var pkt := _ws.get_packet()
			if _ws.was_string_packet():
				_handle_control_message(pkt.get_string_from_utf8())
			else:
				_incoming_packets.append(pkt)

	elif state == WebSocketPeer.STATE_CLOSED:
		if _connection_status != MultiplayerPeer.CONNECTION_DISCONNECTED:
			_connection_status = MultiplayerPeer.CONNECTION_DISCONNECTED
			if not _joined_ok:
				relay_error.emit("Disconnected from relay server.")
			else:
				var remote_id := 1 if _mode == Mode.CLIENT else 2
				peer_disconnected.emit(remote_id)

func _handle_control_message(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var msg := parsed as Dictionary
	var msg_type := str(msg.get("type", ""))

	match msg_type:
		"created":
			_room_code = str(msg.get("roomCode", ""))
			_joined_ok = true
			_connection_status = MultiplayerPeer.CONNECTION_CONNECTED
			relay_room_created.emit(_room_code)
		"joined":
			_room_code = str(msg.get("roomCode", ""))
			_joined_ok = true
			_connection_status = MultiplayerPeer.CONNECTION_CONNECTED
			relay_joined.emit(_room_code)
			peer_connected.emit(1)
		"peer_connected":
			var pid := int(msg.get("peerId", 2))
			peer_connected.emit(pid)
		"peer_disconnected":
			var pid := int(msg.get("peerId", 2))
			peer_disconnected.emit(pid)
		"error":
			var reason := str(msg.get("reason", "Relay error"))
			_connection_status = MultiplayerPeer.CONNECTION_DISCONNECTED
			_ws.close()
			relay_error.emit(reason)

func _get_packet_script() -> PackedByteArray:
	if _incoming_packets.is_empty():
		return PackedByteArray()
	return _incoming_packets.pop_front()

func _put_packet_script(p_buffer: PackedByteArray) -> Error:
	if _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return ERR_UNAVAILABLE
	return _ws.send(p_buffer, WebSocketPeer.WRITE_MODE_BINARY)

func _get_available_packet_count() -> int:
	return _incoming_packets.size()

func _get_max_packet_size() -> int:
	return 1 << 20

func _get_packet_channel() -> int:
	return 0

func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return _transfer_mode

func _set_transfer_channel(p_channel: int) -> void:
	_transfer_channel = p_channel

func _get_transfer_channel() -> int:
	return _transfer_channel

func _set_transfer_mode(p_mode: MultiplayerPeer.TransferMode) -> void:
	_transfer_mode = p_mode

func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _transfer_mode

func _set_target_peer(p_peer: int) -> void:
	_target_peer = p_peer

func _get_packet_peer() -> int:
	return 2 if _mode == Mode.HOST else 1

func _is_server() -> bool:
	return _mode == Mode.HOST

func _close() -> void:
	_reset()

func _disconnect_peer(_p_peer: int, _p_force: bool) -> void:
	_reset()

func _get_unique_id() -> int:
	return _unique_id

func _set_refuse_new_connections(p_enable: bool) -> void:
	_refuse_new_connections = p_enable

func _is_refusing_new_connections() -> bool:
	return _refuse_new_connections

func _is_server_relay_supported() -> bool:
	return false

func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _connection_status
