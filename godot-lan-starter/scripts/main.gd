extends Control

const PORT := 7777
const MAX_PLAYERS := 8

var peer: ENetMultiplayerPeer
var player_name := "Player"
var players: Dictionary = {}
var selected_game := "Pong"
var ready_state := false

var status_label: Label
var lobby_label: Label
var name_input: LineEdit
var ip_input: LineEdit
var game_picker: OptionButton
var ready_button: Button
var start_button: Button

func _ready() -> void:
    _build_ui()
    multiplayer.connected_to_server.connect(_on_connected_to_server)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    _refresh_lobby()

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = Color("#111827")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 32)
    margin.add_theme_constant_override("margin_top", 28)
    margin.add_theme_constant_override("margin_right", 32)
    margin.add_theme_constant_override("margin_bottom", 28)
    add_child(margin)

    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 14)
    margin.add_child(root)

    var title := Label.new()
    title.text = "PIXEL MIX ARCADE  •  LAN"
    title.add_theme_font_size_override("font_size", 34)
    title.add_theme_color_override("font_color", Color("#facc15"))
    root.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "Host or join a room on the same Wi-Fi network."
    subtitle.add_theme_color_override("font_color", Color("#cbd5e1"))
    root.add_child(subtitle)

    var identity := HBoxContainer.new()
    root.add_child(identity)

    name_input = LineEdit.new()
    name_input.placeholder_text = "Player name"
    name_input.text = player_name
    name_input.custom_minimum_size.x = 190
    identity.add_child(name_input)

    ip_input = LineEdit.new()
    ip_input.placeholder_text = "Host local IP (example: 192.168.1.20)"
    ip_input.custom_minimum_size.x = 340
    identity.add_child(ip_input)

    var host_button := Button.new()
    host_button.text = "HOST ROOM"
    host_button.pressed.connect(_host_room)
    identity.add_child(host_button)

    var join_button := Button.new()
    join_button.text = "JOIN ROOM"
    join_button.pressed.connect(_join_room)
    identity.add_child(join_button)

    var game_row := HBoxContainer.new()
    root.add_child(game_row)

    var game_label := Label.new()
    game_label.text = "Game:"
    game_row.add_child(game_label)

    game_picker = OptionButton.new()
    game_picker.add_item("Pong (playable LAN demo)")
    game_picker.add_item("Tic-Tac-Toe (planned)")
    game_picker.add_item("Connect Four (planned)")
    game_picker.add_item("Memory Match (planned)")
    game_picker.item_selected.connect(_on_game_selected)
    game_row.add_child(game_picker)

    var action_row := HBoxContainer.new()
    root.add_child(action_row)

    ready_button = Button.new()
    ready_button.text = "READY"
    ready_button.pressed.connect(_toggle_ready)
    action_row.add_child(ready_button)

    start_button = Button.new()
    start_button.text = "START GAME"
    start_button.pressed.connect(_start_game)
    start_button.disabled = true
    action_row.add_child(start_button)

    status_label = Label.new()
    status_label.text = "Not connected. Host a room or enter the host's local IP."
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_color_override("font_color", Color("#93c5fd"))
    root.add_child(status_label)

    lobby_label = Label.new()
    lobby_label.text = "Lobby: no players yet"
    lobby_label.add_theme_color_override("font_color", Color("#e5e7eb"))
    root.add_child(lobby_label)

    var note := Label.new()
    note.text = "This is the networking foundation. Pong is the first playable multiplayer sample; the other original arcade games still need to be ported."
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_color_override("font_color", Color("#fbbf24"))
    root.add_child(note)

func _get_player_name() -> String:
    var value := name_input.text.strip_edges()
    return value.left(18) if value != "" else "Player"

func _host_room() -> void:
    _leave_room()
    player_name = _get_player_name()
    peer = ENetMultiplayerPeer.new()
    var error := peer.create_server(PORT, MAX_PLAYERS - 1)
    if error != OK:
        _set_status("Could not host. Godot error code: %d" % error)
        return
    multiplayer.multiplayer_peer = peer
    players[1] = {"name": player_name, "ready": false}
    _set_status("Room hosted on UDP port %d. Share your local Wi-Fi IP." % PORT)
    _refresh_lobby()

func _join_room() -> void:
    _leave_room()
    player_name = _get_player_name()
    var address := ip_input.text.strip_edges()
    if address == "":
        _set_status("Enter the host device's local IP address first.")
        return
    peer = ENetMultiplayerPeer.new()
    var error := peer.create_client(address, PORT)
    if error != OK:
        _set_status("Could not start connection. Godot error code: %d" % error)
        return
    multiplayer.multiplayer_peer = peer
    _set_status("Connecting to %s..." % address)

func _leave_room() -> void:
    if multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer.close()
    multiplayer.multiplayer_peer = null
    peer = null
    players.clear()
    ready_state = false
    if is_instance_valid(ready_button):
        ready_button.text = "READY"
    _refresh_lobby()

func _on_connected_to_server() -> void:
    _set_status("Connected. Registering player...")
    _request_join.rpc_id(1, player_name)

@rpc("any_peer", "reliable")
func _request_join(requested_name: String) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    players[sender_id] = {"name": requested_name.left(18), "ready": false}
    _sync_lobby.rpc(players)
    _refresh_lobby()

@rpc("authority", "call_local", "reliable")
func _sync_lobby(state: Dictionary) -> void:
    players = state
    _refresh_lobby()

func _on_peer_disconnected(id: int) -> void:
    if multiplayer.is_server():
        players.erase(id)
        _sync_lobby.rpc(players)
        _refresh_lobby()

func _on_connection_failed() -> void:
    _set_status("Connection failed. Check the IP, Wi-Fi network, and router client-isolation settings.")
    _leave_room()

func _on_server_disconnected() -> void:
    _set_status("The host disconnected.")
    _leave_room()

func _on_game_selected(index: int) -> void:
    selected_game = game_picker.get_item_text(index).split(" (")[0]

func _toggle_ready() -> void:
    if multiplayer.multiplayer_peer == null:
        _set_status("Host or join a room first.")
        return
    ready_state = not ready_state
    ready_button.text = "NOT READY" if ready_state else "READY"
    if multiplayer.is_server():
        players[1]["ready"] = ready_state
        _sync_lobby.rpc(players)
    else:
        _set_ready.rpc_id(1, ready_state)

@rpc("any_peer", "reliable")
func _set_ready(value: bool) -> void:
    if not multiplayer.is_server():
        return
    var sender_id := multiplayer.get_remote_sender_id()
    if players.has(sender_id):
        players[sender_id]["ready"] = value
        _sync_lobby.rpc(players)
        _refresh_lobby()

func _start_game() -> void:
    if not multiplayer.is_server():
        _set_status("Only the host can start the game.")
        return
    for id in players:
        if not players[id]["ready"]:
            _set_status("Everyone in the lobby must be ready.")
            return
    if selected_game != "Pong":
        _set_status("That game is listed as planned, but is not implemented yet. Choose Pong for the LAN demo.")
        return
    _launch_pong.rpc()

@rpc("authority", "call_local", "reliable")
func _launch_pong() -> void:
    get_tree().change_scene_to_file("res://scenes/Pong.tscn")

func _refresh_lobby() -> void:
    if not is_instance_valid(lobby_label):
        return
    if players.is_empty():
        lobby_label.text = "Lobby: no players yet"
    else:
        var lines: PackedStringArray = ["Lobby:"]
        for id in players:
            var entry: Dictionary = players[id]
            var ready_text := "READY" if entry.get("ready", false) else "not ready"
            lines.append("  • %s — %s" % [entry.get("name", "Player"), ready_text])
        lobby_label.text = "\n".join(lines)
    if is_instance_valid(start_button):
        start_button.disabled = not multiplayer.is_server()

func _set_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message
