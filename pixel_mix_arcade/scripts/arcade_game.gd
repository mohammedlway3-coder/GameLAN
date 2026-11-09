extends Control

signal back_requested

const W := 900.0
const H := 560.0
var game_id := ""
var game_name := ""
var game_description := ""
var score := 0
var best := 0
var state := "ready"
var elapsed := 0.0
var message := ""
var rng := RandomNumberGenerator.new()

# Shared action-game state
var snake: Array[Vector2i] = []
var snake_dir := Vector2i.RIGHT
var food := Vector2i(12, 7)
var snake_accum := 0.0
var ball := Vector2(450, 300)
var ball_velocity := Vector2(260, 190)
var paddle_y := 280.0
var cpu_y := 280.0
var paddle_x := 450.0
var bricks: Array[Rect2] = []
var flappy_y := 260.0
var flappy_v := 0.0
var pipes: Array[Rect2] = []
var board: Array[int] = []
var memory_values: Array[int] = []
var memory_open: Array[int] = []
var memory_matched: Array[bool] = []
var memory_wait := 0.0
var tap_count := 0
var next_number := 1
var number_tiles: Array[int] = []
var mine_cells: Array[bool] = []
var mine_revealed: Array[bool] = []
var mine_counts: Array[int] = []
var connect_cells: Array[int] = []
var tile_2048: Array[int] = []
var game_over := false
var swipe_start := Vector2.ZERO
var lights_cells: Array[int] = []
var lights_moves := 0
var slide_cells: Array[int] = []
var slide_blank := 15
var stack_blocks: Array[Rect2] = []
var stack_x := 0.0
var stack_width := 300.0
var stack_dir := 1.0
var falling_items: Array[Vector2] = []
var spawn_timer := 0.0
var catcher_x := 450.0
var missed_items := 0
var runner_y := 460.0
var runner_velocity := 0.0
var obstacle_x := 980.0
var mole_index := 0
var mole_timer := 0.0
var mole_hits := 0
var entities: Array[Dictionary] = []
var player_pos := Vector2(450.0, 470.0)
var player_velocity := Vector2.ZERO
var world_clock := 0.0
var spawn_clock := 0.0
var move_clock := 0.0
var lane := 1
var pac_pos := Vector2i(1, 1)
var pac_dir := Vector2i.ZERO
var pac_ghosts: Array[Vector2i] = []
var pac_dots: Array[bool] = []
var maze_width := 18
var maze_height := 10
var maze_walls: Array[bool] = []
var sequence: Array[int] = []
var sequence_step := 0
var sequence_show_index := -1
var sequence_show_timer := 0.0
var sequence_input := false
var question_text := ""
var question_options: Array[String] = []
var question_answer := 0
var question_timer := 0.0
var question_round := 0
var card_value := 7
var draw_wait := 0.0
var draw_go := false
var draw_started := 0.0
var target_index := 0
var target_color := 0
var target_value := 0
var score_multiplier := 1.0
var lander_fuel := 100.0
var lander_speed := 0.0
var park_cash := 0.0
var park_income := 0.0
var park_upgrades: Array[int] = [0, 0, 0]

func _ready() -> void:
    rng.randomize()
    _load_best()
    _build_controls()
    _reset_game()
    set_process(true)

func _build_controls() -> void:
    var top := HBoxContainer.new()
    top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 14
    top.offset_top = 10
    top.offset_right = -14
    top.offset_bottom = 76
    top.add_theme_constant_override("separation", 12)
    add_child(top)

    var back := Button.new()
    back.text = "← ARCADE"
    back.pressed.connect(func(): back_requested.emit())
    top.add_child(back)

    var heading := VBoxContainer.new()
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(heading)
    var title := Label.new()
    title.text = game_name
    title.add_theme_font_size_override("font_size", 24)
    title.add_theme_color_override("font_color", Color("#3df2ff"))
    heading.add_child(title)
    var desc := Label.new()
    desc.text = game_description
    desc.add_theme_font_size_override("font_size", 12)
    desc.add_theme_color_override("font_color", Color("#a99cc8"))
    heading.add_child(desc)

    var restart := Button.new()
    restart.text = "↻ RESTART"
    restart.pressed.connect(_reset_game)
    top.add_child(restart)

    # Large on-screen direction controls for tablets and touch devices.
    if game_id == "snake":
        var dpad := HBoxContainer.new()
        dpad.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
        dpad.offset_left = 8
        dpad.offset_top = -66
        dpad.offset_right = -8
        dpad.offset_bottom = -8
        dpad.alignment = BoxContainer.ALIGNMENT_CENTER
        dpad.add_theme_constant_override("separation", 10)
        add_child(dpad)
        for item in [
            {"text": "←", "dir": Vector2i.LEFT},
            {"text": "↑", "dir": Vector2i.UP},
            {"text": "↓", "dir": Vector2i.DOWN},
            {"text": "→", "dir": Vector2i.RIGHT}
        ]:
            var arrow := Button.new()
            arrow.text = item.text
            arrow.custom_minimum_size = Vector2(58, 48)
            arrow.add_theme_font_size_override("font_size", 28)
            arrow.pressed.connect(_set_snake_direction.bind(item.dir))
            dpad.add_child(arrow)

func _set_snake_direction(direction: Vector2i) -> void:
    if direction + snake_dir != Vector2i.ZERO:
        snake_dir = direction

func _load_best() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://pixel_mix_arcade.cfg") == OK:
        best = int(cfg.get_value("high_scores", game_id, 0))

func _save_best() -> void:
    if score > best:
        best = score
        var cfg := ConfigFile.new()
        cfg.load("user://pixel_mix_arcade.cfg")
        cfg.set_value("high_scores", game_id, best)
        cfg.save("user://pixel_mix_arcade.cfg")

func _reset_game() -> void:
    score = 0
    elapsed = 0.0
    snake_accum = 0.0
    swipe_start = Vector2.ZERO
    falling_items.clear()
    entities.clear()
    player_pos = Vector2(W / 2.0, H - 70.0)
    player_velocity = Vector2.ZERO
    world_clock = 0.0
    spawn_clock = 0.0
    move_clock = 0.0
    lane = 1
    pac_pos = Vector2i(1, 1)
    pac_dir = Vector2i.ZERO
    pac_ghosts = [Vector2i(maze_width - 2, maze_height - 2), Vector2i(maze_width - 2, 1)]
    maze_walls.clear()
    pac_dots.clear()
    sequence.clear()
    sequence_step = 0
    sequence_show_index = -1
    sequence_show_timer = 0.0
    sequence_input = false
    question_text = ""
    question_options.clear()
    question_answer = 0
    question_timer = 0.0
    question_round = 0
    card_value = rng.randi_range(2, 14)
    draw_wait = rng.randf_range(1.2, 3.2)
    draw_go = false
    draw_started = 0.0
    target_index = 0
    target_color = rng.randi_range(0, 3)
    target_value = 0
    score_multiplier = 1.0
    lander_fuel = 100.0
    lander_speed = 0.0
    park_cash = 0.0
    park_income = 0.0
    park_upgrades = [0, 0, 0]
    spawn_timer = 0.0
    catcher_x = W / 2.0
    missed_items = 0
    runner_y = 460.0
    runner_velocity = 0.0
    obstacle_x = 980.0
    mole_index = rng.randi_range(0, 8)
    mole_timer = 0.0
    mole_hits = 0
    state = "playing"
    game_over = false
    message = ""
    snake = [Vector2i(8, 7), Vector2i(7, 7), Vector2i(6, 7)]
    snake_dir = Vector2i.RIGHT
    _place_food()
    ball = Vector2(450, 300)
    ball_velocity = Vector2(260, 190)
    paddle_y = 280
    cpu_y = 280
    paddle_x = 450
    bricks.clear()
    for row in range(5):
        for col in range(12):
            bricks.append(Rect2(70 + col * 64, 90 + row * 28, 56, 18))
    flappy_y = 260
    flappy_v = 0
    pipes = [Rect2(650, 0, 72, rng.randf_range(80, 210)), Rect2(650, 0, 72, 0)]
    _set_pipe_pair(0, 650)
    _set_pipe_pair(1, 1000)
    board = []
    for i in range(9):
        board.append(0)
    memory_values.clear()
    for i in range(8):
        memory_values.append(i)
        memory_values.append(i)
    memory_values.shuffle()
    memory_open.clear()
    memory_matched.clear()
    for i in range(16):
        memory_matched.append(false)
    memory_wait = 0
    tap_count = 0
    next_number = 1
    number_tiles.clear()
    for i in range(1, 17):
        number_tiles.append(i)
    number_tiles.shuffle()
    mine_cells.clear()
    mine_revealed.clear()
    mine_counts.clear()
    connect_cells.clear()
    tile_2048.clear()
    if game_id == "mines":
        _init_mines()
    elif game_id == "connect":
        for i in range(42): connect_cells.append(0)
    elif game_id == "2048":
        for i in range(16): tile_2048.append(0)
        _spawn_2048()
        _spawn_2048()
    elif game_id == "lights":
        _init_lights()
    elif game_id == "slide":
        _init_slide()
    elif game_id == "stack":
        stack_blocks.clear()
        stack_blocks.append(Rect2(300, H - 50, 300, 30))
        stack_width = 300
        stack_x = 0
        stack_dir = 1
    _init_extended_game()
    queue_redraw()

func _set_pipe_pair(index: int, x: float) -> void:
    var gap_y := rng.randf_range(160, 370)
    var gap := 155.0
    var top_height := maxf(45, gap_y - gap / 2.0)
    var bottom_y := gap_y + gap / 2.0
    var pair := Rect2(x, top_height, 72, 0)
    if index * 2 + 1 >= pipes.size():
        pipes.resize(index * 2 + 2)
    pipes[index * 2] = Rect2(x, 0, 72, top_height)
    pipes[index * 2 + 1] = Rect2(x, bottom_y, 72, H - bottom_y)

func _place_food() -> void:
    var available: Array[Vector2i] = []
    for y in range(17):
        for x in range(28):
            var cell := Vector2i(x, y)
            if not snake.has(cell):
                available.append(cell)
    if available.is_empty():
        _finish("Board filled! You win!")
        return
    food = available[rng.randi_range(0, available.size() - 1)]

func _process(delta: float) -> void:
    if state != "playing":
        return
    elapsed += delta
    match game_id:
        "snake":
            _step_snake(delta)
        "pong":
            _step_pong(delta)
        "breakout":
            _step_breakout(delta)
        "flappy":
            _step_flappy(delta)
        "ttt":
            pass
        "memory":
            if memory_wait > 0:
                memory_wait -= delta
                if memory_wait <= 0 and memory_open.size() >= 2:
                    for idx in memory_open:
                        if not memory_matched[idx]:
                            pass
                    if memory_values[memory_open[0]] != memory_values[memory_open[1]]:
                        memory_open.clear()
                    else:
                        memory_open.clear()
        "taprush":
            if elapsed >= 10.0:
                _finish("Time!")
        "numtap":
            pass
        "2048":
            pass
        "stack":
            stack_x += stack_dir * (190.0 + float(stack_blocks.size()) * 8.0) * delta
            if stack_x < 0:
                stack_x = 0
                stack_dir = 1
            if stack_x + stack_width > W:
                stack_x = W - stack_width
                stack_dir = -1
        "dodge":
            _step_dodge(delta)
        "fruit":
            _step_fruit(delta)
        "dino":
            _step_dino(delta)
        "whack":
            mole_timer += delta
            if mole_timer >= 0.72:
                mole_timer = 0.0
                mole_index = rng.randi_range(0, 8)
            if elapsed >= 30.0:
                _finish("Time! You hit %d moles." % mole_hits)
        _:
            _step_extended(delta)
    queue_redraw()

func _step_dodge(delta: float) -> void:
    spawn_timer += delta
    if spawn_timer >= 0.62:
        spawn_timer = 0.0
        falling_items.append(Vector2(rng.randf_range(35.0, W - 35.0), 80.0))
    for i in range(falling_items.size() - 1, -1, -1):
        var drop: Vector2 = falling_items[i]
        drop.y += 250.0 * delta
        falling_items[i] = drop
        if drop.y > H + 20.0:
            falling_items.remove_at(i)
            score += 1
        elif drop.distance_to(Vector2(catcher_x, 475.0)) < 34.0:
            _finish("Caught by a rain drop!")
            return

func _step_fruit(delta: float) -> void:
    spawn_timer += delta
    if spawn_timer >= 0.85:
        spawn_timer = 0.0
        falling_items.append(Vector2(rng.randf_range(40.0, W - 40.0), 75.0))
    for i in range(falling_items.size() - 1, -1, -1):
        var fruit_item: Vector2 = falling_items[i]
        fruit_item.y += 205.0 * delta
        falling_items[i] = fruit_item
        if fruit_item.y >= 465.0 and absf(fruit_item.x - catcher_x) < 62.0:
            falling_items.remove_at(i)
            score += 10
        elif fruit_item.y > H:
            falling_items.remove_at(i)
            missed_items += 1
            if missed_items >= 5:
                _finish("Too many fruits missed!")

func _step_dino(delta: float) -> void:
    runner_velocity += 1050.0 * delta
    runner_y += runner_velocity * delta
    if runner_y > 460.0:
        runner_y = 460.0
        runner_velocity = 0.0
    obstacle_x -= 300.0 * delta
    if obstacle_x < -45.0:
        obstacle_x = W + rng.randf_range(120.0, 300.0)
        score += 1
    var player_box := Rect2(115.0, runner_y - 48.0, 48.0, 48.0)
    var obstacle_box := Rect2(obstacle_x, 420.0, 32.0, 48.0)
    if player_box.intersects(obstacle_box):
        _finish("Run ended! Score: %d" % score)

func _step_snake(delta: float) -> void:
    snake_accum += delta
    if snake_accum < 0.13:
        return
    snake_accum = 0
    var head: Vector2i = snake[0] + snake_dir
    if head.x < 0 or head.x >= 28 or head.y < 0 or head.y >= 17:
        _finish("You hit the wall!")
        return
    var eating := head == food
    # Moving into the current tail cell is legal when the tail moves away this tick.
    var body_limit := snake.size() if eating else snake.size() - 1
    for i in range(body_limit):
        if snake[i] == head:
            _finish("You hit yourself!")
            return
    snake.push_front(head)
    if eating:
        score += 10
        _place_food()
    else:
        snake.pop_back()

func _step_pong(delta: float) -> void:
    paddle_y = clampf(paddle_y, 130.0, H - 66.0)
    cpu_y = clampf(cpu_y, 130.0, H - 66.0)
    var radius := 12.0
    var previous := ball
    ball += ball_velocity * delta
    if ball.y - radius < 82.0:
        ball.y = 82.0 + radius
        ball_velocity.y = absf(ball_velocity.y)
    elif ball.y + radius > H - 18.0:
        ball.y = H - 18.0 - radius
        ball_velocity.y = -absf(ball_velocity.y)
    cpu_y = move_toward(cpu_y, ball.y, 230.0 * delta)
    var player_rect := Rect2(38, paddle_y - 48, 18, 96)
    var cpu_rect := Rect2(W - 56, cpu_y - 48, 18, 96)
    var ball_rect := Rect2(ball - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
    if ball_velocity.x < 0 and ball_rect.intersects(player_rect) and previous.x >= player_rect.end.x:
        ball.x = player_rect.end.x + radius
        ball_velocity.x = absf(ball_velocity.x) * 1.03
        ball_velocity.y += (ball.y - paddle_y) * 2.2
        score += 1
    elif ball_velocity.x > 0 and ball_rect.intersects(cpu_rect) and previous.x <= cpu_rect.position.x:
        ball.x = cpu_rect.position.x - radius
        ball_velocity.x = -absf(ball_velocity.x) * 1.02
        ball_velocity.y += (ball.y - cpu_y) * 1.4
    if ball.x < -radius:
        _finish("CPU scored. Try again!")
    elif ball.x > W + radius:
        score += 5
        ball = Vector2(W / 2, H / 2)
        ball_velocity = Vector2(-260, rng.randf_range(-170, 170))

func _step_breakout(delta: float) -> void:
    paddle_x = clampf(paddle_x, 65.0, W - 65.0)
    var radius := 10.0
    var previous := ball
    ball += ball_velocity * delta
    if ball.x - radius < 18.0:
        ball.x = 18.0 + radius
        ball_velocity.x = absf(ball_velocity.x)
    elif ball.x + radius > W - 18.0:
        ball.x = W - 18.0 - radius
        ball_velocity.x = -absf(ball_velocity.x)
    if ball.y - radius < 82.0:
        ball.y = 82.0 + radius
        ball_velocity.y = absf(ball_velocity.y)

    var paddle_rect := Rect2(paddle_x - 65.0, H - 35.0, 130.0, 16.0)
    var ball_rect := Rect2(ball - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
    if ball_velocity.y > 0.0 and ball_rect.intersects(paddle_rect) and previous.y <= paddle_rect.position.y:
        ball.y = paddle_rect.position.y - radius
        ball_velocity.y = -absf(ball_velocity.y)
        ball_velocity.x += (ball.x - paddle_x) * 1.4
        score += 1
        ball_rect = Rect2(ball - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
    if ball.y - radius > H:
        _finish("Ball lost!")
        return

    for i in range(bricks.size() - 1, -1, -1):
        var brick: Rect2 = bricks[i]
        if ball_rect.intersects(brick):
            var from_left := previous.x + radius <= brick.position.x
            var from_right := previous.x - radius >= brick.end.x
            var from_top := previous.y + radius <= brick.position.y
            var from_bottom := previous.y - radius >= brick.end.y
            if from_left or from_right:
                ball_velocity.x *= -1.0
            elif from_top or from_bottom:
                ball_velocity.y *= -1.0
            else:
                ball_velocity.y *= -1.0
            bricks.remove_at(i)
            score += 10
            break
    if bricks.is_empty():
        _finish("You cleared the wall!")

func _step_flappy(delta: float) -> void:
    flappy_v += 620 * delta
    flappy_y += flappy_v * delta
    for i in range(0, pipes.size(), 2):
        var top_pipe: Rect2 = pipes[i]
        var bottom_pipe: Rect2 = pipes[i + 1]
        top_pipe.position.x -= 190.0 * delta
        bottom_pipe.position.x -= 190.0 * delta
        pipes[i] = top_pipe
        pipes[i + 1] = bottom_pipe
        if top_pipe.position.x < -80.0:
            _set_pipe_pair(int(i / 2), 940.0)
            score += 1
    var bird := Rect2(150, flappy_y - 14, 28, 28)
    if flappy_y < 78.0 or flappy_y > H - 12.0:
        _finish("Try another flight!")
        return
    for pipe: Rect2 in pipes:
        if bird.intersects(pipe):
            _finish("Pipe collision!")
            return

func _finish(text_value: String) -> void:
    state = "over"
    game_over = true
    message = text_value
    _save_best()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match game_id:
            "snake":
                if event.keycode in [KEY_UP, KEY_W] and snake_dir != Vector2i.DOWN: snake_dir = Vector2i.UP
                elif event.keycode in [KEY_DOWN, KEY_S] and snake_dir != Vector2i.UP: snake_dir = Vector2i.DOWN
                elif event.keycode in [KEY_LEFT, KEY_A] and snake_dir != Vector2i.RIGHT: snake_dir = Vector2i.LEFT
                elif event.keycode in [KEY_RIGHT, KEY_D] and snake_dir != Vector2i.LEFT: snake_dir = Vector2i.RIGHT
            "pong":
                if event.keycode in [KEY_UP, KEY_W]: paddle_y -= 35
                elif event.keycode in [KEY_DOWN, KEY_S]: paddle_y += 35
            "breakout":
                if event.keycode in [KEY_LEFT, KEY_A]: paddle_x -= 45
                elif event.keycode in [KEY_RIGHT, KEY_D]: paddle_x += 45
            "flappy":
                if event.keycode in [KEY_SPACE, KEY_UP]: flappy_v = -270
            "dino":
                if event.keycode in [KEY_SPACE, KEY_UP] and runner_y >= 459.0: runner_velocity = -520.0
            "2048":
                if event.keycode == KEY_UP: _move_2048(Vector2i.UP)
                elif event.keycode == KEY_DOWN: _move_2048(Vector2i.DOWN)
                elif event.keycode == KEY_LEFT: _move_2048(Vector2i.LEFT)
                elif event.keycode == KEY_RIGHT: _move_2048(Vector2i.RIGHT)
        queue_redraw()
    elif event is InputEventScreenTouch:
        if event.pressed:
            swipe_start = event.position
            _handle_tap(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _handle_tap(event.position)
    elif event is InputEventScreenDrag:
        if game_id == "2048":
            var swipe_delta: Vector2 = event.position - swipe_start
            if swipe_delta.length() > 55:
                var direction := Vector2i.ZERO
                if absf(swipe_delta.x) > absf(swipe_delta.y):
                    direction = Vector2i.RIGHT if swipe_delta.x > 0 else Vector2i.LEFT
                else:
                    direction = Vector2i.DOWN if swipe_delta.y > 0 else Vector2i.UP
                _move_2048(direction)
                swipe_start = event.position
        _handle_drag(event.position)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        _handle_drag(event.position)

func _handle_drag(pos: Vector2) -> void:
    var area_y := maxf(1, size.y - 95)
    var x := pos.x / maxf(1, size.x) * W
    var y := pos.y / maxf(1, area_y) * H
    if game_id == "pong":
        paddle_y = clampf(y, 145, H - 25)
    elif game_id == "breakout":
        paddle_x = clampf(x, 65, W - 65)
    elif game_id in ["dodge", "fruit"]:
        catcher_x = clampf(x, 45.0, W - 45.0)
    queue_redraw()

func _handle_tap(pos: Vector2) -> void:
    if pos.y < 85 or pos.y > size.y - 80:
        return
    var x := pos.x / maxf(1, size.x) * W
    var y := pos.y / maxf(1, size.y - 95) * H
    match game_id:
        "flappy":
            flappy_v = -270
        "dodge", "fruit":
            pass
        "dino":
            if runner_y >= 459.0: runner_velocity = -520.0
        "whack":
            var col := int(clampf(floor(x / 300.0), 0, 2))
            var row := int(clampf(floor((y - 110.0) / 130.0), 0, 2))
            if row * 3 + col == mole_index:
                mole_hits += 1
                score += 10
                mole_index = rng.randi_range(0, 8)
                mole_timer = 0.0
        "taprush":
            tap_count += 1
            score = tap_count
        "ttt":
            _tap_ttt(x, y)
        "mines":
            _tap_mines(x, y)
        "connect":
            _tap_connect(x, y)
        "2048":
            pass
        "lights":
            _tap_lights(x, y)
        "slide":
            _tap_slide(x, y)
        "stack":
            _drop_stack()
        "memory":
            _tap_memory(x, y)
        "numtap":
            _tap_number(x, y)
        "aim", "balloons", "duck", "wbomb":
            score += 1
        "rps", "quiz", "hilo", "mathq", "power", "draw", "stroop", "slots":
            score += 1
        _:
            if game_id not in ["snake", "pong", "breakout"]:
                score += 1
    queue_redraw()

func _tap_ttt(x: float, y: float) -> void:
    var col := int(clampf(floor(x / 300.0), 0, 2))
    var row := int(clampf(floor((y - 100.0) / 125.0), 0, 2))
    var idx := row * 3 + col
    if idx < 0 or idx >= 9 or board[idx] != 0:
        return
    board[idx] = 1
    if _check_ttt(1):
        _finish("You win!")
        return
    var empty: Array[int] = []
    for i in range(9):
        if board[i] == 0: empty.append(i)
    if empty.is_empty():
        _finish("Draw!")
        return
    board[empty[rng.randi_range(0, empty.size() - 1)]] = 2
    if _check_ttt(2):
        _finish("CPU wins!")
    elif not board.has(0):
        _finish("Draw!")

func _check_ttt(player: int) -> bool:
    var lines := [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]
    for line in lines:
        if board[line[0]] == player and board[line[1]] == player and board[line[2]] == player:
            return true
    return false

func _tap_memory(x: float, y: float) -> void:
    var col := int(clampf(floor(x / 225.0), 0, 3))
    var row := int(clampf(floor((y - 105.0) / 105.0), 0, 3))
    var idx := row * 4 + col
    if idx < 0 or idx >= 16 or memory_matched[idx] or memory_open.has(idx) or memory_open.size() >= 2:
        return
    memory_open.append(idx)
    if memory_open.size() == 2:
        if memory_values[memory_open[0]] == memory_values[memory_open[1]]:
            memory_matched[memory_open[0]] = true
            memory_matched[memory_open[1]] = true
            memory_open.clear()
            score += 20
            var all_done := true
            for done in memory_matched:
                if not done: all_done = false
            if all_done: _finish("All pairs found!")
        else:
            memory_wait = 0.7

func _tap_number(x: float, y: float) -> void:
    var col := int(clampf(floor(x / 225.0), 0, 3))
    var row := int(clampf(floor((y - 105.0) / 105.0), 0, 3))
    var idx := row * 4 + col
    if idx >= 0 and idx < 16 and number_tiles[idx] == next_number:
        next_number += 1
        score += 5
        if next_number > 16: _finish("Perfect sequence!")

func _init_lights() -> void:
    lights_cells.clear()
    lights_moves = 0
    for i in range(25): lights_cells.append(0)
    for n in range(14):
        var idx := rng.randi_range(0, 24)
        _toggle_light(idx)

func _toggle_light(idx: int) -> void:
    var x := idx % 5
    var y := int(idx / 5)
    var offsets: Array[Vector2i] = [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
    for offset: Vector2i in offsets:
        var nx: int = x + offset.x
        var ny: int = y + offset.y
        if nx >= 0 and nx < 5 and ny >= 0 and ny < 5:
            var target: int = ny * 5 + nx
            lights_cells[target] = 1 - lights_cells[target]

func _tap_lights(x: float, y: float) -> void:
    var col := int(floor((x - 75.0) / 150.0))
    var row := int(floor((y - 95.0) / 82.0))
    if col < 0 or col >= 5 or row < 0 or row >= 5: return
    _toggle_light(row * 5 + col)
    lights_moves += 1
    var all_off := true
    for value in lights_cells:
        if value == 1: all_off = false
    if all_off:
        score = max(10, 300 - lights_moves * 5)
        _finish("All lights out in %d moves!" % lights_moves)

func _init_slide() -> void:
    slide_cells.clear()
    for i in range(1, 16): slide_cells.append(i)
    slide_cells.append(0)
    slide_blank = 15
    for n in range(220):
        var options: Array[int] = []
        var x := slide_blank % 4
        var y := int(slide_blank / 4)
        if x > 0: options.append(slide_blank - 1)
        if x < 3: options.append(slide_blank + 1)
        if y > 0: options.append(slide_blank - 4)
        if y < 3: options.append(slide_blank + 4)
        var chosen: int = options[rng.randi_range(0, options.size() - 1)]
        slide_cells[slide_blank] = slide_cells[chosen]
        slide_cells[chosen] = 0
        slide_blank = chosen

func _tap_slide(x: float, y: float) -> void:
    var col := int(floor((x - 40.0) / 205.0))
    var row := int(floor((y - 95.0) / 105.0))
    if col < 0 or col >= 4 or row < 0 or row >= 4: return
    var idx := row * 4 + col
    var distance := absf(float(idx % 4 - slide_blank % 4)) + absf(float(int(idx / 4) - int(slide_blank / 4)))
    if distance != 1: return
    slide_cells[slide_blank] = slide_cells[idx]
    slide_cells[idx] = 0
    slide_blank = idx
    score += 1
    var solved := true
    for i in range(15):
        if slide_cells[i] != i + 1: solved = false
    if solved and slide_cells[15] == 0: _finish("Puzzle solved!")

func _drop_stack() -> void:
    if stack_blocks.is_empty(): return
    var previous: Rect2 = stack_blocks[stack_blocks.size() - 1]
    var left_edge := maxf(stack_x, previous.position.x)
    var right_edge := minf(stack_x + stack_width, previous.position.x + previous.size.x)
    if right_edge - left_edge <= 0:
        _finish("Tower fell at height %d!" % (stack_blocks.size() - 1))
        return
    stack_width = right_edge - left_edge
    stack_x = left_edge
    stack_blocks.append(Rect2(stack_x, H - 50 - float(stack_blocks.size()) * 30, stack_width, 26))
    score = stack_blocks.size() - 1
    if stack_width < 18:
        _finish("Amazing tower! Height %d" % score)

func _init_mines() -> void:
    for i in range(100):
        mine_cells.append(false)
        mine_revealed.append(false)
        mine_counts.append(0)
    var placed := 0
    while placed < 12:
        var idx := rng.randi_range(0, 99)
        if not mine_cells[idx]:
            mine_cells[idx] = true
            placed += 1
    for y in range(10):
        for x in range(10):
            var count := 0
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    var nx := x + dx
                    var ny := y + dy
                    if nx >= 0 and nx < 10 and ny >= 0 and ny < 10 and mine_cells[ny * 10 + nx]:
                        count += 1
            mine_counts[y * 10 + x] = count

func _tap_mines(x: float, y: float) -> void:
    var col := int(floor((x - 20.0) / 86.0))
    var row := int(floor((y - 85.0) / 42.0))
    if col < 0 or col >= 10 or row < 0 or row >= 10: return
    var idx := row * 10 + col
    if mine_revealed[idx]: return
    mine_revealed[idx] = true
    if mine_cells[idx]:
        _finish("Mine found! Score %d" % score)
        return
    score += 5
    var safe_count := 0
    for i in range(100):
        if mine_revealed[i] and not mine_cells[i]: safe_count += 1
    if safe_count >= 88: _finish("Board cleared!")

func _tap_connect(x: float, y: float) -> void:
    if y < 100 or y > 540: return
    var col := int(clampf(floor((x - 48.0) / 115.0), 0, 6))
    if not _drop_connect(col, 1): return
    if _connect_won(1):
        score += 100
        _finish("You connected four!")
        return
    var choices: Array[int] = []
    for c in range(7):
        if connect_cells[c] == 0: choices.append(c)
    if choices.is_empty():
        _finish("Draw!")
        return
    var cpu_col := choices[rng.randi_range(0, choices.size() - 1)]
    _drop_connect(cpu_col, 2)
    if _connect_won(2): _finish("CPU connected four!")
    elif not _has_connect_moves(): _finish("Draw!")

func _drop_connect(col: int, player: int) -> bool:
    for row in range(5, -1, -1):
        var idx := row * 7 + col
        if connect_cells[idx] == 0:
            connect_cells[idx] = player
            return true
    return false

func _has_connect_moves() -> bool:
    for col in range(7):
        if connect_cells[col] == 0: return true
    return false

func _connect_won(player: int) -> bool:
    for row in range(6):
        for col in range(7):
            var idx := row * 7 + col
            if connect_cells[idx] != player: continue
            var directions: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1)]
            for dir: Vector2i in directions:
                var good := true
                for step in range(1, 4):
                    var nx: int = col + dir.x * step
                    var ny: int = row + dir.y * step
                    if nx < 0 or nx >= 7 or ny < 0 or ny >= 6 or connect_cells[ny * 7 + nx] != player:
                        good = false
                        break
                if good: return true
    return false

func _spawn_2048() -> void:
    var empty: Array[int] = []
    for i in range(16):
        if tile_2048[i] == 0: empty.append(i)
    if empty.is_empty(): return
    var idx: int = empty[rng.randi_range(0, empty.size() - 1)]
    tile_2048[idx] = 4 if rng.randf() < 0.1 else 2

func _move_2048(direction: Vector2i) -> void:
    if game_id != "2048" or state != "playing": return
    var before := tile_2048.duplicate()
    for line in range(4):
        var values: Array[int] = []
        for offset in range(4):
            var x := offset
            var y := line
            if direction == Vector2i.RIGHT: x = 3 - offset
            elif direction == Vector2i.UP: x = line; y = offset
            elif direction == Vector2i.DOWN: x = line; y = 3 - offset
            else: x = offset
            var v: int = tile_2048[y * 4 + x]
            if v > 0: values.append(v)
        var merged: Array[int] = []
        var i := 0
        while i < values.size():
            if i + 1 < values.size() and values[i] == values[i + 1]:
                merged.append(values[i] * 2)
                score += values[i] * 2
                i += 2
            else:
                merged.append(values[i])
                i += 1
        while merged.size() < 4: merged.append(0)
        for offset in range(4):
            var tx := offset
            var ty := line
            if direction == Vector2i.RIGHT: tx = 3 - offset
            elif direction == Vector2i.UP: tx = line; ty = offset
            elif direction == Vector2i.DOWN: tx = line; ty = 3 - offset
            tile_2048[ty * 4 + tx] = merged[offset]
    if before != tile_2048:
        _spawn_2048()
        if tile_2048.has(2048):
            _finish("2048 reached!")
        elif _no_2048_moves():
            _finish("No moves left!")
    queue_redraw()

func _no_2048_moves() -> bool:
    for y in range(4):
        for x in range(4):
            var v: int = tile_2048[y * 4 + x]
            if v == 0: return false
            if x < 3 and tile_2048[y * 4 + x + 1] == v: return false
            if y < 3 and tile_2048[(y + 1) * 4 + x] == v: return false
    return true

func _draw() -> void:
    var area := Rect2(0, 86, size.x, size.y - 166)
    draw_rect(area, Color("#130d24"), true)
    draw_rect(Rect2(8, 94, size.x - 16, size.y - 182), Color("#211536"), false, 2)
    var scale_x := size.x / W
    var scale_y := (size.y - 95) / H
    draw_set_transform(Vector2(0, 86), 0, Vector2(scale_x, scale_y))
    draw_string(ThemeDB.fallback_font, Vector2(20, 30), "SCORE  %d     BEST  %d" % [score, best], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffb43a"))
    match game_id:
        "snake":
            for cell in snake:
                draw_rect(Rect2(cell.x * 32 + 2, cell.y * 32 + 2, 28, 28), Color("#4dff88"), true)
            draw_rect(Rect2(food.x * 32 + 5, food.y * 32 + 5, 22, 22), Color("#ff2e88"), true)
            draw_string(ThemeDB.fallback_font, Vector2(20, 540), "Arrow keys / WASD to steer", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "pong":
            draw_rect(Rect2(38, paddle_y - 48, 18, 96), Color("#facc15"), true)
            draw_rect(Rect2(W - 56, cpu_y - 48, 18, 96), Color("#3df2ff"), true)
            draw_circle(ball, 12, Color.WHITE)
            draw_string(ThemeDB.fallback_font, Vector2(20, 540), "Drag or use W/S. CPU controls the other paddle.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "breakout":
            for brick in bricks: draw_rect(brick, Color("#ff2e88"), true)
            draw_circle(ball, 10, Color.WHITE)
            draw_rect(Rect2(paddle_x - 65, H - 35, 130, 16), Color("#3df2ff"), true)
            draw_string(ThemeDB.fallback_font, Vector2(20, 540), "Drag or use left/right arrows.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "flappy":
            for pipe in pipes: draw_rect(pipe, Color("#4dff88"), true)
            draw_circle(Vector2(164, flappy_y), 15, Color("#ffb43a"))
            draw_string(ThemeDB.fallback_font, Vector2(20, 540), "Tap or press Space to flap.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "ttt":
            for i in range(4):
                draw_line(Vector2(300 * i, 100), Vector2(300 * i, 475), Color("#a99cc8"), 4)
                draw_line(Vector2(0, 100 + 125 * i), Vector2(900, 100 + 125 * i), Color("#a99cc8"), 4)
            for i in range(9):
                if board[i] != 0:
                    var symbol := "X" if board[i] == 1 else "O"
                    draw_string(ThemeDB.fallback_font, Vector2((i % 3) * 300 + 105, 100 + (i / 3) * 125 + 82), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color("#3df2ff") if board[i] == 1 else Color("#ff2e88"))
        "memory":
            for i in range(16):
                var rect := Rect2((i % 4) * 220 + 8, (i / 4) * 105 + 100, 204, 92)
                draw_rect(rect, Color("#4a1a6b") if memory_matched[i] else Color("#35204d"), true)
                if memory_matched[i] or memory_open.has(i):
                    draw_string(ThemeDB.fallback_font, rect.position + Vector2(76, 65), str(memory_values[i] + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color("#f4eeff"))
                else:
                    draw_string(ThemeDB.fallback_font, rect.position + Vector2(80, 65), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color("#3df2ff"))
        "taprush":
            draw_string(ThemeDB.fallback_font, Vector2(220, 260), "TAP AS FAST AS YOU CAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("#3df2ff"))
            draw_string(ThemeDB.fallback_font, Vector2(380, 340), str(tap_count), HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color("#ffb43a"))
            draw_string(ThemeDB.fallback_font, Vector2(390, 410), "%.1f sec" % maxf(0, 10 - elapsed), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
        "mines":
            for i in range(100):
                var cell_rect := Rect2((i % 10) * 86 + 20, (i / 10) * 42 + 85, 78, 36)
                if mine_revealed[i]:
                    draw_rect(cell_rect, Color("#25364b"), true)
                    if mine_cells[i]:
                        draw_string(ThemeDB.fallback_font, cell_rect.position + Vector2(29, 27), "✹", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ff6688"))
                    elif mine_counts[i] > 0:
                        draw_string(ThemeDB.fallback_font, cell_rect.position + Vector2(33, 27), str(mine_counts[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#3df2ff"))
                else:
                    draw_rect(cell_rect, Color("#4a1a6b"), true)
                    draw_rect(cell_rect, Color("#8a65b5"), false, 1)
            draw_string(ThemeDB.fallback_font, Vector2(20, 530), "Tap tiles to reveal. Avoid the hidden mines.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "connect":
            for row in range(6):
                for col in range(7):
                    draw_circle(Vector2(105 + col * 115, 145 + row * 65), 25, Color("#101020"))
                    var token: int = connect_cells[row * 7 + col]
                    if token == 1: draw_circle(Vector2(105 + col * 115, 145 + row * 65), 21, Color("#ffb43a"))
                    elif token == 2: draw_circle(Vector2(105 + col * 115, 145 + row * 65), 21, Color("#ff2e88"))
            draw_string(ThemeDB.fallback_font, Vector2(300, 535), "Tap a column. Four in a row wins.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "lights":
            for i in range(25):
                var light_rect := Rect2((i % 5) * 150 + 75, (i / 5) * 82 + 95, 138, 70)
                draw_rect(light_rect, Color("#ffd65a") if lights_cells[i] == 1 else Color("#1b2a46"), true)
                draw_rect(light_rect, Color("#3df2ff"), false, 2)
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Moves: %d · Turn every light off." % lights_moves, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "slide":
            for i in range(16):
                var slide_rect := Rect2((i % 4) * 205 + 40, (i / 4) * 105 + 95, 190, 92)
                if slide_cells[i] != 0:
                    draw_rect(slide_rect, Color("#3b5bd6"), true)
                    draw_string(ThemeDB.fallback_font, slide_rect.position + Vector2(0, 60), str(slide_cells[i]), HORIZONTAL_ALIGNMENT_CENTER, 190, 34, Color.WHITE)
                else:
                    draw_rect(slide_rect, Color("#101020"), true)
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Slide tiles into order, with the empty space last.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "stack":
            for i in range(stack_blocks.size()):
                var block: Rect2 = stack_blocks[i]
                draw_rect(block, Color.from_hsv(float(i) * 0.08, 0.8, 1.0), true)
            var y_stack := H - 50 - float(stack_blocks.size()) * 30
            draw_rect(Rect2(stack_x, y_stack, stack_width, 26), Color("#ffffff"), true)
            draw_string(ThemeDB.fallback_font, Vector2(20, 40), "HEIGHT  %d" % (stack_blocks.size() - 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffb43a"))
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Tap to drop the moving block. Keep the overlap.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "2048":
            for i in range(16):
                var value: int = tile_2048[i]
                var tile_rect := Rect2((i % 4) * 205 + 40, (i / 4) * 105 + 95, 190, 92)
                var tile_color := Color("#35204d") if value == 0 else Color("#3b5bd6") if value < 16 else Color("#e0473a") if value < 128 else Color("#ffb43a")
                draw_rect(tile_rect, tile_color, true)
                if value > 0:
                    draw_string(ThemeDB.fallback_font, tile_rect.position + Vector2(0, 60), str(value), HORIZONTAL_ALIGNMENT_CENTER, 190, 36, Color.WHITE)
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Swipe or use arrow keys to combine tiles.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "dodge":
            draw_rect(Rect2(catcher_x - 25.0, 450.0, 50.0, 42.0), Color("#3df2ff"), true)
            for drop in falling_items:
                draw_circle(drop, 13.0, Color("#7dd3fc"))
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Drag left and right to avoid the falling rain.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "fruit":
            draw_rect(Rect2(catcher_x - 48.0, 465.0, 96.0, 22.0), Color("#ffb43a"), true)
            for fruit_item in falling_items:
                draw_circle(fruit_item, 16.0, Color("#ff2e88"))
                draw_line(fruit_item + Vector2(-8, -12), fruit_item + Vector2(1, -20), Color("#4dff88"), 4.0)
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Drag the basket. Misses: %d / 5" % missed_items, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "dino":
            draw_line(Vector2(0, 468), Vector2(W, 468), Color("#a99cc8"), 3.0)
            draw_rect(Rect2(115.0, runner_y - 48.0, 48.0, 48.0), Color("#4dff88"), true)
            draw_rect(Rect2(obstacle_x, 420.0, 32.0, 48.0), Color("#ff2e88"), true)
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Tap or press Space to jump over the blocks.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "whack":
            for i in range(9):
                var mole_rect := Rect2((i % 3) * 300 + 35, int(i / 3) * 130 + 105, 230, 100)
                draw_rect(mole_rect, Color("#5a382b"), true)
                draw_rect(mole_rect, Color("#a9784c"), false, 3.0)
                if i == mole_index:
                    draw_circle(mole_rect.position + Vector2(115, 52), 32.0, Color("#d7a66b"))
                    draw_circle(mole_rect.position + Vector2(104, 44), 5.0, Color("#211536"))
                    draw_circle(mole_rect.position + Vector2(126, 44), 5.0, Color("#211536"))
            draw_string(ThemeDB.fallback_font, Vector2(20, 535), "Tap the mole! Hits: %d  •  30 seconds" % mole_hits, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
        "numtap":
            for i in range(16):
                var rect := Rect2((i % 4) * 220 + 8, (i / 4) * 105 + 100, 204, 92)
                draw_rect(rect, Color("#3b5bd6"), true)
                draw_string(ThemeDB.fallback_font, rect.position + Vector2(78, 62), str(number_tiles[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
            draw_string(ThemeDB.fallback_font, Vector2(20, 530), "Find number %d" % next_number, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffb43a"))
        _:
            draw_string(ThemeDB.fallback_font, Vector2(140, 230), "THIS GAME IS IN THE PORTING QUEUE", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#3df2ff"))
            draw_string(ThemeDB.fallback_font, Vector2(145, 285), "The original game is catalogued; its Godot gameplay is being rebuilt.", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f4eeff"))
            draw_string(ThemeDB.fallback_font, Vector2(290, 360), "Prototype score: %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffb43a"))
    if state == "over":
        draw_rect(Rect2(180, 205, 540, 150), Color(0.02, 0.01, 0.08, 0.92), true)
        draw_string(ThemeDB.fallback_font, Vector2(250, 260), message, HORIZONTAL_ALIGNMENT_LEFT, 420, 34, Color("#ffb43a"))
        draw_string(ThemeDB.fallback_font, Vector2(250, 310), "Tap RESTART to play again", HORIZONTAL_ALIGNMENT_LEFT, 420, 20, Color.WHITE)
    draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
