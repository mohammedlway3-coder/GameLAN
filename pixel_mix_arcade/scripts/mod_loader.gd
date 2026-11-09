extends Node

const Catalog = preload("res://scripts/game_catalog.gd")
const BUILTIN_MOD_DIR := "res://mods"
const USER_MOD_DIR := "user://mods"
const MAX_MOD_BYTES := 131072

var tycoon_mods: Array[Dictionary] = []
var minigame_packs: Array[Dictionary] = []
var themes: Array[Dictionary] = []
var load_errors: Array[String] = []
var active_theme_id := "neon_arcade"

func _ready() -> void:
    scan_mods()
    _load_theme_preference()

func scan_mods() -> void:
    tycoon_mods.clear()
    minigame_packs.clear()
    themes.clear()
    load_errors.clear()
    _scan_directory(BUILTIN_MOD_DIR)
    _scan_directory(USER_MOD_DIR)
    if themes.is_empty():
        themes.append(_fallback_theme())

func _scan_directory(directory_path: String) -> void:
    var directory := DirAccess.open(directory_path)
    if directory == null:
        return
    directory.list_dir_begin()
    var file_name := directory.get_next()
    while file_name != "":
        if not directory.current_is_dir() and file_name.to_lower().ends_with(".json"):
            _load_mod_file(directory_path.path_join(file_name))
        file_name = directory.get_next()
    directory.list_dir_end()

func _load_mod_file(file_path: String) -> void:
    var file := FileAccess.open(file_path, FileAccess.READ)
    if file == null:
        load_errors.append("%s: unable to open file." % file_path)
        return
    if file.get_length() > MAX_MOD_BYTES:
        load_errors.append("%s: file is larger than 128 KB." % file_path)
        file.close()
        return
    var source := file.get_as_text()
    file.close()
    var parser := JSON.new()
    var parse_error := parser.parse(source)
    if parse_error != OK or not (parser.data is Dictionary):
        load_errors.append("%s: invalid JSON object." % file_path)
        return
    _register_mod(parser.data, file_path)

func _register_mod(data: Dictionary, source_path: String) -> bool:
    var validation_error := validate_mod(data)
    if validation_error != "":
        load_errors.append("%s: %s" % [source_path, validation_error])
        return false

    if data.has("tycoon"):
        if _has_id(tycoon_mods, str(data.id)):
            load_errors.append("%s: duplicate tycoon mod ID." % source_path)
            return false
        var source: Dictionary = data.tycoon
        var world := {
            "id": str(data.id),
            "name": str(source.n),
            "icon": str(source.e),
            "description": str(source.d),
            "currency": str(source.cur),
            "tap": str(source.tap),
            "color": Color(str(source.core)),
            "ground_color": Color(str(source.gr)),
            "sky_color": Color(str(source.sky)),
            "buildings": source.names.duplicate(),
            "recipes": source.rec.duplicate(true),
            "is_mod": true
        }
        tycoon_mods.append({
            "id": str(data.id),
            "name": str(data.name),
            "author": str(data.get("author", "Community")),
            "version": str(data.get("version", "1.0")),
            "world_data": world,
            "source": source_path
        })
        return true

    if str(data.get("category", "")) == "minigame_pack":
        if _has_id(minigame_packs, str(data.id)):
            load_errors.append("%s: duplicate minigame pack ID." % source_path)
            return false
        var pack := data.duplicate(true)
        pack["source"] = source_path
        minigame_packs.append(pack)
        return true

    if data.has("themes"):
        for theme_variant in data.themes:
            var theme: Dictionary = theme_variant.duplicate(true)
            if not _has_id(themes, str(theme.id)):
                themes.append(theme)
        return true

    return false

func validate_mod(data: Dictionary) -> String:
    if not _valid_id(str(data.get("id", ""))):
        return "ID must use 2-48 lowercase letters, numbers, or underscores."
    if not data.has("themes") and str(data.get("name", "")).strip_edges().is_empty():
        return "A mod name is required."

    if data.has("tycoon"):
        var tycoon: Variant = data.tycoon
        if not (tycoon is Dictionary):
            return "The tycoon field must be an object."
        for key in ["n", "e", "d", "cur", "tap", "sky", "gr", "core", "names", "rec"]:
            if not tycoon.has(key):
                return "Tycoon data is missing '%s'." % key
        if not (tycoon.names is Array) or tycoon.names.size() != 6:
            return "Tycoon mods need exactly six building names."
        if not (tycoon.rec is Array) or tycoon.rec.size() != 6:
            return "Tycoon mods need exactly six building recipes."
        for color_key in ["sky", "gr", "core"]:
            if not _valid_color(str(tycoon[color_key])):
                return "Invalid color value in '%s'." % color_key
        for recipe_variant in tycoon.rec:
            if not (recipe_variant is Array) or recipe_variant.is_empty() or recipe_variant.size() > 20:
                return "Each building recipe must contain 1-20 parts."
            for part_variant in recipe_variant:
                if not (part_variant is Array) or part_variant.size() < 8:
                    return "Each building part needs type, dimensions, position, and color."
                var part: Array = part_variant
                if not ["b", "s", "c", "k"].has(str(part[0])):
                    return "Unsupported building part type."
                for value_index in range(1, 7):
                    var value_type := typeof(part[value_index])
                    if value_type != TYPE_INT and value_type != TYPE_FLOAT:
                        return "Building dimensions and positions must be numbers."
                    var numeric_value := float(part[value_index])
                    if not is_finite(numeric_value) or absf(numeric_value) > 20.0:
                        return "Building dimensions and positions must stay within -20 to 20."
                if float(part[1]) <= 0.0 or float(part[2]) <= 0.0 or float(part[3]) <= 0.0:
                    return "Building dimensions must be greater than zero."
                if not _valid_color(str(part[7])):
                    return "A building part has an invalid color."
        return ""

    if str(data.get("category", "")) == "minigame_pack":
        if not (data.get("games", null) is Array) or data.games.is_empty() or data.games.size() > 30:
            return "A minigame pack needs 1-30 game entries."
        for game_variant in data.games:
            if not (game_variant is Dictionary):
                return "Every minigame entry must be an object."
            var game_id := str(game_variant.get("game_id", ""))
            if not _is_builtin_game(game_id):
                return "Unknown base minigame ID: %s." % game_id
            if str(game_variant.get("title", "")).strip_edges().is_empty():
                return "Every minigame entry needs a title."
        return ""

    if data.has("themes"):
        if not (data.themes is Array) or data.themes.is_empty() or data.themes.size() > 30:
            return "A theme pack needs 1-30 themes."
        for theme_variant in data.themes:
            if not (theme_variant is Dictionary):
                return "Every theme must be an object."
            for key in ["id", "name", "background", "panel", "accent", "secondary", "highlight", "text", "muted"]:
                if not theme_variant.has(key):
                    return "A theme is missing '%s'." % key
            if not _valid_id(str(theme_variant.id)):
                return "Theme IDs must use lowercase letters, numbers, or underscores."
            for key in ["background", "panel", "accent", "secondary", "highlight", "text", "muted"]:
                if not _valid_color(str(theme_variant[key])):
                    return "A theme contains an invalid color."
        return ""

    return "Unsupported mod format. Use a tycoon, minigame_pack, or themes JSON file."

func import_mod(source_path: String) -> Dictionary:
    if not source_path.to_lower().ends_with(".json"):
        return {"ok": false, "message": "Choose a .json file."}
    var file := FileAccess.open(source_path, FileAccess.READ)
    if file == null:
        return {"ok": false, "message": "Could not read the selected file."}
    if file.get_length() > MAX_MOD_BYTES:
        file.close()
        return {"ok": false, "message": "That file is larger than the 128 KB limit."}
    var source := file.get_as_text()
    file.close()
    var parser := JSON.new()
    if parser.parse(source) != OK or not (parser.data is Dictionary):
        return {"ok": false, "message": "The selected file is not a valid JSON mod."}
    var validation_error := validate_mod(parser.data)
    if validation_error != "":
        return {"ok": false, "message": validation_error}

    var root := DirAccess.open("user://")
    if root == null:
        return {"ok": false, "message": "The user data folder is unavailable."}
    if not root.dir_exists("mods"):
        var make_error := root.make_dir("mods")
        if make_error != OK:
            return {"ok": false, "message": "Could not create the mods folder."}
    var safe_name := source_path.get_file().to_lower().replace(" ", "_")
    var destination := USER_MOD_DIR.path_join(safe_name)
    var output := FileAccess.open(destination, FileAccess.WRITE)
    if output == null:
        return {"ok": false, "message": "Could not save the mod in user://mods."}
    output.store_string(source)
    output.close()
    scan_mods()
    return {"ok": true, "message": "Imported %s." % str(parser.data.get("name", safe_name))}

func get_tycoon_worlds() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for mod in tycoon_mods:
        result.append(mod.world_data.duplicate(true))
    return result

func get_minigame_cards() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for pack in minigame_packs:
        for game_variant in pack.games:
            var game: Dictionary = game_variant
            result.append({
                "id": str(game.game_id),
                "name": str(game.title),
                "description": "%s • %s • community challenge (base rules)" % [
                    str(pack.get("name", "Community Pack")),
                    str(game.get("mode", "classic")).replace("_", " ")
                ],
                "kind": "community_mod",
                "mod_pack": str(pack.id)
            })
    return result

func get_themes() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for theme in themes:
        result.append(theme.duplicate(true))
    return result

func get_theme(theme_id: String) -> Dictionary:
    for theme in themes:
        if str(theme.id) == theme_id:
            return theme
    return _fallback_theme()

func set_active_theme(theme_id: String) -> void:
    if not _theme_exists(theme_id):
        return
    active_theme_id = theme_id
    var config := ConfigFile.new()
    config.set_value("appearance", "theme_id", active_theme_id)
    config.save("user://pixel_mix_settings.cfg")

func _load_theme_preference() -> void:
    var config := ConfigFile.new()
    if config.load("user://pixel_mix_settings.cfg") == OK:
        var saved := str(config.get_value("appearance", "theme_id", "neon_arcade"))
        if _theme_exists(saved):
            active_theme_id = saved

func _theme_exists(wanted: String) -> bool:
    for theme in themes:
        if str(theme.get("id", "")) == wanted:
            return true
    return false

func _has_id(items: Array, wanted: String) -> bool:
    for item in items:
        if str(item.get("id", "")) == wanted:
            return true
    return false

func _valid_id(value: String) -> bool:
    if value.length() < 2 or value.length() > 48:
        return false
    var expression := RegEx.new()
    expression.compile("^[a-z0-9_]+$")
    return expression.search(value) != null

func _valid_color(value: String) -> bool:
    return Color.html_is_valid(value)

func _is_builtin_game(wanted: String) -> bool:
    for game in Catalog.MINI_GAMES:
        if str(game.id) == wanted:
            return true
    return false

func _fallback_theme() -> Dictionary:
    return {
        "id": "neon_arcade", "name": "Neon Arcade",
        "background": "#0b0716", "panel": "#19132b",
        "accent": "#3df2ff", "secondary": "#ff2e88",
        "highlight": "#ffb43a", "text": "#f4eeff", "muted": "#a9a0c4"
    }
