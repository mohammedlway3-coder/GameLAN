extends Control

signal back_requested

const TILE := 4.0
const GRID_SIZE := 13
const LEVELS: Array[Dictionary] = [
    {"name":"LEVEL 0 — THE YELLOW HALLS","subtitle":"Fluorescent hum • damp carpet • something is moving","floor":"#9b8950","wall":"#c6b65d","light":"#fff0a6","fog":"#b7a66b","monsters":2,"items":2,"speed":3.2,"objective":"Find 2 fuses and reach the marked exit."},
    {"name":"LEVEL 1 — THE SERVICE MAZE","subtitle":"Concrete corridors • pipes • emergency lighting","floor":"#555b61","wall":"#777f83","light":"#a9d9d1","fog":"#52656b","monsters":3,"items":3,"speed":3.7,"objective":"Collect 3 access tags to unlock the security door."},
    {"name":"LEVEL 2 — THE FLOODED ROOMS","subtitle":"Shallow water • distant splashes • broken generators","floor":"#344e59","wall":"#526d72","light":"#79cbd0","fog":"#315b68","monsters":3,"items":3,"speed":3.9,"objective":"Recover 3 power cells and find the dry exit."},
    {"name":"LEVEL 3 — THE ABANDONED MALL","subtitle":"Silent storefronts • red signs • long sightlines","floor":"#4a3e4e","wall":"#817080","light":"#e8a0bd","fog":"#65536a","monsters":4,"items":4,"speed":4.1,"objective":"Search for 4 key fragments while avoiding the Watchers."},
    {"name":"LEVEL 4 — THE EXIT COMPLEX","subtitle":"Industrial chambers • alarm lights • final route","floor":"#30343e","wall":"#59616e","light":"#f0b36d","fog":"#444957","monsters":5,"items":5,"speed":4.4,"objective":"Activate 5 relay nodes, then escape the complex."}
]

var game_mode := "backrooms"
var level_index := 0
var collected := 0
var required := 2
var player: CharacterBody3D
var camera: Camera3D
var world: Node3D
var viewport: SubViewport
var viewport_container: SubViewportContainer
var hud: Control
var objective_label: Label
var status_label: Label
var level_label: Label
var health_label: Label
var crosshair: Label
var monsters: Array[CharacterBody3D] = []
var monster_health: Dictionary = {}
var monster_count := 2
var energy := 100.0
var shot_cooldown := 0.0
var hud_timer := 0.0
var pickups: Dictionary = {}
var exit_node: Node3D
var remote_players: Dictionary = {}
var touch_move := Vector2.ZERO
var touch_directions: Dictionary = {}
var look_dragging := false
var look_yaw := 0.0
var look_pitch := 0.0
var health := 100.0
var stamina := 100.0
var battery := 100.0
var elapsed := 0.0
var sync_timer := 0.0
var level_seed := 4200
var exit_unlocked := false
var extraction_active := false
var extraction_timer := 0.0
var stabilizer_charges := 0
var radio_timer := 0.0
var cutscene_busy := false
var cutscene_skip_requested := false
var cutscene_tween: Tween
var cutscene_camera_tween: Tween
var cutscene_camera_origin := Vector3.ZERO
var cutscene_overlay: ColorRect
var cutscene_heading: Label
var cutscene_body: Label
var cutscene_skip: Button
var extraction_warning: Label
var level_environment: Environment
var ceiling_lights: Array[OmniLight3D] = []
var game_over := false
var interact_button: Button
var sprinting := false
var walkable_cells: Array[Vector2i] = []
var navigation_grid := AStarGrid2D.new()

func _ready() -> void:
    _build_shell()
    _start_level(0)
    if game_mode == "backrooms":
        _play_opening_briefing()
    if NetworkManager.is_in_room():
        NetworkManager.game_event_received.connect(_on_network_event)
        status_label.text = "LAN co-op connected • exploring together"

func _build_shell() -> void:
    viewport_container = SubViewportContainer.new()
    viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    viewport_container.stretch = true
    add_child(viewport_container)
    viewport = SubViewport.new()
    viewport.size = Vector2i(1280, 800)
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    viewport.handle_input_locally = true
    viewport_container.add_child(viewport)

    hud = Control.new()
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(hud)

    var top := PanelContainer.new()
    top.position = Vector2(14, 12)
    top.custom_minimum_size = Vector2(480, 104)
    hud.add_child(top)
    var top_box := VBoxContainer.new()
    top.add_child(top_box)
    level_label = Label.new()
    level_label.add_theme_font_size_override("font_size", 20)
    top_box.add_child(level_label)
    objective_label = Label.new()
    objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    top_box.add_child(objective_label)
    health_label = Label.new()
    top_box.add_child(health_label)
    status_label = Label.new()
    status_label.position = Vector2(510, 20)
    status_label.add_theme_color_override("font_color", Color("#9fffe0"))
    hud.add_child(status_label)

    crosshair = Label.new()
    crosshair.text = "+"
    crosshair.add_theme_font_size_override("font_size", 28)
    crosshair.set_anchors_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-8, -16)
    hud.add_child(crosshair)

    var back := Button.new()
    back.text = "← MENU"
    back.position = Vector2(14, 126)
    back.pressed.connect(func(): back_requested.emit())
    hud.add_child(back)

    var controls := Label.new()
    controls.text = "MOVE: WASD / touch pad     LOOK: drag screen     INTERACT: button"
    controls.position = Vector2(14, 168)
    controls.add_theme_color_override("font_color", Color("#e7e5dc"))
    hud.add_child(controls)

    _add_touch_controls()
    _build_cinematic_overlay()

func _build_cinematic_overlay() -> void:
    cutscene_overlay = ColorRect.new()
    cutscene_overlay.color = Color(0.015, 0.018, 0.025, 0.70)
    cutscene_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cutscene_overlay.visible = false
    cutscene_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    hud.add_child(cutscene_overlay)
    var panel := VBoxContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-420, -145)
    panel.custom_minimum_size = Vector2(840, 290)
    panel.add_theme_constant_override("separation", 22)
    cutscene_overlay.add_child(panel)
    cutscene_heading = Label.new()
    cutscene_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    cutscene_heading.add_theme_font_size_override("font_size", 30)
    cutscene_heading.add_theme_color_override("font_color", Color("#d9c58b"))
    panel.add_child(cutscene_heading)
    cutscene_body = Label.new()
    cutscene_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    cutscene_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    cutscene_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    cutscene_body.custom_minimum_size = Vector2(820, 150)
    cutscene_body.add_theme_font_size_override("font_size", 21)
    panel.add_child(cutscene_body)
    cutscene_skip = Button.new()
    cutscene_skip.text = "SKIP BRIEFING"
    cutscene_skip.custom_minimum_size = Vector2(180, 52)
    cutscene_skip.pressed.connect(_skip_cutscene)
    panel.add_child(cutscene_skip)
    extraction_warning = Label.new()
    extraction_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    extraction_warning.add_theme_font_size_override("font_size", 22)
    extraction_warning.add_theme_color_override("font_color", Color("#ffbd83"))
    extraction_warning.set_anchors_preset(Control.PRESET_CENTER_TOP)
    extraction_warning.position = Vector2(-220, 112)
    extraction_warning.custom_minimum_size = Vector2(440, 44)
    extraction_warning.visible = false
    hud.add_child(extraction_warning)

func _play_cutscene(title: String, lines: Array[String], seconds_per_line: float = 2.6) -> void:
    if cutscene_overlay == null:
        return
    if cutscene_tween and cutscene_tween.is_running():
        cutscene_tween.kill()
    cutscene_busy = true
    cutscene_skip_requested = false
    cutscene_heading.text = title
    cutscene_overlay.visible = true
    cutscene_skip.visible = true
    cutscene_body.modulate.a = 0.0
    if camera:
        cutscene_camera_origin = camera.rotation
        if cutscene_camera_tween and cutscene_camera_tween.is_running():
            cutscene_camera_tween.kill()
        cutscene_camera_tween = create_tween()
        cutscene_camera_tween.tween_property(camera, "rotation:y", cutscene_camera_origin.y + 0.14, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        cutscene_camera_tween.tween_property(camera, "rotation:y", cutscene_camera_origin.y - 0.1, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        cutscene_camera_tween.tween_property(camera, "rotation", cutscene_camera_origin, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    cutscene_tween = create_tween()
    for line in lines:
        cutscene_tween.tween_callback(_set_cutscene_line.bind(line))
        cutscene_tween.tween_property(cutscene_body, "modulate:a", 1.0, 0.25)
        cutscene_tween.tween_interval(seconds_per_line)
        cutscene_tween.tween_property(cutscene_body, "modulate:a", 0.0, 0.2)
    cutscene_tween.tween_callback(_finish_cutscene)

func _set_cutscene_line(line: String) -> void:
    cutscene_body.text = line

func _skip_cutscene() -> void:
    cutscene_skip_requested = true
    if cutscene_tween and cutscene_tween.is_running():
        cutscene_tween.kill()
    _finish_cutscene()

func _finish_cutscene() -> void:
    cutscene_overlay.visible = false
    cutscene_busy = false
    cutscene_tween = null
    if cutscene_camera_tween and cutscene_camera_tween.is_running():
        cutscene_camera_tween.kill()
    if camera:
        camera.rotation = cutscene_camera_origin
    cutscene_camera_tween = null
    if extraction_active and extraction_warning:
        extraction_warning.visible = true

func _play_opening_briefing() -> void:
    var lines: Array[String] = [
        "A.S.D. — ANOMALOUS SURVEY DIVISION. FIELD RECORDING 07.",
        "Your hazmat unit is entering a mapped threshold beneath an abandoned service complex.",
        "The material is called HYDRITE. It anchors the local structure. The samples are valuable—and removing them makes this place less stable.",
        "Recover the assigned quota. When the extraction threshold is reached, the level will begin to collapse. Return to the marked door.",
        "Stay with your unit. Trust your instruments. If the radio repeats a message, report it. Do not follow voices that have no signal source.",
        "A.S.D. CONTROL: Your entry window is open. Good luck, operative."
    ]
    _play_cutscene("A.S.D. FIELD BRIEFING", lines, 2.7)

func _play_level_briefing() -> void:
    var lines: Array[String] = [
        "A.S.D. CONTROL: New threshold confirmed. Hydrite readings are stronger deeper inside.",
        "Your suit telemetry is linked. Collect %d Hydrite samples." % required,
        "Warning: each recovered sample weakens the local structure. Reach the quota, then run for extraction."
    ]
    match level_index:
        1:
            lines.append("FIELD NOTE: Service pipes are carrying a pulse that does not match any pump cycle.")
        2:
            lines.append("FIELD NOTE: The water is shallow, but the sonar keeps returning a second set of footsteps.")
        3:
            lines.append("FIELD NOTE: Storefront mannequins are facing the corridor now. They were not facing it on entry.")
        4:
            lines.append("A.S.D. CONTROL: Final threshold. We are receiving your voice twice. Only one signal is coming from your suit.")
    _play_cutscene("THRESHOLD %02d — %s" % [level_index, str(LEVELS[level_index].name)], lines, 2.2)

func _add_touch_controls() -> void:
    var pad := GridContainer.new()
    pad.columns = 3
    pad.position = Vector2(24, 610)
    pad.add_theme_constant_override("h_separation", 6)
    pad.add_theme_constant_override("v_separation", 6)
    hud.add_child(pad)
    _touch_button(pad, "", Vector2.ZERO)
    _touch_button(pad, "▲", Vector2.UP)
    _touch_button(pad, "", Vector2.ZERO)
    _touch_button(pad, "◀", Vector2.LEFT)
    _touch_button(pad, "▼", Vector2.DOWN)
    _touch_button(pad, "▶", Vector2.RIGHT)

    var actions := VBoxContainer.new()
    actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    actions.position = Vector2(-184, -190)
    actions.add_theme_constant_override("separation", 8)
    hud.add_child(actions)
    var sprint_button := Button.new()
    sprint_button.text = "SPRINT"
    sprint_button.custom_minimum_size = Vector2(150, 54)
    sprint_button.button_down.connect(func(): sprinting = true)
    sprint_button.button_up.connect(func(): sprinting = false)
    actions.add_child(sprint_button)
    if game_mode == "neon_breach":
        var shoot_button := Button.new()
        shoot_button.text = "PULSE SHOT"
        shoot_button.custom_minimum_size = Vector2(150, 60)
        shoot_button.pressed.connect(_shoot)
        actions.add_child(shoot_button)
    interact_button = Button.new()
    interact_button.text = "INTERACT"
    interact_button.custom_minimum_size = Vector2(150, 64)
    interact_button.pressed.connect(_interact)
    actions.add_child(interact_button)
    var battery_button := Button.new()
    battery_button.text = "FLASHLIGHT"
    battery_button.custom_minimum_size = Vector2(150, 54)
    battery_button.pressed.connect(_toggle_flashlight)
    actions.add_child(battery_button)

func _touch_button(parent: GridContainer, caption: String, direction: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(58, 54)
    button.button_down.connect(_set_touch_direction.bind(direction, true))
    button.button_up.connect(_set_touch_direction.bind(direction, false))
    parent.add_child(button)

func _set_touch_direction(direction: Vector2, pressed: bool) -> void:
    if direction == Vector2.ZERO:
        return
    if pressed:
        touch_directions[direction] = true
    else:
        touch_directions.erase(direction)
    touch_move = Vector2.ZERO
    for direction_variant in touch_directions.keys():
        var pressed_direction: Vector2 = direction_variant
        touch_move += pressed_direction
    touch_move = touch_move.limit_length()

func _start_level(index: int) -> void:
    level_index = clampi(index, 0, LEVELS.size() - 1)
    collected = 0
    required = 3 if game_mode == "night_shift" or game_mode == "neon_breach" else int(LEVELS[level_index].items)
    monster_count = 3 if game_mode == "night_shift" else (6 if game_mode == "neon_breach" else int(LEVELS[level_index].monsters))
    energy = 100.0
    monster_health.clear()
    exit_unlocked = false
    extraction_active = false
    extraction_timer = 0.0
    stabilizer_charges = 0
    radio_timer = 0.0
    if extraction_warning:
        extraction_warning.visible = false
    game_over = false
    health = 100.0
    stamina = 100.0
    battery = 100.0
    elapsed = 0.0
    touch_directions.clear()
    touch_move = Vector2.ZERO
    for child in viewport.get_children():
        child.queue_free()
    monsters.clear()
    pickups.clear()
    remote_players.clear()
    world = Node3D.new()
    ceiling_lights.clear()
    viewport.add_child(world)
    _build_environment()
    _build_maze()
    _build_player()
    _spawn_items()
    _spawn_monsters()
    _build_exit()
    _refresh_hud()
    if game_mode == "backrooms" and level_index > 0:
        _play_level_briefing()

func _build_environment() -> void:
    var level: Dictionary = LEVELS[level_index]
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    level_environment = env
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(str(level.fog)).darkened(0.25)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(str(level.light)) * 0.32
    env.ambient_light_energy = 0.65
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(str(level.fog))
    env.fog_density = 0.028 + float(level_index) * 0.006
    environment.environment = env
    world.add_child(environment)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-72, -24, 0)
    sun.light_energy = 0.18
    world.add_child(sun)

func _build_maze() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = level_seed + level_index * 7919
    var visited: Dictionary = {Vector2i(1, 1): true}
    var stack: Array[Vector2i] = [Vector2i(1, 1)]
    var dirs: Array[Vector2i] = [Vector2i(2,0), Vector2i(-2,0), Vector2i(0,2), Vector2i(0,-2)]
    while not stack.is_empty():
        var current: Vector2i = stack[-1]
        var options: Array[Vector2i] = []
        for direction in dirs:
            var next := current + direction
            if next.x > 0 and next.y > 0 and next.x < GRID_SIZE - 1 and next.y < GRID_SIZE - 1 and not visited.has(next):
                options.append(next)
        if options.is_empty():
            stack.pop_back()
        else:
            var next_cell: Vector2i = options[rng.randi_range(0, options.size() - 1)]
            visited[next_cell] = true
            visited[current + (next_cell - current) / 2] = true
            stack.append(next_cell)
    walkable_cells.clear()
    for walk_y in range(GRID_SIZE):
        for walk_x in range(GRID_SIZE):
            var walk_cell := Vector2i(walk_x, walk_y)
            if visited.has(walk_cell):
                walkable_cells.append(walk_cell)
    navigation_grid.region = Rect2i(0, 0, GRID_SIZE, GRID_SIZE)
    navigation_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    navigation_grid.update()
    for gy in range(GRID_SIZE):
        for gx in range(GRID_SIZE):
            if not visited.has(Vector2i(gx, gy)):
                navigation_grid.set_point_solid(Vector2i(gx, gy), true)
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            var cell := Vector2i(x, y)
            var center := Vector3(float(x) * TILE, 0, float(y) * TILE)
            if visited.has(cell):
                _add_box(world, center + Vector3(0, -0.18, 0), Vector3(TILE, 0.35, TILE), Color(str(LEVELS[level_index].floor)), true)
                if rng.randf() < 0.11 and cell != Vector2i(1,1):
                    _add_column(center + Vector3(0, 1.4, 0), Color(str(LEVELS[level_index].wall)).darkened(0.2))
                if rng.randf() < 0.13:
                    _add_ceiling_light(center + Vector3(0, 3.1, 0), Color(str(LEVELS[level_index].light)))
                var detail_chance := 0.08 if level_index == 4 else 0.18
                if rng.randf() < detail_chance:
                    _add_level_detail(center, rng)
            else:
                _add_box(world, center + Vector3(0, 1.55, 0), Vector3(TILE, 3.2, TILE), Color(str(LEVELS[level_index].wall)), true)
    # Exterior boundary and ceiling create a complete enclosed environment.
    _add_box(world, Vector3(GRID_SIZE * TILE * 0.5, 3.35, GRID_SIZE * TILE * 0.5), Vector3(GRID_SIZE*TILE, 0.25, GRID_SIZE*TILE), Color(str(LEVELS[level_index].wall)).darkened(0.1), false)
    _add_box(world, Vector3(GRID_SIZE*TILE*0.5, 1.5, -TILE*0.5), Vector3(GRID_SIZE*TILE, 3.2, 0.5), Color(str(LEVELS[level_index].wall)), true)
    _add_box(world, Vector3(-TILE*0.5, 1.5, GRID_SIZE*TILE*0.5), Vector3(0.5, 3.2, GRID_SIZE*TILE), Color(str(LEVELS[level_index].wall)), true)
    _add_box(world, Vector3(GRID_SIZE*TILE-TILE*0.5, 1.5, GRID_SIZE*TILE*0.5), Vector3(0.5, 3.2, GRID_SIZE*TILE), Color(str(LEVELS[level_index].wall)), true)
    _add_box(world, Vector3(GRID_SIZE*TILE*0.5, 1.5, GRID_SIZE*TILE-TILE*0.5), Vector3(GRID_SIZE*TILE, 3.2, 0.5), Color(str(LEVELS[level_index].wall)), true)

func _add_box(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color, solid: bool) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.92
    mesh_instance.material_override = material
    mesh_instance.position = at
    if solid:
        var body := StaticBody3D.new()
        body.position = at
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        body.add_child(collision)
        parent.add_child(body)
        mesh_instance.position = Vector3.ZERO
        body.add_child(mesh_instance)
    else:
        parent.add_child(mesh_instance)

func _add_level_detail(at: Vector3, rng: RandomNumberGenerator) -> void:
    if level_index == 0:
        var stain := MeshInstance3D.new()
        var stain_mesh := BoxMesh.new()
        stain_mesh.size = Vector3(1.8, 0.025, 1.1)
        stain.mesh = stain_mesh
        var stain_mat := StandardMaterial3D.new()
        stain_mat.albedo_color = Color("#81794c")
        stain_mat.roughness = 1.0
        stain.material_override = stain_mat
        stain.position = at + Vector3(0.15, 0.015, -0.2)
        world.add_child(stain)
    elif level_index == 1:
        var pipe_color := Color("#87969a")
        var along_x := rng.randf() > 0.5
        var pipe_size := Vector3(3.2, 0.16, 0.16) if along_x else Vector3(0.16, 0.16, 3.2)
        _add_box(world, at + Vector3(0, 2.65, 0), pipe_size, pipe_color, false)
        _add_box(world, at + Vector3(0, 2.38, 0), Vector3(0.2, 0.35, 0.2), Color("#c2a36a"), false)
    elif level_index == 2:
        var puddle := MeshInstance3D.new()
        var puddle_mesh := BoxMesh.new()
        puddle_mesh.size = Vector3(2.7, 0.035, 2.7)
        puddle.mesh = puddle_mesh
        var water := StandardMaterial3D.new()
        water.albedo_color = Color("#42a7b7")
        water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        water.albedo_color.a = 0.48
        water.roughness = 0.18
        puddle.material_override = water
        puddle.position = at + Vector3(0, 0.025, 0)
        world.add_child(puddle)
    elif level_index == 3:
        var sign_mesh := MeshInstance3D.new()
        var sign_shape := BoxMesh.new()
        sign_shape.size = Vector3(2.2, 0.55, 0.12)
        sign_mesh.mesh = sign_shape
        var sign_mat := StandardMaterial3D.new()
        sign_mat.albedo_color = Color("#d46c9c") if rng.randf() > 0.5 else Color("#6f9bc8")
        sign_mat.emission_enabled = true
        sign_mat.emission = sign_mat.albedo_color * 0.25
        sign_mesh.material_override = sign_mat
        sign_mesh.position = at + Vector3(0, 2.35, -1.55)
        world.add_child(sign_mesh)
    elif level_index == 4:
        var warning := OmniLight3D.new()
        warning.position = at + Vector3(0, 2.6, 0)
        warning.light_color = Color("#ff554c")
        warning.light_energy = 1.2
        warning.omni_range = 5.0
        world.add_child(warning)

func _add_column(at: Vector3, tint: Color) -> void:
    _add_box(world, at, Vector3(0.55, 2.8, 0.55), tint, true)

func _add_ceiling_light(at: Vector3, tint: Color) -> void:
    var fixture := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.4, 0.08, 0.55)
    fixture.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.emission_enabled = true
    mat.emission = tint * 0.65
    fixture.material_override = mat
    fixture.position = at
    world.add_child(fixture)
    var light := OmniLight3D.new()
    light.position = at + Vector3(0, -0.18, 0)
    light.light_color = tint
    light.light_energy = 1.4
    light.omni_range = 8.5
    world.add_child(light)
    ceiling_lights.append(light)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(TILE, 0.2, TILE)
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    collision.shape = capsule
    collision.position.y = 0.88
    player.add_child(collision)
    camera = Camera3D.new()
    camera.position.y = 1.55
    camera.fov = 78.0
    player.add_child(camera)
    var flashlight := SpotLight3D.new()
    flashlight.name = "Flashlight"
    flashlight.position = Vector3(0, 1.42, -0.12)
    flashlight.rotation_degrees.x = -5
    flashlight.light_energy = 2.4
    flashlight.spot_range = 19.0
    flashlight.spot_angle = 34.0
    flashlight.visible = true
    camera.add_child(flashlight)
    world.add_child(player)
    camera.current = true

func _spawn_items() -> void:
    var candidates := walkable_cells.duplicate()
    candidates.erase(Vector2i(1, 1))
    candidates.erase(Vector2i(GRID_SIZE - 2, GRID_SIZE - 2))
    var item_rng := RandomNumberGenerator.new()
    item_rng.seed = level_seed + 200 + level_index
    for i in range(candidates.size() - 1, 0, -1):
        var swap_index := item_rng.randi_range(0, i)
        var swap_cell: Vector2i = candidates[i]
        candidates[i] = candidates[swap_index]
        candidates[swap_index] = swap_cell
    var item_colors: Array[Color] = [Color("#75f2dd"), Color("#66c7d8"), Color("#a0f0ca"), Color("#77d8ff"), Color("#a5e8e2")]
    for i in range(required):
        var cell: Vector2i = candidates[i]
        var item := Area3D.new()
        item.name = "HYDRITE_%02d" % i if game_mode == "backrooms" else "Objective_%d" % i
        item.position = Vector3(float(cell.x)*TILE, 0.75, float(cell.y)*TILE)
        var mesh_instance := MeshInstance3D.new()
        var mesh: Mesh
        if game_mode == "backrooms":
            var crystal := PrismMesh.new()
            crystal.size = Vector3(0.62, 1.05, 0.62)
            mesh = crystal
        else:
            match level_index:
                0:
                    var fuse := CylinderMesh.new()
                    fuse.top_radius = 0.16
                    fuse.bottom_radius = 0.16
                    fuse.height = 0.9
                    mesh = fuse
                1:
                    var tag := BoxMesh.new()
                    tag.size = Vector3(0.75, 0.12, 0.5)
                    mesh = tag
                2:
                    var cell_mesh := CylinderMesh.new()
                    cell_mesh.top_radius = 0.28
                    cell_mesh.bottom_radius = 0.28
                    cell_mesh.height = 0.72
                    mesh = cell_mesh
                3:
                    var fragment := PrismMesh.new()
                    fragment.size = Vector3(0.62, 0.8, 0.62)
                    mesh = fragment
                _:
                    var relay := SphereMesh.new()
                    relay.radius = 0.38
                    relay.height = 0.76
                    mesh = relay
        mesh_instance.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = item_colors[i % item_colors.size()]
        mat.emission_enabled = true
        mat.emission = mat.albedo_color * (1.15 if game_mode == "backrooms" else 0.8)
        mat.metallic = 0.28 if game_mode == "backrooms" else 0.0
        mesh_instance.material_override = mat
        item.add_child(mesh_instance)
        if game_mode == "backrooms":
            var shard_a := MeshInstance3D.new()
            var shard_mesh := PrismMesh.new()
            shard_mesh.size = Vector3(0.26, 0.72, 0.26)
            shard_a.mesh = shard_mesh
            shard_a.position = Vector3(0.27, 0.1, 0.12)
            shard_a.rotation_degrees = Vector3(12, 28, 18)
            shard_a.material_override = mat
            item.add_child(shard_a)
            var shard_light := OmniLight3D.new()
            shard_light.light_color = mat.albedo_color
            shard_light.light_energy = 0.55
            shard_light.omni_range = 3.2
            item.add_child(shard_light)
        var collision := CollisionShape3D.new()
        var sphere := SphereShape3D.new()
        sphere.radius = 1.0
        collision.shape = sphere
        item.add_child(collision)
        item.set_meta("item_id", i)
        item.set_meta("kind", "hydrite")
        item.body_entered.connect(_on_item_collected.bind(i))
        world.add_child(item)
        pickups[i] = item
    if game_mode == "backrooms":
        var supply_types: Array[String] = ["battery", "medkit", "stabilizer"]
        for supply_index in range(2):
            var candidate_index := required + supply_index
            if candidate_index < candidates.size():
                var supply_kind: String = supply_types[(level_index + supply_index) % supply_types.size()]
                _spawn_supply_item(candidates[candidate_index], 100 + supply_index, supply_kind)

func _spawn_supply_item(cell: Vector2i, item_id: int, kind: String) -> void:
    var item := Area3D.new()
    item.name = "SUPPLY_" + kind.to_upper()
    item.position = Vector3(float(cell.x) * TILE, 0.7, float(cell.y) * TILE)
    item.set_meta("item_id", item_id)
    item.set_meta("kind", kind)
    var mesh_instance := MeshInstance3D.new()
    var mesh: Mesh
    var tint := Color("#74e6ff")
    if kind == "battery":
        var battery_mesh := CylinderMesh.new()
        battery_mesh.top_radius = 0.24
        battery_mesh.bottom_radius = 0.24
        battery_mesh.height = 0.62
        mesh = battery_mesh
        tint = Color("#73dfff")
    elif kind == "medkit":
        var med_mesh := BoxMesh.new()
        med_mesh.size = Vector3(0.55, 0.42, 0.55)
        mesh = med_mesh
        tint = Color("#8df0b0")
    else:
        var stabilizer_mesh := PrismMesh.new()
        stabilizer_mesh.size = Vector3(0.5, 0.78, 0.5)
        mesh = stabilizer_mesh
        tint = Color("#e6b6ff")
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.emission_enabled = true
    material.emission = tint * 0.75
    mesh_instance.material_override = material
    item.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.9
    collision.shape = sphere
    item.add_child(collision)
    item.body_entered.connect(_on_item_collected.bind(item_id))
    world.add_child(item)
    pickups[item_id] = item

func _spawn_monsters() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = level_seed + 100 + level_index * 97
    var types := ["STALKER", "CRAWLER", "WATCHER", "HOLLOW", "WARDEN"]
    var spawn_cells := walkable_cells.duplicate()
    spawn_cells.erase(Vector2i(1, 1))
    spawn_cells.erase(Vector2i(GRID_SIZE - 2, GRID_SIZE - 2))
    var safe_spawn_cells: Array[Vector2i] = []
    for spawn_cell in spawn_cells:
        if abs(spawn_cell.x - 1) + abs(spawn_cell.y - 1) > 3:
            safe_spawn_cells.append(spawn_cell)
    spawn_cells = safe_spawn_cells
    for i in range(monster_count):
        var monster := CharacterBody3D.new()
        monster.name = types[(i + level_index) % types.size()]
        var spawn_index := rng.randi_range(0, spawn_cells.size() - 1)
        var cell: Vector2i = spawn_cells[spawn_index]
        spawn_cells.remove_at(spawn_index)
        monster.position = Vector3(float(cell.x)*TILE, 0.1, float(cell.y)*TILE)
        var body_mesh := MeshInstance3D.new()
        var body_shape := CapsuleMesh.new()
        body_shape.radius = 0.48 if monster.name != "CRAWLER" else 0.62
        body_shape.height = 1.9 if monster.name != "CRAWLER" else 0.9
        body_mesh.mesh = body_shape
        body_mesh.position.y = 0.95 if monster.name != "CRAWLER" else 0.45
        var material := StandardMaterial3D.new()
        match monster.name:
            "STALKER": material.albedo_color = Color("#25232d")
            "CRAWLER": material.albedo_color = Color("#36303b")
            "WATCHER": material.albedo_color = Color("#3a1e31")
            "HOLLOW": material.albedo_color = Color("#303c3b")
            _: material.albedo_color = Color("#34333a")
        material.emission_enabled = true
        material.emission = Color("#a53c70") * 0.18
        body_mesh.material_override = material
        monster.add_child(body_mesh)
        var head := MeshInstance3D.new()
        var head_mesh := SphereMesh.new()
        head_mesh.radius = 0.25
        head_mesh.height = 0.5
        head.mesh = head_mesh
        head.position = Vector3(0, 1.85, -0.08)
        var eye_mat := StandardMaterial3D.new()
        eye_mat.albedo_color = Color("#f2d9a0")
        eye_mat.emission_enabled = true
        eye_mat.emission = Color("#f2d9a0") * 0.4
        head.material_override = eye_mat
        monster.add_child(head)
        _add_monster_details(monster)
        var collision := CollisionShape3D.new()
        var capsule := CapsuleShape3D.new()
        capsule.radius = 0.42
        capsule.height = 1.8
        collision.shape = capsule
        collision.position.y = 0.9
        monster.add_child(collision)
        monster.set_meta("monster_id", i)
        world.add_child(monster)
        monsters.append(monster)
        var is_final_boss := game_mode == "neon_breach" and level_index == LEVELS.size() - 1 and monster.name == "WARDEN"
        if is_final_boss:
            monster.scale = Vector3.ONE * 1.55
            monster_health[i] = 8
        else:
            monster_health[i] = 2 if game_mode == "neon_breach" else 1

func _add_monster_details(monster: CharacterBody3D) -> void:
    var eye_material := StandardMaterial3D.new()
    eye_material.albedo_color = Color("#e9e1c5")
    eye_material.emission_enabled = true
    eye_material.emission = Color("#e9d9a2") * 0.75
    if monster.name == "CRAWLER":
        for side in [-1.0, 1.0]:
            for fore_aft in [-1.0, 1.0]:
                var limb := MeshInstance3D.new()
                var limb_mesh := CapsuleMesh.new()
                limb_mesh.radius = 0.11
                limb_mesh.height = 0.95
                limb.mesh = limb_mesh
                limb.position = Vector3(side * 0.48, 0.38, fore_aft * 0.42)
                limb.rotation.z = side * -0.8
                monster.add_child(limb)
    elif monster.name == "STALKER":
        var neck := MeshInstance3D.new()
        var neck_mesh := CylinderMesh.new()
        neck_mesh.top_radius = 0.12
        neck_mesh.bottom_radius = 0.2
        neck_mesh.height = 0.85
        neck.mesh = neck_mesh
        neck.position.y = 1.8
        monster.add_child(neck)
        for side in [-1.0, 1.0]:
            var arm := MeshInstance3D.new()
            var arm_mesh := CapsuleMesh.new()
            arm_mesh.radius = 0.12
            arm_mesh.height = 1.35
            arm.mesh = arm_mesh
            arm.position = Vector3(side * 0.48, 0.72, 0.0)
            arm.rotation.z = side * -0.18
            monster.add_child(arm)
    elif monster.name == "WATCHER":
        var eye := MeshInstance3D.new()
        var eye_mesh := SphereMesh.new()
        eye_mesh.radius = 0.34
        eye_mesh.height = 0.55
        eye.mesh = eye_mesh
        eye.position = Vector3(0, 1.95, -0.32)
        eye.material_override = eye_material
        monster.add_child(eye)
        var pupil := MeshInstance3D.new()
        var pupil_mesh := SphereMesh.new()
        pupil_mesh.radius = 0.12
        pupil_mesh.height = 0.22
        pupil.mesh = pupil_mesh
        pupil.position = Vector3(0, 1.95, -0.58)
        var pupil_material := StandardMaterial3D.new()
        pupil_material.albedo_color = Color("#160f18")
        pupil.material_override = pupil_material
        monster.add_child(pupil)
    elif monster.name == "HOLLOW":
        for rib_index in range(3):
            var rib := MeshInstance3D.new()
            var rib_mesh := TorusMesh.new()
            rib_mesh.inner_radius = 0.25
            rib_mesh.outer_radius = 0.34
            rib.mesh = rib_mesh
            rib.position.y = 0.65 + float(rib_index) * 0.32
            rib.scale = Vector3(1.0, 0.7, 0.65)
            var rib_material := StandardMaterial3D.new()
            rib_material.albedo_color = Color("#8d9a8c")
            rib_material.roughness = 0.9
            rib.material_override = rib_material
            monster.add_child(rib)
    elif monster.name == "WARDEN":
        for side in [-1.0, 1.0]:
            var horn := MeshInstance3D.new()
            var horn_mesh := CylinderMesh.new()
            horn_mesh.top_radius = 0.025
            horn_mesh.bottom_radius = 0.19
            horn_mesh.height = 0.8
            horn.mesh = horn_mesh
            horn.position = Vector3(side * 0.34, 2.0, 0.0)
            horn.rotation.z = side * -0.45
            horn.material_override = eye_material
            monster.add_child(horn)

func _build_exit() -> void:
    exit_node = Node3D.new()
    exit_node.position = Vector3((GRID_SIZE-2)*TILE, 0, (GRID_SIZE-2)*TILE)
    var door := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.5, 2.7, 0.25)
    door.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("#4c5c6c")
    mat.emission_enabled = true
    mat.emission = Color("#55d8ff") * 0.25
    door.material_override = mat
    door.position.y = 1.35
    exit_node.add_child(door)
    var beacon := OmniLight3D.new()
    beacon.position = Vector3(0, 2.7, 0)
    beacon.light_color = Color("#62dfff")
    beacon.light_energy = 1.8
    beacon.omni_range = 8.0
    exit_node.add_child(beacon)
    world.add_child(exit_node)

func _on_item_collected(body: Node3D, item_id: int) -> void:
    if body != player or not pickups.has(item_id):
        return
    var picked_item: Node3D = pickups[item_id]
    var item_kind := str(picked_item.get_meta("kind", "hydrite"))
    picked_item.queue_free()
    pickups.erase(item_id)
    if item_kind != "hydrite":
        match item_kind:
            "battery":
                battery = minf(100.0, battery + 45.0)
                status_label.text = "SUPPLY RECOVERED: FLASHLIGHT CELL +45%"
            "medkit":
                health = minf(100.0, health + 35.0)
                status_label.text = "SUPPLY RECOVERED: SUIT PATCH APPLIED"
            "stabilizer":
                stabilizer_charges += 1
                status_label.text = "SUPPLY RECOVERED: STABILIZER CHARGE +1"
        _refresh_hud()
        if NetworkManager.is_in_room():
            NetworkManager.send_game_event("adv_pickup", {"item": item_id, "level": level_index, "kind": item_kind})
        return
    collected += 1
    _refresh_hud()
    if NetworkManager.is_in_room():
        NetworkManager.send_game_event("adv_pickup", {"item": item_id, "level": level_index, "kind": "hydrite"})
    if game_mode == "backrooms" and collected == 1 and required > 1:
        status_label.text = "SUIT LOG: Hydrite secured. Structural resonance just changed."
    if game_mode == "backrooms" and collected >= required:
        _begin_extraction()

func _begin_extraction() -> void:
    if extraction_active or game_over:
        return
    extraction_active = true
    exit_unlocked = true
    extraction_timer = maxf(26.0, 48.0 - float(level_index) * 4.2) + float(stabilizer_charges) * 8.0
    stabilizer_charges = 0
    extraction_warning.visible = false
    status_label.text = "HYDRITE QUOTA MET — STRUCTURAL FAILURE DETECTED"
    var lines: Array[String] = [
        "A.S.D. CONTROL: Hydrite quota confirmed. Structural integrity is dropping.",
        "The return route is no longer stable. Get to the extraction door. Move now.",
        "OPERATIVE: Control, something is moving in the walls. I can hear it behind the comms.",
        "A.S.D. CONTROL: We hear you. Keep moving. Your signal is breaking up."
    ]
    _play_cutscene("EXTRACTION ORDER — MOVE", lines, 1.7)

func _radio_moment() -> void:
    var messages: Array[String] = [
        "A.S.D. CONTROL: Your compass is drifting. Follow the marked extraction beacon.",
        "SUIT LOG: Audio source detected. Direction cannot be resolved.",
        "OPERATIVE: I passed this junction already. The map says I didn't.",
        "A.S.D. CONTROL: Stay focused. Your team is still on the channel.",
        "SUIT LOG: Hydrite resonance is interfering with spatial readings."
    ]
    if level_index == 2:
        messages.append("SUIT LOG: Water movement detected behind the operative. No contact visible.")
    elif level_index == 3:
        messages.append("OPERATIVE: The shop lights are turning on behind me. One by one.")
    elif level_index == 4:
        messages.append("A.S.D. CONTROL: Do not answer the second voice. It is not on our channel.")
    status_label.text = messages[randi_range(0, messages.size() - 1)]

func _destabilization_failure() -> void:
    game_over = true
    extraction_active = false
    extraction_warning.visible = false
    status_label.text = "THRESHOLD LOST — EXTRACTION WINDOW CLOSED"
    objective_label.text = "The structure shifted before the team reached the exit. A.S.D. has marked the threshold as lost."
    var retry := Button.new()
    retry.text = "RETRY OPERATION"
    retry.position = Vector2(540, 440)
    retry.custom_minimum_size = Vector2(220, 70)
    retry.pressed.connect(_on_retry_pressed.bind(retry))
    hud.add_child(retry)

func _finish_backrooms_level() -> void:
    extraction_active = false
    extraction_warning.visible = false
    if level_index == LEVELS.size() - 1:
        game_over = true
        status_label.text = "A.S.D. EXTRACTION CONFIRMED"
        var lines: Array[String] = [
            "A.S.D. CONTROL: All five thresholds are sealed. Hydrite cargo is secured.",
            "OPERATIVE: Control... there was another voice on our channel. It used my call sign.",
            "A.S.D. CONTROL: We have the recording. Debrief when you are clear.",
            "FIELD REPORT 07: The recovered Hydrite is stable. The signal inside the threshold is not."
        ]
        _play_cutscene("OPERATION HYDRITE — COMPLETE", lines, 2.8)
    else:
        if NetworkManager.is_in_room():
            NetworkManager.send_game_event("adv_level", {"level": level_index + 1})
        _start_level(level_index + 1)

func _interact() -> void:
    if game_over or player == null:
        return
    if player.global_position.distance_to(exit_node.global_position) < 3.5:
        if game_mode == "backrooms" and extraction_active:
            _finish_backrooms_level()
        elif collected >= required and (game_mode != "neon_breach" or monsters.is_empty()):
            if game_mode == "night_shift" or level_index == LEVELS.size() - 1:
                game_over = true
                status_label.text = "MISSION COMPLETE • YOU MADE IT OUT"
                objective_label.text = "The signal is clear. You found the way out."
            else:
                if NetworkManager.is_in_room():
                    NetworkManager.send_game_event("adv_level", {"level": level_index + 1})
                _start_level(level_index + 1)
        else:
            var remaining := "%d more objective item(s)" % (required-collected) if collected < required else "%d threat(s) remaining" % monsters.size()
            status_label.text = "Exit locked • " + remaining
    else:
        status_label.text = "Find the glowing objective items, then return to the exit."

func _shoot() -> void:
    if game_mode != "neon_breach" or shot_cooldown > 0.0 or energy < 8.0 or player == null:
        return
    shot_cooldown = 0.32
    energy -= 8.0
    var origin := camera.global_position
    var destination := origin - camera.global_transform.basis.z * 32.0
    var query := PhysicsRayQueryParameters3D.create(origin, destination)
    query.exclude = [player.get_rid()]
    var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.collider is CharacterBody3D:
        var target: CharacterBody3D = hit.collider
        if monsters.has(target):
            var monster_id := int(target.get_meta("monster_id", -1))
            monster_health[monster_id] = int(monster_health.get(monster_id, 1)) - 1
            status_label.text = "Pulse hit confirmed."
            if int(monster_health[monster_id]) <= 0:
                target.queue_free()
                monsters.erase(target)
                monster_health.erase(monster_id)
                status_label.text = "Threat neutralized • %d remaining" % monsters.size()
                if NetworkManager.is_in_room():
                    NetworkManager.send_game_event("adv_enemy_down", {"monster": monster_id, "level": level_index})
    _refresh_hud()

func _toggle_flashlight() -> void:
    if camera == null:
        return
    var light := camera.get_node_or_null("Flashlight") as SpotLight3D
    if light == null:
        return
    if light.visible:
        light.visible = false
        return
    if battery <= 0:
        status_label.text = "Flashlight battery depleted."
        return
    light.visible = true

func _refresh_hud() -> void:
    var level: Dictionary = LEVELS[level_index]
    var game_title := "THE BACKROOMS" if game_mode == "backrooms" else ("NIGHT SHIFT: BLACKOUT" if game_mode == "night_shift" else "NEON BREACH")
    level_label.text = "%s  •  %s" % [game_title, level.name]
    var objective := str(level.objective)
    if game_mode == "night_shift": objective = "Restore 3 emergency breakers and reach the exit."
    if game_mode == "neon_breach": objective = "Collect 3 energy cores and clear the arena threats."
    if game_mode == "backrooms":
        var phase_text := "EXTRACTION RUN" if extraction_active else "HYDRITE RECOVERY"
        objective_label.text = "%s\nHYDRITE %d / %d  •  %s" % [level.subtitle, collected, required, phase_text]
        if extraction_active and extraction_warning:
            extraction_warning.text = "STRUCTURE COLLAPSING  •  %.1f SECONDS" % extraction_timer
    else:
        objective_label.text = "%s\n%s  %d / %d" % [level.subtitle, objective, collected, required]
    if game_mode == "neon_breach":
        health_label.text = "Condition %d%%   Stamina %d%%   Pulse Energy %d%%" % [int(health), int(stamina), int(energy)]
    else:
        health_label.text = "A.S.D. HAZMAT 07  •  Condition %d%%   Stamina %d%%   Battery %d%%" % [int(health), int(stamina), int(battery)]
    if status_label.text.is_empty():
        status_label.text = "Explore carefully. Listen for movement."

func _process(delta: float) -> void:
    if player == null or game_over:
        return
    if cutscene_busy:
        return
    elapsed += delta
    if extraction_active:
        extraction_timer -= delta
        radio_timer += delta
        if extraction_timer <= 0.0:
            _destabilization_failure()
            return
        if radio_timer >= 9.0:
            radio_timer = 0.0
            _radio_moment()
        if extraction_warning:
            extraction_warning.text = "STRUCTURE COLLAPSING  •  %.1f SECONDS" % extraction_timer
        if camera:
            camera.fov = 78.0 + sin(elapsed * 5.2) * 1.4 + (2.0 if extraction_timer < 10.0 else 0.0)
            camera.rotation.z = sin(elapsed * 3.4) * 0.012
        if level_environment:
            var collapse_ratio := 1.0 - clampf(extraction_timer / 48.0, 0.0, 1.0)
            level_environment.fog_density = 0.028 + float(level_index) * 0.006 + collapse_ratio * 0.018
        for light_index in range(ceiling_lights.size()):
            if is_instance_valid(ceiling_lights[light_index]):
                ceiling_lights[light_index].light_energy = 1.25 + sin(elapsed * 6.0 + float(light_index)) * 0.16
    elif camera:
        camera.fov = lerpf(camera.fov, 78.0, delta * 2.0)
        camera.rotation.z = lerpf(camera.rotation.z, 0.0, delta * 3.0)
    hud_timer += delta
    if hud_timer >= 0.25:
        hud_timer = 0.0
        _refresh_hud()
    _move_player(delta)
    _update_monsters(delta)
    for pickup_variant in pickups.values():
        if is_instance_valid(pickup_variant):
            var pickup := pickup_variant as Node3D
            pickup.rotation.y += delta * 0.8
            pickup.position.y = 0.75 + sin(elapsed * 2.1 + float(pickup.get_meta("item_id", 0))) * 0.12
    var flashlight := camera.get_node_or_null("Flashlight") as SpotLight3D
    if flashlight and flashlight.visible:
        battery = maxf(0.0, battery - delta * 0.12)
    energy = minf(100.0, energy + delta * 5.0)
    shot_cooldown = maxf(0.0, shot_cooldown - delta)
    sync_timer += delta
    if NetworkManager.is_in_room() and sync_timer >= 0.12:
        sync_timer = 0.0
        NetworkManager.send_game_event("adv_player", {"level": level_index, "x": player.position.x, "y": player.position.y, "z": player.position.z, "yaw": look_yaw})

func _move_player(delta: float) -> void:
    var input_vector := touch_move
    input_vector.x += Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    input_vector.y += Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    if Input.is_key_pressed(KEY_W): input_vector.y -= 1.0
    if Input.is_key_pressed(KEY_S): input_vector.y += 1.0
    if Input.is_key_pressed(KEY_A): input_vector.x -= 1.0
    if Input.is_key_pressed(KEY_D): input_vector.x += 1.0
    input_vector = input_vector.limit_length()
    var direction := (player.transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
    var wants_sprint := sprinting or Input.is_key_pressed(KEY_SHIFT)
    var speed := 5.0 if wants_sprint and stamina > 1.0 else 3.2
    if wants_sprint and input_vector.length() > 0.1:
        stamina = maxf(0.0, stamina - delta * 23.0)
    else:
        stamina = minf(100.0, stamina + delta * 12.0)
    player.velocity.x = direction.x * speed
    player.velocity.z = direction.z * speed
    player.velocity.y -= 18.0 * delta
    player.move_and_slide()

func _update_monsters(delta: float) -> void:
    for monster in monsters:
        if not is_instance_valid(monster):
            continue
        var offset := player.global_position - monster.global_position
        var distance := Vector2(offset.x, offset.z).length()
        if distance < 17.0:
            var from_cell := Vector2i(roundi(monster.position.x / TILE), roundi(monster.position.z / TILE))
            var target_cell := Vector2i(roundi(player.position.x / TILE), roundi(player.position.z / TILE))
            var route := navigation_grid.get_id_path(from_cell, target_cell)
            var waypoint := player.global_position
            if route.size() > 1:
                waypoint = Vector3(float(route[1].x) * TILE, monster.global_position.y, float(route[1].y) * TILE)
            var direction := Vector3(waypoint.x - monster.global_position.x, 0, waypoint.z - monster.global_position.z).normalized()
            var monster_speed := float(LEVELS[level_index].speed)
            if extraction_active:
                monster_speed *= 1.28
            if monster.name == "CRAWLER": monster_speed *= 0.78
            elif monster.name == "WATCHER" and distance > 10.0: monster_speed = 0.0
            elif monster.name == "STALKER": monster_speed *= 1.12
            elif monster.name == "WARDEN": monster_speed *= 1.18
            monster.velocity.x = direction.x * monster_speed
            monster.velocity.z = direction.z * monster_speed
            monster.velocity.y -= 18.0 * delta
            monster.move_and_slide()
            monster.look_at(Vector3(waypoint.x, monster.global_position.y, waypoint.z))
            if distance < 1.35:
                health = maxf(0.0, health - delta * 22.0)
                status_label.text = "A creature is close! Break line of sight and move away."
                if health <= 0.0:
                    _caught()
        else:
            monster.velocity = Vector3.ZERO

func _caught() -> void:
    game_over = true
    status_label.text = "CAUGHT • TRY THE LEVEL AGAIN"
    objective_label.text = "Your run has ended. Restart this level to try another route."
    var retry := Button.new()
    retry.text = "RETRY LEVEL"
    retry.position = Vector2(540, 440)
    retry.custom_minimum_size = Vector2(200, 70)
    retry.pressed.connect(_on_retry_pressed.bind(retry))
    hud.add_child(retry)

func _on_retry_pressed(retry_button: Button) -> void:
    retry_button.queue_free()
    _start_level(level_index)

func _on_network_event(peer_id: int, event_name: String, payload: Dictionary) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    if event_name == "adv_player" and int(payload.get("level", -1)) == level_index:
        if not remote_players.has(peer_id):
            var avatar := MeshInstance3D.new()
            var mesh := CapsuleMesh.new()
            mesh.radius = 0.36
            mesh.height = 1.7
            avatar.mesh = mesh
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color("#42d9ff")
            avatar.material_override = mat
            world.add_child(avatar)
            remote_players[peer_id] = avatar
        var remote: MeshInstance3D = remote_players[peer_id]
        remote.position = Vector3(float(payload.get("x",0.0)), 0.9, float(payload.get("z",0.0)))
        remote.rotation.y = float(payload.get("yaw",0.0))
    elif event_name == "adv_pickup" and int(payload.get("level",-1)) == level_index:
        var item_id := int(payload.get("item",-1))
        if pickups.has(item_id):
            var remote_pickup: Node3D = pickups[item_id]
            var remote_kind := str(payload.get("kind", remote_pickup.get_meta("kind", "hydrite")))
            remote_pickup.queue_free()
            pickups.erase(item_id)
            if remote_kind == "battery":
                battery = minf(100.0, battery + 45.0)
            elif remote_kind == "medkit":
                health = minf(100.0, health + 35.0)
            elif remote_kind == "stabilizer":
                stabilizer_charges += 1
            else:
                collected += 1
            _refresh_hud()
            if game_mode == "backrooms" and collected >= required:
                _begin_extraction()
    elif event_name == "adv_enemy_down" and int(payload.get("level",-1)) == level_index:
        var defeated_id := int(payload.get("monster", -1))
        for monster in monsters.duplicate():
            if int(monster.get_meta("monster_id", -2)) == defeated_id:
                monster.queue_free()
                monsters.erase(monster)
                monster_health.erase(defeated_id)
                break
    elif event_name == "adv_level":
        var target := int(payload.get("level", level_index))
        if target > level_index and target < LEVELS.size():
            _start_level(target)

func _unhandled_input(event: InputEvent) -> void:
    if cutscene_busy or game_over:
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            look_dragging = true
        else:
            look_dragging = false
    elif event is InputEventScreenDrag and look_dragging:
        _apply_look(event.relative)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        look_dragging = event.pressed
    elif event is InputEventMouseMotion and look_dragging:
        _apply_look(event.relative)

func _apply_look(relative: Vector2) -> void:
    look_yaw -= relative.x * 0.003
    look_pitch = clampf(look_pitch - relative.y * 0.003, -1.15, 1.15)
    if player:
        player.rotation.y = look_yaw
        camera.rotation.x = look_pitch
