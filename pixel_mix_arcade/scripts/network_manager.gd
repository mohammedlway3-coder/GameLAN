extends Node

signal connection_status_changed(message: String)
signal player_joined(peer_id: int, player_name: String)
signal player_left(peer_id: int)
signal game_event_received(peer_id: int, event_name: String, payload: Dictionary)

const PORT := 7777
const MAX_CLIENTS := 8
var peer: ENetMultiplayerPeer
var local_player_name := "Player"
var players: Dictionary = {}

func _ready() -> void:
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    multiplayer.connected_to_server.connect(_on_connected)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_room(player_name: String) -> Error:
    leave_room()
    local_player_name = _clean_name(player_name)
    peer = ENetMultiplayerPeer.new()
    var error := peer.create_server(PORT, MAX_CLIENTS)
    if error != OK:
        connection_status_changed.emit("Could not host LAN room (error %d)." % error)
        return error
    multiplayer.multiplayer_peer = peer
    players[1] = local_player_name
    connection_status_changed.emit("Hosting LAN room on UDP port %d." % PORT)
    return OK

func join_room(address: String, player_name: String) -> Error:
    leave_room()
    local_player_name = _clean_name(player_name)
    if address.strip_edges().is_empty():
        connection_status_changed.emit("Enter the host's local IP address.")
        return ERR_INVALID_PARAMETER
    peer = ENetMultiplayerPeer.new()
    var error := peer.create_client(address.strip_edges(), PORT)
    if error != OK:
        connection_status_changed.emit("Could not connect (error %d)." % error)
        return error
    multiplayer.multiplayer_peer = peer
    connection_status_changed.emit("Connecting to %s..." % address)
    return OK

func leave_room() -> void:
    if multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer.close()
    multiplayer.multiplayer_peer = null
    peer = null
    players.clear()
    connection_status_changed.emit("Not connected.")

func is_in_room() -> bool:
    return multiplayer.multiplayer_peer != null

func is_host() -> bool:
    return multiplayer.is_server() and is_in_room()

func _clean_name(value: String) -> String:
    var clean := value.strip_edges().left(18)
    return clean if not clean.is_empty() else "Player"

func _on_connected() -> void:
    connection_status_changed.emit("Connected. Registering player...")
    _register_player.rpc_id(1, local_player_name)

@rpc("any_peer", "reliable")
func _register_player(name_from_client: String) -> void:
    if not multiplayer.is_server():
        return
    var id := multiplayer.get_remote_sender_id()
    var safe_name := _clean_name(name_from_client)
    players[id] = safe_name
    player_joined.emit(id, safe_name)
    _send_roster.rpc(players)

@rpc("authority", "call_local", "reliable")
func _send_roster(roster: Dictionary) -> void:
    players = roster.duplicate(true)
    connection_status_changed.emit("LAN room: %d player(s)." % players.size())

func _on_peer_connected(_id: int) -> void:
    pass

func _on_peer_disconnected(id: int) -> void:
    players.erase(id)
    player_left.emit(id)
    if multiplayer.is_server():
        _send_roster.rpc(players)

func _on_connection_failed() -> void:
    connection_status_changed.emit("Connection failed. Check Wi-Fi and the host IP.")
    leave_room()

func _on_server_disconnected() -> void:
    connection_status_changed.emit("The host disconnected.")
    leave_room()

# Game scenes send small, validated gameplay events through this relay.
func send_game_event(event_name: String, payload: Dictionary = {}) -> void:
    if not is_in_room():
        return
    if multiplayer.is_server():
        _relay_game_event(1, event_name, payload)
        _relay_game_event.rpc(1, event_name, payload)
    else:
        _submit_game_event.rpc_id(1, event_name, payload)

@rpc("any_peer", "reliable")
func _submit_game_event(event_name: String, payload: Dictionary) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    var safe_event := event_name.left(40)
    var safe_payload := payload
    _relay_game_event(sender, safe_event, safe_payload)
    _relay_game_event.rpc(sender, safe_event, safe_payload)

@rpc("authority", "call_local", "reliable")
func _relay_game_event(sender: int, event_name: String, payload: Dictionary) -> void:
    game_event_received.emit(sender, event_name, payload)
