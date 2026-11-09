extends Control

const Catalog = preload("res://scripts/game_catalog.gd")
const ArcadeGame = preload("res://scripts/arcade_game.gd")
const TycoonGame = preload("res://scripts/tycoon_3d.gd")

var menu_root: Control
var game_root: Control
var status_label: Label
var player_name_input: LineEdit
var host_ip_input: LineEdit
var content_grid: GridContainer
var current_game

func _ready() -> void:
    _build_interface()
    NetworkManager.connection_status_changed.connect(_on_network_status)
    _on_network_status("Offline arcade ready. LAN is optional.")

func _build_interface() -> void:
    var background := ColorRect.new()
    background.color = Color("#0b0716")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    menu_root = VBoxContainer.new()
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_root.add_theme_constant_override("separation", 12)
    add_child(menu_root)

    var header := VBoxContainer.new()
    header.add_theme_constant_override("separation", 2)
    menu_root.add_child(header)

    var title := Label.new()
    title.text = "PIXEL MIX ARCADE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 38)
    title.add_theme_color_override("font_color", Color("#3df2ff"))
    header.add_child(title)

    var tagline := Label.new()
    tagline.text = "RETRO GAMES  •  3D WORLDS  •  LOCAL MULTIPLAYER"
    tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tagline.add_theme_color_override("font_color", Color("#ffb43a"))
    header.add_child(tagline)

    var network_box := PanelContainer.new()
    menu_root.add_child(network_box)
    var network_row := HBoxContainer.new()
    network_row.add_theme_constant_override("separation", 8)
    network_box.add_child(network_row)

    player_name_input = LineEdit.new()
    player_name_input.placeholder_text = "Player name"
    player_name_input.text = "Player"
    player_name_input.custom_minimum_size.x = 140
    network_row.add_child(player_name_input)

    host_ip_input = LineEdit.new()
    host_ip_input.placeholder_text = "Host IP (e.g. 192.168.1.20)"
    host_ip_input.custom_minimum_size.x = 250
    network_row.add_child(host_ip_input)

    var host_button := Button.new()
    host_button.text = "HOST LAN"
    host_button.pressed.connect(func(): NetworkManager.host_room(player_name_input.text))
    network_row.add_child(host_button)

    var join_button := Button.new()
    join_button.text = "JOIN LAN"
    join_button.pressed.connect(func(): NetworkManager.join_room(host_ip_input.text, player_name_input.text))
    network_row.add_child(join_button)

    var leave_button := Button.new()
    leave_button.text = "LEAVE"
    leave_button.pressed.connect(NetworkManager.leave_room)
    network_row.add_child(leave_button)

    status_label = Label.new()
    status_label.text = "Offline"
    status_label.add_theme_color_override("font_color", Color("#93c5fd"))
    menu_root.add_child(status_label)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    menu_root.add_child(scroll)

    var sections := VBoxContainer.new()
    sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sections.add_theme_constant_override("separation", 14)
    scroll.add_child(sections)

    _add_section_title(sections, "🎮  ARCADE MINIGAMES")
    content_grid = GridContainer.new()
    content_grid.columns = 3
    content_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content_grid.add_theme_constant_override("h_separation", 10)
    content_grid.add_theme_constant_override("v_separation", 10)
    sections.add_child(content_grid)
    for game_data in Catalog.MINI_GAMES:
        _add_game_card(content_grid, game_data, false)

    _add_section_title(sections, "🌌  3D WORLDS & TYCOONS")
    var world_grid := GridContainer.new()
    world_grid.columns = 2
    world_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    world_grid.add_theme_constant_override("h_separation", 10)
    world_grid.add_theme_constant_override("v_separation", 10)
    sections.add_child(world_grid)
    for world_data in Catalog.WORLDS_3D:
        _add_game_card(world_grid, world_data, true)

    game_root = Control.new()
    game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game_root.visible = false
    add_child(game_root)

func _add_section_title(parent: VBoxContainer, text_value: String) -> void:
    var label := Label.new()
    label.text = text_value
    label.add_theme_font_size_override("font_size", 24)
    label.add_theme_color_override("font_color", Color("#ff2e88"))
    parent.add_child(label)

func _add_game_card(parent: GridContainer, data: Dictionary, is_3d: bool) -> void:
    var button := Button.new()
    button.custom_minimum_size = Vector2(260, 86)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.text = "%s  %s\n%s\n%s" % [data.get("icon", "🎮"), data.name, data.description, "3D WORLD" if is_3d else "ARCADE"]
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    button.pressed.connect(_open_game.bind(data, is_3d))
    parent.add_child(button)

func _open_game(data: Dictionary, is_3d: bool) -> void:
    menu_root.visible = false
    game_root.visible = true
    for child in game_root.get_children():
        child.queue_free()
    if is_3d:
        current_game = TycoonGame.new()
        current_game.world_id = data.id
    else:
        current_game = ArcadeGame.new()
        current_game.game_id = data.id
        current_game.game_name = data.name
        current_game.game_description = data.description
    current_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    current_game.connect("back_requested", Callable(self, "_return_to_menu"))
    game_root.add_child(current_game)

func _return_to_menu() -> void:
    if is_instance_valid(current_game):
        current_game.queue_free()
    current_game = null
    game_root.visible = false
    menu_root.visible = true

func _on_network_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message
