extends Control

signal back_requested

const Catalog = preload("res://scripts/game_catalog.gd")
var world_id := "pizza3d"
var world_data: Dictionary = {}
var cash := 0.0
var lifetime := 0.0
var rebirths := 0
var owned: Array[int] = [0, 0, 0, 0, 0, 0]
var income_timer := 0.0
var world_view: SubViewport
var scene_root: Node3D
var camera_rig: Node3D
var world_camera: Camera3D
var camera_distance := 22.0
var camera_dragging := false
var last_pointer := Vector2.ZERO
var active_touches: Dictionary = {}
var pinch_distance := 0.0
var upgrade_labels: Array[Label] = []
var upgrade_buttons: Array[Button] = []
var cash_label: Label
var income_label: Label
var upgrade_list: VBoxContainer
var tap_button: Button
var rebirth_button: Button

func _ready() -> void:
    for data in Catalog.WORLDS_3D:
        if data.id == world_id:
            world_data = data
            break
    _load_save()
    _build_view()
    _build_ui()
    _refresh_ui()
    _apply_camera()
    set_process(true)

func _load_save() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://pixel_mix_tycoons.cfg") == OK:
        var section := world_id
        cash = float(cfg.get_value(section, "cash", 0.0))
        lifetime = float(cfg.get_value(section, "lifetime", 0.0))
        rebirths = int(cfg.get_value(section, "rebirths", 0))
        var saved: Array = cfg.get_value(section, "owned", [0,0,0,0,0,0])
        for i in range(mini(6, saved.size())):
            owned[i] = int(saved[i])

func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.load("user://pixel_mix_tycoons.cfg")
    cfg.set_value(world_id, "cash", cash)
    cfg.set_value(world_id, "lifetime", lifetime)
    cfg.set_value(world_id, "rebirths", rebirths)
    cfg.set_value(world_id, "owned", owned)
    cfg.save("user://pixel_mix_tycoons.cfg")

func _build_view() -> void:
    var container := SubViewportContainer.new()
    container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    container.stretch = true
    add_child(container)
    world_view = SubViewport.new()
    world_view.size = Vector2i(1200, 800)
    world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    world_view.handle_input_locally = false
    container.add_child(world_view)

    scene_root = Node3D.new()
    world_view.add_child(scene_root)
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color("#20204a")
    sky_material.sky_horizon_color = Color("#8a6bb5")
    sky.sky_material = sky_material
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#b8b4d6")
    world.environment = environment
    scene_root.add_child(world)

    camera_rig = Node3D.new()
    camera_rig.name = "CameraRig"
    camera_rig.position = Vector3(0, 0.8, 0)
    camera_rig.rotation = Vector3(deg_to_rad(-24.0), deg_to_rad(35.0), 0.0)
    scene_root.add_child(camera_rig)
    world_camera = Camera3D.new()
    world_camera.name = "WorldCamera"
    world_camera.fov = 55.0
    world_camera.near = 0.1
    world_camera.far = 250.0
    camera_rig.add_child(world_camera)
    world_camera.current = true

    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-55, -35, 0)
    light.light_energy = 1.5
    scene_root.add_child(light)

    var ground := MeshInstance3D.new()
    var ground_mesh := PlaneMesh.new()
    ground_mesh.size = Vector2(28, 28)
    ground.mesh = ground_mesh
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color("#314b48") if world_id == "farm3d" else Color("#28243d")
    ground_mat.roughness = 0.95
    ground.material_override = ground_mat
    scene_root.add_child(ground)

    var core := MeshInstance3D.new()
    var core_mesh := SphereMesh.new()
    core_mesh.radius = 1.25
    core_mesh.height = 2.5
    core.mesh = core_mesh
    var core_mat := StandardMaterial3D.new()
    core_mat.albedo_color = world_data.get("color", Color("#3df2ff"))
    core_mat.emission_enabled = true
    core_mat.emission = core_mat.albedo_color * 0.35
    core.material_override = core_mat
    core.position = Vector3(0, 1.25, 0)
    scene_root.add_child(core)

    for i in range(6):
        var marker := MeshInstance3D.new()
        var marker_mesh := CylinderMesh.new()
        marker_mesh.top_radius = 0.8
        marker_mesh.bottom_radius = 1.0
        marker_mesh.height = 0.35
        marker.mesh = marker_mesh
        var marker_mat := StandardMaterial3D.new()
        marker_mat.albedo_color = Color("#ffb43a")
        marker.material_override = marker_mat
        var angle := TAU * float(i) / 6.0
        marker.position = Vector3(cos(angle) * 5.0, 0.2, sin(angle) * 5.0)
        scene_root.add_child(marker)
        _add_building(i, marker.position + Vector3(0, 0.5, 0))

func _add_building(index: int, at: Vector3) -> void:
    var group := Node3D.new()
    group.position = at
    scene_root.add_child(group)
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(1.2 + index * 0.15, 1.0 + index * 0.35, 1.2 + index * 0.15)
    mesh_instance.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = world_data.get("color", Color("#3df2ff")).lerp(Color("#f4eeff"), float(index) * 0.08)
    mat.metallic = 0.15
    mesh_instance.material_override = mat
    mesh_instance.position.y = box.size.y / 2.0
    group.add_child(mesh_instance)
    group.scale = Vector3.ONE * (0.001 if owned[index] == 0 else 1.0 + minf(0.6, owned[index] * 0.05))
    group.name = "Building_%d" % index

func _build_ui() -> void:
    var panel := PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
    panel.offset_left = 12
    panel.offset_top = 12
    panel.offset_right = -12
    panel.offset_bottom = 176
    add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)

    var top := HBoxContainer.new()
    column.add_child(top)
    var back := Button.new()
    back.text = "← ARCADE"
    back.pressed.connect(func(): _save(); back_requested.emit())
    top.add_child(back)
    var title := Label.new()
    title.text = "%s  %s" % [world_data.get("icon", "🌌"), world_data.get("name", "3D World")]
    title.add_theme_font_size_override("font_size", 22)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(title)

    cash_label = Label.new()
    cash_label.add_theme_font_size_override("font_size", 22)
    cash_label.add_theme_color_override("font_color", Color("#ffb43a"))
    column.add_child(cash_label)
    income_label = Label.new()
    column.add_child(income_label)

    var buttons := HBoxContainer.new()
    column.add_child(buttons)
    tap_button = Button.new()
    tap_button.text = str(world_data.get("tap", "TAP"))
    tap_button.custom_minimum_size = Vector2(170, 46)
    tap_button.pressed.connect(_tap_income)
    buttons.add_child(tap_button)
    rebirth_button = Button.new()
    rebirth_button.text = "REBIRTH"
    rebirth_button.pressed.connect(_rebirth)
    buttons.add_child(rebirth_button)

    var upgrades_panel := PanelContainer.new()
    upgrades_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    upgrades_panel.offset_left = 12
    upgrades_panel.offset_top = -190
    upgrades_panel.offset_right = -12
    upgrades_panel.offset_bottom = -12
    add_child(upgrades_panel)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    upgrades_panel.add_child(scroll)
    upgrade_list = VBoxContainer.new()
    upgrade_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(upgrade_list)
    upgrade_labels.clear()
    upgrade_buttons.clear()
    for i in range(6):
        var row := HBoxContainer.new()
        upgrade_list.add_child(row)
        var label := Label.new()
        label.text = "%s  •  Owned: %d" % [world_data.buildings[i], owned[i]]
        upgrade_labels.append(label)
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(label)
        var buy := Button.new()
        buy.text = "BUY  %s%s" % [world_data.get("currency", "$"), _format(_cost(i))]
        upgrade_buttons.append(buy)
        buy.pressed.connect(_buy.bind(i))
        row.add_child(buy)

func _cost(index: int) -> float:
    return 25.0 * pow(1.65, owned[index]) * pow(2.0, rebirths)

func _total_owned() -> int:
    var total := 0
    for count in owned:
        total += count
    return total

func _income_per_second() -> float:
    var total := 0.0
    for i in range(6):
        total += owned[i] * (i + 1) * 0.8
    return total * pow(2.0, rebirths)

func _tap_income() -> void:
    var amount := (1.0 + _total_owned() * 0.2) * pow(2.0, rebirths)
    cash += amount
    lifetime += amount
    _refresh_ui()
    _save()

func _buy(index: int) -> void:
    var price := _cost(index)
    if cash < price:
        return
    cash -= price
    owned[index] += 1
    var group := scene_root.get_node_or_null("Building_%d" % index) as Node3D
    if group:
        group.scale = Vector3.ONE * (1.0 + minf(0.6, owned[index] * 0.05))
    _refresh_ui()
    _save()

func _rebirth() -> void:
    var threshold := 2000.0 * pow(5.0, rebirths)
    if lifetime < threshold:
        return
    rebirths += 1
    cash = 0
    lifetime = 0
    owned = [0, 0, 0, 0, 0, 0]
    for i in range(6):
        var group := scene_root.get_node_or_null("Building_%d" % i) as Node3D
        if group:
            group.scale = Vector3.ONE * 0.001
    _refresh_ui()
    _save()

func _change_zoom(amount: float) -> void:
    camera_distance = clampf(camera_distance + amount, 12.0, 38.0)
    _apply_camera()

func _apply_camera() -> void:
    if not is_instance_valid(world_camera):
        return
    world_camera.position = Vector3(0.0, camera_distance * 0.42, camera_distance)
    world_camera.look_at(camera_rig.global_position, Vector3.UP)

func _is_world_area(position: Vector2) -> bool:
    return position.y > 185.0 and position.y < size.y - 205.0

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var touch_id: int = event.index
        if event.pressed:
            if _is_world_area(event.position):
                active_touches[touch_id] = event.position
                if active_touches.size() == 1:
                    camera_dragging = true
                    last_pointer = event.position
                elif active_touches.size() == 2:
                    var points: Array = active_touches.values()
                    pinch_distance = points[0].distance_to(points[1])
                    camera_dragging = false
        else:
            active_touches.erase(touch_id)
            camera_dragging = active_touches.size() == 1
            if camera_dragging:
                var remaining: Array = active_touches.values()
                last_pointer = remaining[0]
            else:
                pinch_distance = 0.0
    elif event is InputEventScreenDrag:
        if active_touches.has(event.index):
            var old_distance: float = pinch_distance
            active_touches[event.index] = event.position
            if active_touches.size() >= 2:
                var points: Array = active_touches.values()
                var new_distance: float = points[0].distance_to(points[1])
                if old_distance > 0.0:
                    _change_zoom((old_distance - new_distance) * 0.035)
                pinch_distance = new_distance
            else:
                _orbit_camera(event.position - last_pointer)
                last_pointer = event.position
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed and _is_world_area(event.position):
                camera_dragging = true
                last_pointer = event.position
            elif not event.pressed:
                camera_dragging = false
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _change_zoom(-1.5)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _change_zoom(1.5)
    elif event is InputEventMouseMotion and camera_dragging and active_touches.is_empty():
        _orbit_camera(event.position - last_pointer)
        last_pointer = event.position

func _orbit_camera(movement: Vector2) -> void:
    if not is_instance_valid(camera_rig):
        return
    camera_rig.rotation.y -= movement.x * 0.009
    camera_rig.rotation.x = clampf(camera_rig.rotation.x - movement.y * 0.007, deg_to_rad(-55.0), deg_to_rad(18.0))

func _process(delta: float) -> void:
    if is_instance_valid(world_view) and size.x > 1.0 and size.y > 1.0:
        var target_size := Vector2i(maxi(1, roundi(size.x * 1.25)), maxi(1, roundi(size.y * 1.25)))
        if world_view.size != target_size:
            world_view.size = target_size
    income_timer += delta
    if income_timer >= 1.0:
        var step := income_timer
        income_timer = 0
        var gain := _income_per_second() * step
        cash += gain
        lifetime += gain
        _refresh_ui()

func _refresh_ui() -> void:
    if not is_instance_valid(cash_label):
        return
    cash_label.text = "%s%s    •    Rebirths: %d" % [world_data.get("currency", "$"), _format(cash), rebirths]
    income_label.text = "Income: %s%.1f / sec    •    Lifetime earned: %s" % [world_data.get("currency", "$"), _income_per_second(), _format(lifetime)]
    rebirth_button.text = "REBIRTH (need %s%s)" % [world_data.get("currency", "$"), _format(2000.0 * pow(5.0, rebirths))]
    rebirth_button.disabled = lifetime < 2000.0 * pow(5.0, rebirths)
    for i in range(mini(6, upgrade_labels.size())):
        upgrade_labels[i].text = "%s  •  Owned: %d" % [world_data.buildings[i], owned[i]]
        upgrade_buttons[i].text = "BUY  %s%s" % [world_data.get("currency", "$"), _format(_cost(i))]
        upgrade_buttons[i].disabled = cash < _cost(i)

func _format(value: float) -> String:
    if value >= 1000000:
        return "%.2fM" % (value / 1000000.0)
    if value >= 1000:
        return "%.1fK" % (value / 1000.0)
    return str(int(value))
