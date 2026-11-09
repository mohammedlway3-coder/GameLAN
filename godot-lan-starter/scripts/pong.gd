extends Node2D

const FIELD := Vector2(1100, 620)
const PADDLE_W := 18.0
const PADDLE_H := 110.0
const BALL_R := 12.0
const SPEED := 420.0

var ball := FIELD / 2.0
var velocity := Vector2(300, 180)
var paddle_y := {1: FIELD.y / 2.0, 2: FIELD.y / 2.0}
var scores := {1: 0, 2: 0}
var local_target_y := FIELD.y / 2.0
var last_send := 0.0
var accumulator := 0.0
var status_text := "Drag on your side of the screen or use W/S and Up/Down."

func _ready() -> void:
    get_viewport().size_changed.connect(queue_redraw)
    set_process(true)

func _process(delta: float) -> void:
    var screen_size := get_viewport_rect().size
    var scale_factor := min(screen_size.x / FIELD.x, screen_size.y / FIELD.y)
    var offset := (screen_size - FIELD * scale_factor) / 2.0
    var pointer := get_viewport().get_mouse_position()
    if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        var local := (pointer - offset) / scale_factor
        local_target_y = clampf(local.y, PADDLE_H / 2.0, FIELD.y - PADDLE_H / 2.0)

    var direction := Input.get_axis("ui_up", "ui_down")
    if Input.is_key_pressed(KEY_W):
        direction -= 1.0
    if Input.is_key_pressed(KEY_S):
        direction += 1.0
    if direction != 0.0:
        local_target_y = clampf(local_target_y + direction * 520.0 * delta, PADDLE_H / 2.0, FIELD.y - PADDLE_H / 2.0)

    last_send += delta
    if last_send >= 1.0 / 30.0 and multiplayer.multiplayer_peer != null:
        last_send = 0.0
        _send_paddle.rpc_id(1, local_target_y)

    if multiplayer.is_server():
        _server_step(delta)
        accumulator += delta
        if accumulator >= 1.0 / 20.0:
            accumulator = 0.0
            _sync_state.rpc(ball, velocity, paddle_y, scores)
    queue_redraw()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenDrag:
        var size := get_viewport_rect().size
        var scale_factor := min(size.x / FIELD.x, size.y / FIELD.y)
        var offset := (size - FIELD * scale_factor) / 2.0
        var local := (event.position - offset) / scale_factor
        local_target_y = clampf(local.y, PADDLE_H / 2.0, FIELD.y - PADDLE_H / 2.0)

@rpc("any_peer", "unreliable")
func _send_paddle(y: float) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    var slot := 2 if sender != 1 else 1
    paddle_y[slot] = clampf(y, PADDLE_H / 2.0, FIELD.y - PADDLE_H / 2.0)

func _server_step(delta: float) -> void:
    if multiplayer.get_peers().size() == 0:
        paddle_y[1] = move_toward(paddle_y[1], ball.y, 300.0 * delta)
    ball += velocity * delta
    if ball.y < BALL_R or ball.y > FIELD.y - BALL_R:
        velocity.y *= -1.0
        ball.y = clampf(ball.y, BALL_R, FIELD.y - BALL_R)

    var left_rect := Rect2(34, paddle_y[1] - PADDLE_H / 2.0, PADDLE_W, PADDLE_H)
    var right_rect := Rect2(FIELD.x - 34 - PADDLE_W, paddle_y[2] - PADDLE_H / 2.0, PADDLE_W, PADDLE_H)
    var ball_rect := Rect2(ball - Vector2.ONE * BALL_R, Vector2.ONE * BALL_R * 2.0)
    if ball_rect.intersects(left_rect) and velocity.x < 0:
        velocity.x = absf(velocity.x) * 1.04
        velocity.y += (ball.y - paddle_y[1]) * 2.2
    elif ball_rect.intersects(right_rect) and velocity.x > 0:
        velocity.x = -absf(velocity.x) * 1.04
        velocity.y += (ball.y - paddle_y[2]) * 2.2

    velocity.y = clampf(velocity.y, -620.0, 620.0)
    if ball.x < -BALL_R:
        scores[2] += 1
        _reset_ball(1)
    elif ball.x > FIELD.x + BALL_R:
        scores[1] += 1
        _reset_ball(-1)

func _reset_ball(direction: float) -> void:
    ball = FIELD / 2.0
    velocity = Vector2(300.0 * direction, randf_range(-180.0, 180.0))

@rpc("authority", "unreliable")
func _sync_state(new_ball: Vector2, new_velocity: Vector2, new_paddles: Dictionary, new_scores: Dictionary) -> void:
    ball = new_ball
    velocity = new_velocity
    paddle_y = new_paddles
    scores = new_scores

func _draw() -> void:
    var screen := get_viewport_rect().size
    var scale_factor := min(screen.x / FIELD.x, screen.y / FIELD.y)
    var offset := (screen - FIELD * scale_factor) / 2.0
    draw_set_transform(offset, 0.0, Vector2.ONE * scale_factor)
    draw_rect(Rect2(Vector2.ZERO, FIELD), Color("#101827"), true)
    for y in range(0, int(FIELD.y), 32):
        draw_rect(Rect2(FIELD.x / 2.0 - 2, y, 4, 18), Color("#64748b"), true)
    draw_rect(Rect2(34, paddle_y[1] - PADDLE_H / 2.0, PADDLE_W, PADDLE_H), Color("#facc15"), true)
    draw_rect(Rect2(FIELD.x - 34 - PADDLE_W, paddle_y[2] - PADDLE_H / 2.0, PADDLE_W, PADDLE_H), Color("#38bdf8"), true)
    draw_circle(ball, BALL_R, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(FIELD.x * 0.39, 58), str(scores[1]), HORIZONTAL_ALIGNMENT_CENTER, 100, 42, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(FIELD.x * 0.57, 58), str(scores[2]), HORIZONTAL_ALIGNMENT_CENTER, 100, 42, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(20, FIELD.y - 20), status_text, HORIZONTAL_ALIGNMENT_LEFT, FIELD.x - 40, 18, Color("#cbd5e1"))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
