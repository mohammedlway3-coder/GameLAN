extends Control

const Catalog = preload("res://scripts/game_catalog.gd")
const ArcadeGame = preload("res://scripts/arcade_game.gd")
const TycoonGame = preload("res://scripts/tycoon_3d.gd")
const AdventureGame = preload("res://scripts/adventure_3d.gd")
const AdventureGame = preload("res://scripts/adventure_3d.gd")

var menu_root: Control
var game_root: Control
var status_label: Label
var player_name_input: LineEdit
var host_ip_input: LineEdit
var content_grid: GridContainer
var catalog_sections: VBoxContainer
var home_background: ColorRect
var home_title: Label
var home_tagline: Label
var theme_selector: OptionButton
var game_search_input: LineEdit
var search_result_label: Label
var no_results_label: Label
var catalog_groups: Array[Dictionary] = []
var mod_file_dialog: FileDialog
var mods_dialog: AcceptDialog
var current_game

func _ready() -> void:
    ModLoader.scan_mods()
    _build_interface()
    NetworkManager.connection_status_changed.connect(_on_network_status)
    _on_network_status("Offline arcade ready. LAN is optional.")
    _populate_theme_selector()
    _apply_home_theme(ModLoader.active_theme_id)

func _build_interface() -> void:
    home_background = ColorRect.new()
    home_background.color = Color("#0b0716")
    home_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(home_background)

    menu_root = VBoxContainer.new()
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_root.add_theme_constant_override("separation", 12)
    add_child(menu_root)

    var header := VBoxContainer.new()
    header.add_theme_constant_override("separation", 2)
    menu_root.add_child(header)

    home_title = Label.new()
    home_title.text = "PIXEL MIX ARCADE"
    home_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    home_title.add_theme_font_size_override("font_size", 38)
    home_title.add_theme_color_override("font_color", Color("#3df2ff"))
    header.add_child(home_title)

    home_tagline = Label.new()
    home_tagline.text = "RETRO GAMES  •  3D WORLDS  •  LOCAL MULTIPLAYER"
    home_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    home_tagline.add_theme_color_override("font_color", Color("#ffb43a"))
    header.add_child(home_tagline)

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

    var mod_tools := HBoxContainer.new()
    mod_tools.add_theme_constant_override("separation", 8)
    menu_root.add_child(mod_tools)
    var view_mods := Button.new()
    view_mods.text = "🧩 VIEW MODS"
    view_mods.pressed.connect(_show_mods)
    mod_tools.add_child(view_mods)
    var import_mod := Button.new()
    import_mod.text = "＋ IMPORT JSON MOD"
    import_mod.pressed.connect(func(): mod_file_dialog.popup_centered_ratio(0.8))
    mod_tools.add_child(import_mod)
    theme_selector = OptionButton.new()
    theme_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    theme_selector.item_selected.connect(_on_theme_selected)
    mod_tools.add_child(theme_selector)

    var search_row := HBoxContainer.new()
    search_row.add_theme_constant_override("separation", 8)
    menu_root.add_child(search_row)
    game_search_input = LineEdit.new()
    game_search_input.placeholder_text = "🔎 Search games and worlds by name, description, or type..."
    game_search_input.clear_button_enabled = true
    game_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    game_search_input.text_changed.connect(_on_game_search_changed)
    search_row.add_child(game_search_input)
    search_result_label = Label.new()
    search_result_label.text = "All games"
    search_row.add_child(search_result_label)

    mod_file_dialog = FileDialog.new()
    mod_file_dialog.title = "Import a GameLAN JSON mod"
    mod_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    mod_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
    mod_file_dialog.filters = PackedStringArray(["*.json ; GameLAN JSON mods"])
    mod_file_dialog.file_selected.connect(_on_mod_file_selected)
    add_child(mod_file_dialog)

    mods_dialog = AcceptDialog.new()
    mods_dialog.title = "Community Mods"
    add_child(mods_dialog)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    menu_root.add_child(scroll)

    catalog_sections = VBoxContainer.new()
    catalog_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    catalog_sections.add_theme_constant_override("separation", 14)
    scroll.add_child(catalog_sections)
    _populate_catalog()

    game_root = Control.new()
    game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game_root.visible = false
    add_child(game_root)

func _populate_catalog() -> void:
    catalog_groups.clear()
    no_results_label = null
    for child in catalog_sections.get_children():
        child.queue_free()

    var arcade_header := _add_section_title(catalog_sections, "🎮  ARCADE MINIGAMES")
    content_grid = GridContainer.new()
    content_grid.columns = 3
    content_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content_grid.add_theme_constant_override("h_separation", 10)
    content_grid.add_theme_constant_override("v_separation", 10)
    catalog_sections.add_child(content_grid)
    for game_data in Catalog.MINI_GAMES:
        _add_game_card(content_grid, game_data, false)
    catalog_groups.append({"header": arcade_header, "grid": content_grid})

    var community_cards := ModLoader.get_minigame_cards()
    if not community_cards.is_empty():
        var community_header := _add_section_title(catalog_sections, "🧩  COMMUNITY MINIGAME MODS")
        var community_grid := GridContainer.new()
        community_grid.columns = 3
        community_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        community_grid.add_theme_constant_override("h_separation", 10)
        community_grid.add_theme_constant_override("v_separation", 10)
        catalog_sections.add_child(community_grid)
        for game_data in community_cards:
            _add_game_card(community_grid, game_data, false)
        catalog_groups.append({"header": community_header, "grid": community_grid})

    var adventure_header := _add_section_title(catalog_sections, "⚠️  3D ACTION & HORROR")
    var adventure_grid := GridContainer.new()
    adventure_grid.columns = 2
    adventure_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    adventure_grid.add_theme_constant_override("h_separation", 10)
    adventure_grid.add_theme_constant_override("v_separation", 10)
    catalog_sections.add_child(adventure_grid)
    for adventure_data in Catalog.ADVENTURE_3D:
        _add_game_card(adventure_grid, adventure_data, true)
    catalog_groups.append({"header": adventure_header, "grid": adventure_grid})

    var worlds_header := _add_section_title(catalog_sections, "🌌  3D WORLDS & TYCOONS")
    var world_grid := GridContainer.new()
    world_grid.columns = 2
    world_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    world_grid.add_theme_constant_override("h_separation", 10)
    world_grid.add_theme_constant_override("v_separation", 10)
    catalog_sections.add_child(world_grid)
    for world_data in Catalog.WORLDS_3D:
        _add_game_card(world_grid, world_data, true)
    for world_data in ModLoader.get_tycoon_worlds():
        _add_game_card(world_grid, world_data, true)
    catalog_groups.append({"header": worlds_header, "grid": world_grid})
    no_results_label = Label.new()
    no_results_label.text = "No games or worlds match your search."
    no_results_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    no_results_label.visible = false
    catalog_sections.add_child(no_results_label)
    _apply_game_search(game_search_input.text if is_instance_valid(game_search_input) else "")

func _populate_theme_selector() -> void:
    if not is_instance_valid(theme_selector):
        return
    theme_selector.clear()
    var available_themes := ModLoader.get_themes()
    for theme_data in available_themes:
        theme_selector.add_item(str(theme_data.get("name", theme_data.get("id", "Theme"))))
        theme_selector.set_item_metadata(theme_selector.item_count - 1, str(theme_data.get("id", "")))
    for index in range(theme_selector.item_count):
        if str(theme_selector.get_item_metadata(index)) == ModLoader.active_theme_id:
            theme_selector.select(index)
            break

func _on_theme_selected(index: int) -> void:
    if index < 0 or index >= theme_selector.item_count:
        return
    var selected_id := str(theme_selector.get_item_metadata(index))
    ModLoader.set_active_theme(selected_id)
    _apply_home_theme(selected_id)

func _apply_home_theme(theme_id: String) -> void:
    var data := ModLoader.get_theme(theme_id)
    var background := Color(str(data.get("background", "#0b0716")))
    var panel_color := Color(str(data.get("panel", "#19132b")))
    var accent := Color(str(data.get("accent", "#3df2ff")))
    var secondary := Color(str(data.get("secondary", "#ff2e88")))
    var highlight := Color(str(data.get("highlight", "#ffb43a")))
    var text_color := Color(str(data.get("text", "#f4eeff")))
    var muted := Color(str(data.get("muted", "#a9a0c4")))
    home_background.color = background
    home_title.add_theme_color_override("font_color", accent)
    home_tagline.add_theme_color_override("font_color", highlight)
    status_label.add_theme_color_override("font_color", muted)
    _style_theme_tree(menu_root, panel_color, accent, secondary, text_color)

func _style_theme_tree(node: Node, panel_color: Color, accent: Color, secondary: Color, text_color: Color) -> void:
    if node is Button:
        var normal := StyleBoxFlat.new()
        normal.bg_color = panel_color
        normal.border_color = accent
        normal.set_border_width_all(1)
        normal.set_corner_radius_all(9)
        normal.content_margin_left = 8
        normal.content_margin_right = 8
        normal.content_margin_top = 6
        normal.content_margin_bottom = 6
        var hover := normal.duplicate() as StyleBoxFlat
        hover.bg_color = panel_color.lightened(0.16)
        hover.border_color = secondary
        node.add_theme_stylebox_override("normal", normal)
        node.add_theme_stylebox_override("hover", hover)
        node.add_theme_stylebox_override("pressed", hover)
        node.add_theme_color_override("font_color", text_color)
    elif node is PanelContainer:
        var panel := StyleBoxFlat.new()
        panel.bg_color = panel_color
        panel.border_color = accent
        panel.set_border_width_all(1)
        panel.set_corner_radius_all(8)
        node.add_theme_stylebox_override("panel", panel)
    elif node is Label and node != home_title and node != home_tagline and node != status_label:
        node.add_theme_color_override("font_color", secondary)
    elif node is LineEdit:
        node.add_theme_color_override("font_color", text_color)
    for child in node.get_children():
        _style_theme_tree(child, panel_color, accent, secondary, text_color)

func _show_mods() -> void:
    var lines: Array[String] = []
    lines.append("TYCOON MODS")
    for mod in ModLoader.tycoon_mods:
        lines.append("• %s — by %s" % [mod.name, mod.author])
    lines.append("")
    lines.append("MINIGAME PACKS")
    for pack in ModLoader.minigame_packs:
        lines.append("• %s — %d challenges" % [pack.get("name", pack.id), pack.games.size()])
    lines.append("")
    lines.append("HOME-PAGE THEMES")
    for theme_data in ModLoader.get_themes():
        lines.append("• %s" % theme_data.get("name", theme_data.id))
    if not ModLoader.load_errors.is_empty():
        lines.append("")
        lines.append("FILES SKIPPED")
        for error in ModLoader.load_errors:
            lines.append("• " + error)
    if lines.size() <= 4:
        lines.append("No community mods found yet. Import a JSON mod to get started.")
    mods_dialog.dialog_text = "\n".join(lines)
    mods_dialog.popup_centered(Vector2i(620, 560))

func _on_mod_file_selected(path: String) -> void:
    var result: Dictionary = ModLoader.import_mod(path)
    status_label.text = str(result.get("message", "Import finished."))
    if bool(result.get("ok", false)):
        _populate_catalog()
        _populate_theme_selector()
        _apply_home_theme(ModLoader.active_theme_id)

func _add_section_title(parent: VBoxContainer, text_value: String) -> Label:
    var label := Label.new()
    label.text = text_value
    label.add_theme_font_size_override("font_size", 24)
    label.add_theme_color_override("font_color", Color("#ff2e88"))
    parent.add_child(label)
    return label

func _add_game_card(parent: GridContainer, data: Dictionary, is_3d: bool) -> void:
    var button := Button.new()
    button.custom_minimum_size = Vector2(260, 86)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.text = "%s  %s\n%s\n%s" % [data.get("icon", "🎮"), data.name, data.description, "3D WORLD" if is_3d else "ARCADE"]
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var searchable_text := "%s %s %s %s %s" % [data.get("id", ""), data.get("name", ""), data.get("description", ""), data.get("kind", ""), "3d world tycoon" if is_3d else "arcade minigame"]
    button.set_meta("search_text", searchable_text.to_lower())
    button.pressed.connect(_open_game.bind(data, is_3d))
    parent.add_child(button)


func _on_game_search_changed(query: String) -> void:
    _apply_game_search(query)

func _apply_game_search(query: String) -> void:
    var normalized_query := query.strip_edges().to_lower()
    var search_terms := normalized_query.split(" ", false)
    var visible_count := 0
    var total_count := 0
    for group_variant in catalog_groups:
        var group: Dictionary = group_variant
        var header: Label = group.header
        var grid: GridContainer = group.grid
        var group_has_results := false
        for child in grid.get_children():
            if not (child is Button):
                continue
            var card: Button = child
            total_count += 1
            var card_search_text := str(card.get_meta("search_text", ""))
            var matches := true
            for term in search_terms:
                if not card_search_text.contains(term):
                    matches = false
                    break
            card.visible = matches
            if matches:
                visible_count += 1
                group_has_results = true
        header.visible = group_has_results
        grid.visible = group_has_results
    if is_instance_valid(no_results_label):
        no_results_label.visible = not normalized_query.is_empty() and visible_count == 0
    if is_instance_valid(search_result_label):
        if normalized_query.is_empty():
            search_result_label.text = "%d games & worlds" % total_count
        else:
            search_result_label.text = "%d / %d found" % [visible_count, total_count]

func _open_game(data: Dictionary, is_3d: bool) -> void:
    menu_root.visible = false
    game_root.visible = true
    for child in game_root.get_children():
        child.queue_free()
    if str(data.get("engine", "")) == "adventure3d":
        current_game = AdventureGame.new()
        current_game.game_mode = str(data.get("mode", "backrooms"))
    elif is_3d:
        current_game = TycoonGame.new()
        current_game.world_id = data.id
        if data.has("is_mod") and bool(data.is_mod):
            current_game.custom_world_data = data.duplicate(true)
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
