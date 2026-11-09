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
var game_over := false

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
    food = Vector2i(rng.randi_range(1, 26), rng.randi_range(1, 15))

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
        _:
            pass
    queue_redraw()

func _step_snake(delta: float) -> void:
    snake_accum += delta
    if snake_accum < 0.13:
        return
    snake_accum = 0
    var head: Vector2i = snake[0] + snake_dir
    if head.x < 0 or head.x >= 28 or head.y < 0 or head.y >= 17 or snake.has(head):
        _finish("Game over!")
        return
    snake.push_front(head)
    if head == food:
        score += 10
        _place_food()
    else:
        snake.pop_back()

func _step_pong(delta: float) -> void:
    ball += ball_velocity * delta
    if ball.y < 82 or ball.y > H - 18:
        ball_velocity.y *= -1
    cpu_y = move_toward(cpu_y, ball.y, 230 * delta)
    if ball.x < 62 and absf(ball.y - paddle_y) < 62 and ball_velocity.x < 0:
        ball_velocity.x = absf(ball_velocity.x) * 1.03
        score += 1
    if ball.x > W - 62 and absf(ball.y - cpu_y) < 62 and ball_velocity.x > 0:
        ball_velocity.x = -absf(ball_velocity.x)
    if ball.x < 0:
        _finish("CPU scored. Try again!")
    elif ball.x > W:
        score += 5
        ball = Vector2(W / 2, H / 2)
        ball_velocity.x = -260

func _step_breakout(delta: float) -> void:
    ball += ball_velocity * delta
    if ball.x < 20 or ball.x > W - 20:
        ball_velocity.x *= -1
    if ball.y < 82:
        ball_velocity.y = absf(ball_velocity.y)
    if ball.y > H - 48 and absf(ball.x - paddle_x) < 78:
        ball_velocity.y = -absf(ball_velocity.y)
        score += 1
    if ball.y > H + 20:
        _finish("Ball lost!")
    for i in range(bricks.size() - 1, -1, -1):
        if Rect2(ball.x - 8, ball.y - 8, 16, 16).intersects(bricks[i]):
            bricks.remove_at(i)
            ball_velocity.y *= -1
            score += 10
            break
    if bricks.is_empty():
        _finish("You cleared the wall!")

func _step_flappy(delta: float) -> void:
    flappy_v += 620 * delta
    flappy_y += flappy_v * delta
    for i in range(0, pipes.size(), 2):
        pipes[i].position.x -= 190 * delta
        pipes[i + 1].position.x -= 190 * delta
        if pipes[i].position.x < -80:
            _set_pipe_pair(int(i / 2), 940)
            score += 1
    var bird := Rect2(150, flappy_y - 14, 28, 28)
    if flappy_y < 78 or flappy_y > H - 12:
        _finish("Try another flight!")
    for pipe in pipes:
        if bird.intersects(pipe):
            _finish("Pipe collision!")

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
        queue_redraw()
    elif event is InputEventScreenTouch and event.pressed:
        _handle_tap(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _handle_tap(event.position)
    elif event is InputEventScreenDrag:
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
    queue_redraw()

func _handle_tap(pos: Vector2) -> void:
    if pos.y < 85 or pos.y > size.y - 80:
        return
    var x := pos.x / maxf(1, size.x) * W
    var y := pos.y / maxf(1, size.y - 95) * H
    match game_id:
        "flappy":
            flappy_v = -270
        "taprush":
            tap_count += 1
            score = tap_count
        "ttt":
            _tap_ttt(x, y)
        "memory":
            _tap_memory(x, y)
        "numtap":
            _tap_number(x, y)
        "aim", "balloons", "duck", "whack", "wbomb":
            score += 1
        "lights":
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
