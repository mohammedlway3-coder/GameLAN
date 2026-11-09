extends Control

signal back_requested

const Catalog = preload("res://scripts/game_catalog.gd")
var world_id := "pizza3d"
var world_data: Dictionary = {}
var custom_world_data: Dictionary = {}
var cash := 0.0
var lifetime := 0.0
var rebirths := 0
var level := 1
var xp := 0.0
var visitors := 0
var guest_happiness := 75.0
var guest_hunger := 25.0
var guest_thirst := 20.0
var guest_tiredness := 15.0
var guest_restroom_need := 10.0
var park_cleanliness := 90.0
var mission_claimed := false
var guest_spawn_timer := 0.0
var entry_fee := 5.0
var service_counts: Array[int] = [0, 0, 0, 0, 0]
var guest_nodes: Array[Dictionary] = []
var owned: Array[int] = [0, 0, 0, 0, 0, 0]
var income_timer := 0.0
var world_view: SubViewport
var scene_root: Node3D
var camera_rig: Node3D
var world_camera: Camera3D
var camera_distance := 26.0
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
var park_stats_label: Label
var level_label: Label
var guest_stats_label: Label
var fee_slider: HSlider
var fee_label: Label
var mission_label: Label
var mission_button: Button
var service_buttons: Array[Button] = []
var service_labels: Array[Label] = []
var service_visuals: Array[Node3D] = []
var camera_reset_button: Button

func _ready() -> void:
    if not custom_world_data.is_empty():
        world_data = custom_world_data
    else:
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
        level = int(cfg.get_value(section, "level", 1))
        xp = float(cfg.get_value(section, "xp", 0.0))
        entry_fee = float(cfg.get_value(section, "entry_fee", 5.0))
        mission_claimed = bool(cfg.get_value(section, "mission_claimed", false))
        park_cleanliness = float(cfg.get_value(section, "cleanliness", 90.0))
        guest_happiness = float(cfg.get_value(section, "guest_happiness", 75.0))
        guest_hunger = float(cfg.get_value(section, "guest_hunger", 25.0))
        guest_thirst = float(cfg.get_value(section, "guest_thirst", 20.0))
        guest_tiredness = float(cfg.get_value(section, "guest_tiredness", 15.0))
        guest_restroom_need = float(cfg.get_value(section, "guest_restroom_need", 10.0))
        var saved_services: Array = cfg.get_value(section, "services", [0, 0, 0, 0, 0])
        for i in range(mini(5, saved_services.size())):
            service_counts[i] = int(saved_services[i])
        var saved: Array = cfg.get_value(section, "owned", [0,0,0,0,0,0])
        for i in range(mini(6, saved.size())):
            owned[i] = int(saved[i])

func _save() -> void:
    var cfg := ConfigFile.new()
    cfg.load("user://pixel_mix_tycoons.cfg")
    cfg.set_value(world_id, "cash", cash)
    cfg.set_value(world_id, "lifetime", lifetime)
    cfg.set_value(world_id, "rebirths", rebirths)
    cfg.set_value(world_id, "level", level)
    cfg.set_value(world_id, "xp", xp)
    cfg.set_value(world_id, "entry_fee", entry_fee)
    cfg.set_value(world_id, "mission_claimed", mission_claimed)
    cfg.set_value(world_id, "cleanliness", park_cleanliness)
    cfg.set_value(world_id, "guest_happiness", guest_happiness)
    cfg.set_value(world_id, "guest_hunger", guest_hunger)
    cfg.set_value(world_id, "guest_thirst", guest_thirst)
    cfg.set_value(world_id, "guest_tiredness", guest_tiredness)
    cfg.set_value(world_id, "guest_restroom_need", guest_restroom_need)
    cfg.set_value(world_id, "services", service_counts)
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
    var sky_color: Color = world_data.get("sky_color", Color("#20204a"))
    sky_material.sky_top_color = sky_color.darkened(0.28)
    sky_material.sky_horizon_color = sky_color.lightened(0.12)
    sky.sky_material = sky_material
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#b8b4d6")
    world.environment = environment
    scene_root.add_child(world)

    camera_rig = Node3D.new()
    camera_rig.name = "CameraRig"
    camera_rig.position = Vector3(0, 0.8, 0)
    camera_rig.rotation = Vector3(deg_to_rad(-29.0), deg_to_rad(45.0), 0.0)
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
    ground_mesh.size = Vector2(44, 44)
    ground.mesh = ground_mesh
    var ground_mat := StandardMaterial3D.new()
    match world_id:
        "farm3d": ground_mat.albedo_color = Color("#456344")
        "pizza3d": ground_mat.albedo_color = Color("#69463b")
        "space3d": ground_mat.albedo_color = Color("#1d2548")
        "park3d": ground_mat.albedo_color = Color("#48734d")
        "robot3d": ground_mat.albedo_color = Color("#35465a")
        _: ground_mat.albedo_color = world_data.get("ground_color", Color("#28243d"))
    if world_data.has("ground_color"):
        ground_mat.albedo_color = world_data.ground_color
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

    var path_ring := MeshInstance3D.new()
    var path_mesh := TorusMesh.new()
    path_mesh.inner_radius = 5.8
    path_mesh.outer_radius = 6.5
    path_mesh.rings = 8
    path_mesh.ring_segments = 48
    path_ring.mesh = path_mesh
    path_ring.position.y = 0.08
    var path_mat := StandardMaterial3D.new()
    path_mat.albedo_color = Color("#d4c9ae")
    path_ring.material_override = path_mat
    scene_root.add_child(path_ring)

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
    for service_index in range(5):
        for ordinal in range(service_counts[service_index]):
            _add_service_building(service_index, ordinal)
    _rebuild_guest_visuals()

func _add_building(index: int, at: Vector3) -> void:
    var group := Node3D.new()
    group.position = at
    scene_root.add_child(group)
    if world_data.has("recipes"):
        _add_custom_building_parts(group, index)
        group.scale = Vector3.ONE * (0.001 if owned[index] == 0 else 1.0 + minf(0.6, owned[index] * 0.05))
        group.name = "Building_%d" % index
        return
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(1.2 + index * 0.15, 1.0 + index * 0.35, 1.2 + index * 0.15)
    if world_id == "park3d":
        if index == 0:
            var ride := CylinderMesh.new()
            ride.top_radius = 0.18
            ride.bottom_radius = 0.18
            ride.height = 3.0
            mesh_instance.mesh = ride
        elif index == 1:
            var wheel := TorusMesh.new()
            wheel.inner_radius = 0.85
            wheel.outer_radius = 1.0
            mesh_instance.mesh = wheel
            mesh_instance.rotation.x = deg_to_rad(90.0)
        elif index == 2:
            var coaster := BoxMesh.new()
            coaster.size = Vector3(2.4, 0.25, 1.0)
            mesh_instance.mesh = coaster
        else:
            mesh_instance.mesh = box
    else:
        mesh_instance.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = world_data.get("color", Color("#3df2ff")).lerp(Color("#f4eeff"), float(index) * 0.08)
    mat.metallic = 0.15
    mesh_instance.material_override = mat
    mesh_instance.position.y = box.size.y / 2.0
    if world_id == "park3d" and index == 0:
        mesh_instance.position.y = 1.5
    elif world_id == "park3d" and index == 1:
        mesh_instance.position.y = 1.1
    group.add_child(mesh_instance)
    _add_world_details(group, index, box.size)
    group.scale = Vector3.ONE * (0.001 if owned[index] == 0 else 1.0 + minf(0.6, owned[index] * 0.05))
    group.name = "Building_%d" % index

func _add_custom_building_parts(parent: Node3D, building_index: int) -> void:
    var recipes: Array = world_data.get("recipes", [])
    if building_index < 0 or building_index >= recipes.size():
        return
    var recipe: Array = recipes[building_index]
    for part_variant in recipe:
        if not (part_variant is Array) or part_variant.size() < 8:
            continue
        var part: Array = part_variant
        var part_type := str(part[0])
        var width := maxf(0.1, float(part[1]))
        var height := maxf(0.1, float(part[2]))
        var depth := maxf(0.1, float(part[3]))
        var mesh: Mesh
        match part_type:
            "b":
                var box := BoxMesh.new()
                box.size = Vector3(width, height, depth)
                mesh = box
            "s":
                var sphere := SphereMesh.new()
                sphere.radius = maxf(width, depth) * 0.5
                sphere.height = maxf(height, sphere.radius * 2.0)
                mesh = sphere
            "c":
                var cylinder := CylinderMesh.new()
                cylinder.top_radius = width
                cylinder.bottom_radius = depth
                cylinder.height = height
                mesh = cylinder
            "k":
                var capsule := CapsuleMesh.new()
                capsule.radius = maxf(width, depth) * 0.5
                capsule.height = maxf(height, capsule.radius * 2.0)
                mesh = capsule
            _:
                continue
        var piece := MeshInstance3D.new()
        piece.mesh = mesh
        piece.position = Vector3(float(part[4]), float(part[5]), float(part[6]))
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(str(part[7]))
        material.metallic = 0.12
        piece.material_override = material
        parent.add_child(piece)

func _add_detail_piece(parent: Node3D, mesh: Mesh, at: Vector3, tint: Color, rotation_value: Vector3 = Vector3.ZERO) -> void:
    var piece := MeshInstance3D.new()
    piece.mesh = mesh
    piece.position = at
    piece.rotation_degrees = rotation_value
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.metallic = 0.12
    piece.material_override = material
    parent.add_child(piece)

func _add_world_details(parent: Node3D, index: int, base_size: Vector3) -> void:
    var bright := Color("#ffb43a")
    var pale := Color("#f4eeff")
    if world_id == "pizza3d":
        var oven := CylinderMesh.new()
        oven.top_radius = 0.36
        oven.bottom_radius = 0.42
        oven.height = 0.9
        _add_detail_piece(parent, oven, Vector3(0.0, 1.05, 0.65), Color("#e0473a"))
        var chimney := CylinderMesh.new()
        chimney.top_radius = 0.12
        chimney.bottom_radius = 0.16
        chimney.height = 0.9
        _add_detail_piece(parent, chimney, Vector3(0.35, 1.65, -0.25), pale)
        var sign_mesh := BoxMesh.new()
        sign_mesh.size = Vector3(0.9, 0.35, 0.08)
        _add_detail_piece(parent, sign_mesh, Vector3(0.0, base_size.y + 0.35, 0.68), bright)
    elif world_id == "farm3d":
        var roof_left := BoxMesh.new()
        roof_left.size = Vector3(1.0, 0.16, 1.5)
        _add_detail_piece(parent, roof_left, Vector3(-0.28, base_size.y + 0.28, 0.0), Color("#b84a36"), Vector3(0, 0, -28))
        var roof_right := BoxMesh.new()
        roof_right.size = Vector3(1.0, 0.16, 1.5)
        _add_detail_piece(parent, roof_right, Vector3(0.28, base_size.y + 0.28, 0.0), Color("#b84a36"), Vector3(0, 0, 28))
        var silo := CylinderMesh.new()
        silo.top_radius = 0.32
        silo.bottom_radius = 0.32
        silo.height = 1.35
        _add_detail_piece(parent, silo, Vector3(0.95, 0.8, -0.25), Color("#d8d2bc"))
    elif world_id == "space3d":
        var antenna := CylinderMesh.new()
        antenna.top_radius = 0.045
        antenna.bottom_radius = 0.07
        antenna.height = 1.2
        _add_detail_piece(parent, antenna, Vector3(0.0, base_size.y + 0.6, 0.0), pale)
        var dome := SphereMesh.new()
        dome.radius = 0.42
        dome.height = 0.75
        _add_detail_piece(parent, dome, Vector3(0.0, base_size.y + 0.25, 0.0), Color("#3df2ff"))
    elif world_id == "park3d":
        if index == 0:
            var seat := BoxMesh.new()
            seat.size = Vector3(0.75, 0.18, 0.35)
            for seat_index in range(4):
                var angle := TAU * float(seat_index) / 4.0
                _add_detail_piece(parent, seat, Vector3(cos(angle) * 0.85, 1.0, sin(angle) * 0.85), bright, Vector3(0, -rad_to_deg(angle), 0))
        elif index == 1:
            var hub := CylinderMesh.new()
            hub.top_radius = 0.2
            hub.bottom_radius = 0.2
            hub.height = 0.35
            _add_detail_piece(parent, hub, Vector3(0.0, 1.1, 0.0), bright)
        elif index == 2:
            var rail := BoxMesh.new()
            rail.size = Vector3(2.6, 0.12, 0.12)
            _add_detail_piece(parent, rail, Vector3(0.0, 0.65, 0.0), Color("#ff6688"))
        else:
            var roof := PrismMesh.new()
            roof.size = Vector3(1.6, 0.8, 1.6)
            _add_detail_piece(parent, roof, Vector3(0.0, base_size.y + 0.4, 0.0), bright)
    elif world_id == "robot3d":
        var conveyor := BoxMesh.new()
        conveyor.size = Vector3(2.0, 0.16, 0.55)
        _add_detail_piece(parent, conveyor, Vector3(0.0, 0.22, 0.95), Color("#596579"))
        var gear := CylinderMesh.new()
        gear.top_radius = 0.35
        gear.bottom_radius = 0.35
        gear.height = 0.22
        _add_detail_piece(parent, gear, Vector3(0.0, base_size.y + 0.15, -0.55), bright, Vector3(90, 0, 0))
        var indicator := SphereMesh.new()
        indicator.radius = 0.18
        indicator.height = 0.36
        _add_detail_piece(parent, indicator, Vector3(0.0, base_size.y + 0.55, 0.0), Color("#3df2ff"))

func _add_service_building(index: int, ordinal: int) -> void:
    if world_id != "park3d" or not is_instance_valid(scene_root):
        return
    var service := Node3D.new()
    var angle := TAU * float(index * 7 + ordinal * 2 + 1) / 18.0
    service.position = Vector3(cos(angle) * 9.0, 0.0, sin(angle) * 9.0)
    scene_root.add_child(service)
    var colors := [Color("#e0473a"), Color("#3d9be9"), Color("#f4eeff"), Color("#ffb43a"), Color("#7a8b9d")]
    var booth := BoxMesh.new()
    booth.size = Vector3(1.35, 1.25, 1.1)
    _add_detail_piece(service, booth, Vector3(0, 0.65, 0), colors[index])
    var canopy := BoxMesh.new()
    canopy.size = Vector3(1.6, 0.18, 1.35)
    _add_detail_piece(service, canopy, Vector3(0, 1.35, 0), colors[index].lightened(0.25))
    var sign := BoxMesh.new()
    sign.size = Vector3(0.7, 0.35, 0.08)
    _add_detail_piece(service, sign, Vector3(0, 0.85, 0.58), Color("#211536"))
    service_visuals.append(service)

func _clear_service_visuals() -> void:
    for node in service_visuals:
        if is_instance_valid(node):
            node.queue_free()
    service_visuals.clear()

func _build_ui() -> void:
    var panel := PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
    panel.offset_left = 12
    panel.offset_top = 12
    panel.offset_right = -12
    panel.offset_bottom = 260 if world_id == "park3d" else 176
    add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 2)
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
    camera_reset_button = Button.new()
    camera_reset_button.text = "RESET VIEW"
    camera_reset_button.pressed.connect(_reset_camera)
    buttons.add_child(camera_reset_button)
    if world_id == "park3d":
        level_label = Label.new()
        column.add_child(level_label)
        park_stats_label = Label.new()
        column.add_child(park_stats_label)
        guest_stats_label = Label.new()
        column.add_child(guest_stats_label)
        var fee_row := HBoxContainer.new()
        column.add_child(fee_row)
        fee_label = Label.new()
        fee_row.add_child(fee_label)
        fee_slider = HSlider.new()
        fee_slider.min_value = 0.0
        fee_slider.max_value = 20.0
        fee_slider.step = 0.5
        fee_slider.value = entry_fee
        fee_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        fee_slider.value_changed.connect(_set_entry_fee)
        fee_row.add_child(fee_slider)
        mission_label = Label.new()
        column.add_child(mission_label)
        mission_button = Button.new()
        mission_button.text = "PARK GOAL  •  Build 3 rides + a food stall"
        mission_button.pressed.connect(_claim_park_mission)
        column.add_child(mission_button)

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
    if world_id == "park3d":
        for i in range(5):
            var service_row := HBoxContainer.new()
            upgrade_list.add_child(service_row)
            var service_label := Label.new()
            service_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            service_labels.append(service_label)
            service_row.add_child(service_label)
            var service_buy := Button.new()
            service_buy.pressed.connect(_buy_service.bind(i))
            service_buttons.append(service_buy)
            service_row.add_child(service_buy)

func _cost(index: int) -> float:
    return 35.0 * pow(1.72, owned[index]) * pow(1.85, rebirths)

func _service_cost(index: int) -> float:
    var costs: Array[float] = [120.0, 145.0, 180.0, 75.0, 90.0]
    return costs[index] * pow(1.9, service_counts[index])

func _xp_needed() -> float:
    return 80.0 * pow(float(level), 1.42)

func _add_xp(amount: float) -> void:
    xp += amount
    while xp >= _xp_needed():
        xp -= _xp_needed()
        level += 1
    _refresh_ui()

func _claim_park_mission() -> void:
    if world_id != "park3d" or mission_claimed:
        return
    if _total_owned() >= 3 and service_counts[0] >= 1:
        mission_claimed = true
        cash += 500.0
        lifetime += 500.0
        _add_xp(50.0)
        _refresh_ui()
        _save()

func _set_entry_fee(value: float) -> void:
    entry_fee = value
    _refresh_ui()
    _save()

func _buy_service(index: int) -> void:
    var price := _service_cost(index)
    if cash < price:
        return
    cash -= price
    service_counts[index] += 1
    _add_service_building(index, service_counts[index] - 1)
    _add_xp(12.0)
    _refresh_ui()
    _save()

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
    _add_xp(1.0)
    _refresh_ui()
    _save()

func _buy(index: int) -> void:
    var price := _cost(index)
    if cash < price:
        return
    cash -= price
    owned[index] += 1
    _add_xp(18.0 + index * 4.0)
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
    level = 1
    xp = 0.0
    cash = 0
    lifetime = 0
    owned = [0, 0, 0, 0, 0, 0]
    service_counts = [0, 0, 0, 0, 0]
    _clear_service_visuals()
    _rebuild_guest_visuals()
    for i in range(6):
        var group := scene_root.get_node_or_null("Building_%d" % i) as Node3D
        if group:
            group.scale = Vector3.ONE * 0.001
    _refresh_ui()
    _save()

func _change_zoom(amount: float) -> void:
    camera_distance = clampf(camera_distance + amount, 8.0, 52.0)
    _apply_camera()

func _apply_camera() -> void:
    if not is_instance_valid(world_camera):
        return
    world_camera.position = Vector3(0.0, camera_distance * 0.48, camera_distance)
    world_camera.look_at(camera_rig.global_position, Vector3.UP)

func _reset_camera() -> void:
    camera_rig.rotation = Vector3(deg_to_rad(-29.0), deg_to_rad(45.0), 0.0)
    camera_distance = 26.0
    _apply_camera()

func _is_world_area(position: Vector2) -> bool:
    var top_limit := 275.0 if world_id == "park3d" else 185.0
    return position.y > top_limit and position.y < size.y - 205.0

func _input(event: InputEvent) -> void:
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
    _step_guests(delta)
    income_timer += delta
    if income_timer >= 1.0:
        var step := income_timer
        income_timer = 0
        var gain := _income_per_second() * step
        cash += gain
        lifetime += gain
        _refresh_ui()
        _save()

func _refresh_ui() -> void:
    if not is_instance_valid(cash_label):
        return
    cash_label.text = "%s%s    •    Rebirths: %d" % [world_data.get("currency", "$"), _format(cash), rebirths]
    income_label.text = "Level %d  •  Income: %s%.1f / sec    •    Lifetime earned: %s" % [level, world_data.get("currency", "$"), _income_per_second(), _format(lifetime)]
    rebirth_button.text = "REBIRTH (need %s%s)" % [world_data.get("currency", "$"), _format(2000.0 * pow(5.0, rebirths))]
    rebirth_button.disabled = lifetime < 2000.0 * pow(5.0, rebirths)
    if world_id == "park3d" and is_instance_valid(level_label):
        level_label.text = "PARK LEVEL %d  •  XP %.0f / %.0f" % [level, xp, _xp_needed()]
        park_stats_label.text = "Rating: %.1f / 5  •  Visitors: %d  •  Entry: $%.1f" % [_park_rating(), visitors, entry_fee]
        guest_stats_label.text = "Happy %.0f%%  •  Needs H/T/R/T %.0f/%.0f/%.0f/%.0f  •  Clean %.0f%%" % [guest_happiness, guest_hunger, guest_thirst, guest_restroom_need, guest_tiredness, park_cleanliness]
        fee_label.text = "ENTRY FEE $%.1f" % entry_fee
        if mission_claimed:
            mission_label.text = "Park goal completed! +$500 and +50 XP"
            mission_button.text = "GOAL COMPLETE"
            mission_button.disabled = true
        else:
            mission_label.text = "Goal: own 3 attractions and 1 food stall for $500 + 50 XP"
            mission_button.text = "CLAIM PARK GOAL"
            mission_button.disabled = not (_total_owned() >= 3 and service_counts[0] >= 1)
    var unlock_levels: Array[int] = [1, 2, 3, 4, 6, 8]
    for i in range(mini(6, upgrade_labels.size())):
        upgrade_labels[i].text = "%s  •  Owned: %d" % [world_data.buildings[i], owned[i]]
        upgrade_buttons[i].text = "BUY  %s%s" % [world_data.get("currency", "$"), _format(_cost(i))]
        upgrade_buttons[i].disabled = cash < _cost(i) or level < unlock_levels[i]
        if level < unlock_levels[i]:
            upgrade_buttons[i].text = "UNLOCK AT LV %d" % unlock_levels[i]
    if world_id == "park3d":
        var service_names: Array[String] = ["Food Stall", "Drink Stall", "Restroom", "Bench", "Trash Can"]
        for i in range(5):
            service_labels[i].text = "%s  •  Owned: %d" % [service_names[i], service_counts[i]]
            service_buttons[i].text = "BUY $%s" % _format(_service_cost(i))
            service_buttons[i].disabled = cash < _service_cost(i)

func _park_rating() -> float:
    var rides := _total_owned()
    var services := service_counts[0] + service_counts[1] + service_counts[2] + service_counts[3] + service_counts[4]
    var raw := float(rides) * 0.42 + float(services) * 0.22 + guest_happiness * 0.012 + park_cleanliness * 0.01
    return clampf(raw, 0.5, 5.0)

func _rebuild_guest_visuals() -> void:
    if not is_instance_valid(scene_root):
        return
    for item in guest_nodes:
        var node: Node3D = item.get("node")
        if is_instance_valid(node):
            node.queue_free()
    guest_nodes.clear()
    visitors = 0

func _spawn_guest() -> void:
    if not is_instance_valid(scene_root) or guest_nodes.size() >= 28:
        return
    var guest := MeshInstance3D.new()
    var body := CapsuleMesh.new()
    body.radius = 0.22
    body.height = 0.85
    guest.mesh = body
    var mat := StandardMaterial3D.new()
    var guest_colors: Array[Color] = [Color("#ffb43a"), Color("#3df2ff"), Color("#ff2e88"), Color("#8cff75")]
    mat.albedo_color = guest_colors[randi() % 4]
    guest.material_override = mat
    scene_root.add_child(guest)
    var angle := randf() * TAU
    guest.position = Vector3(cos(angle) * 6.2, 0.5, sin(angle) * 6.2)
    guest_nodes.append({"node": guest, "angle": angle, "time": 0.0, "age": 0.0})
    visitors = guest_nodes.size()

func _step_guests(delta: float) -> void:
    guest_spawn_timer += delta
    var fee_penalty := int(entry_fee / 5.0) if world_id == "park3d" else 0
    var desired := mini(28, maxi(1, 2 + int(_park_rating() * 4.0) + _total_owned() * 2 + service_counts[0] + service_counts[1] - fee_penalty))
    if guest_spawn_timer >= maxf(0.7, 4.0 - _park_rating() * 0.5) and guest_nodes.size() < desired:
        guest_spawn_timer = 0.0
        _spawn_guest()
    for i in range(guest_nodes.size() - 1, -1, -1):
        var item: Dictionary = guest_nodes[i]
        var node: Node3D = item.get("node")
        if not is_instance_valid(node):
            guest_nodes.remove_at(i)
            continue
        var angle: float = float(item.get("angle", 0.0)) + delta * 0.28
        item["angle"] = angle
        item["time"] = float(item.get("time", 0.0)) + delta
        item["age"] = float(item.get("age", 0.0)) + delta
        node.position = Vector3(cos(angle) * 6.2, 0.5, sin(angle) * 6.2)
        node.rotation.y = -angle
        if float(item["age"]) >= 24.0:
            node.queue_free()
            guest_nodes.remove_at(i)
            continue
        if float(item["time"]) >= 8.0:
            item["time"] = 0.0
            var income := entry_fee + float(_total_owned()) * 1.5 + float(service_counts[0] + service_counts[1]) * 0.8
            if world_id != "park3d":
                income = 2.0 + float(_total_owned()) * 1.2
            cash += income
            lifetime += income
            _add_xp(3.0)
            if world_id == "park3d":
                guest_hunger = maxf(0.0, guest_hunger - (18.0 if service_counts[0] > 0 else 3.0))
                guest_thirst = maxf(0.0, guest_thirst - (20.0 if service_counts[1] > 0 else 3.5))
                guest_restroom_need = maxf(0.0, guest_restroom_need - (22.0 if service_counts[2] > 0 else 3.0))
                guest_tiredness = maxf(0.0, guest_tiredness - (18.0 if service_counts[3] > 0 else 2.5))
                park_cleanliness = clampf(park_cleanliness + (4.0 if service_counts[4] > 0 else -2.5), 0.0, 100.0)
                var need_score := (guest_hunger + guest_thirst + guest_restroom_need + guest_tiredness) / 4.0
                var price_penalty := maxf(0.0, entry_fee - 10.0) * 0.18
                guest_happiness = clampf(guest_happiness + 0.8 - need_score * 0.018 - price_penalty * 0.1 + (park_cleanliness - 50.0) * 0.004, 15.0, 100.0)
                guest_hunger = minf(100.0, guest_hunger + 2.0)
                guest_thirst = minf(100.0, guest_thirst + 2.5)
                guest_restroom_need = minf(100.0, guest_restroom_need + 1.8)
                guest_tiredness = minf(100.0, guest_tiredness + 1.5)
            else:
                guest_happiness = clampf(guest_happiness + 0.2, 60.0, 100.0)
            _refresh_ui()
        guest_nodes[i] = item
    visitors = guest_nodes.size()

func _format(value: float) -> String:
    if value >= 1000000:
        return "%.2fM" % (value / 1000000.0)
    if value >= 1000:
        return "%.1fK" % (value / 1000.0)
    return str(int(value))
