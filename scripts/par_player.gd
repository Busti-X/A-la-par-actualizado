extends CharacterBody2D

signal action_sound(kind: String, position: Vector2)
signal rescue_requested(position: Vector2)

var player_id := 1
var main
var mode_color := Color("#ffcf74")
var speed := 300.0
var acceleration := 1800.0
var gravity := 1500.0
var jump_velocity := -560.0
var coyote := 0.0
var jump_buffer := 0.0
var was_on_floor := false
var slide_timer := 0.0
var squash := 1.0
var stretch := 1.0
var rescued_timer := 0.0
var victory := false
var anim_time := 0.0
var facing := 1.0
var last_jump := false
var last_slide := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(38, 62)
	shape.shape = rect
	shape.position = Vector2(0, -31)
	add_child(shape)
	z_index = 4
	queue_redraw()

func _physics_process(delta: float) -> void:
	if main == null or main.state != "playing":
		velocity = Vector2.ZERO
		queue_redraw()
		return
	anim_time += delta
	if rescued_timer > 0: rescued_timer -= delta
	var left := Input.is_key_pressed(KEY_A) if player_id == 1 else Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_key_pressed(KEY_D) if player_id == 1 else Input.is_key_pressed(KEY_RIGHT)
	var jump := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE) if player_id == 1 else Input.is_key_pressed(KEY_UP)
	var slide := Input.is_key_pressed(KEY_S) if player_id == 1 else Input.is_key_pressed(KEY_DOWN)
	var rescue := Input.is_key_pressed(KEY_E) if player_id == 1 else Input.is_key_pressed(KEY_KP_0)
	var axis := float(int(right) - int(left))
	if axis != 0: facing = sign(axis)
	if is_on_floor(): coyote = 0.11
	else: coyote = maxf(0.0, coyote - delta)
	if jump and not last_jump: jump_buffer = 0.12
	else: jump_buffer = maxf(0.0, jump_buffer - delta)
	if jump_buffer > 0 and coyote > 0:
		velocity.y = jump_velocity
		jump_buffer = 0.0
		coyote = 0.0
		squash = 0.76
		stretch = 1.18
		action_sound.emit("jump", global_position)
	if not is_on_floor(): velocity.y += gravity * delta
	var target_speed := axis * speed
	if slide_timer > 0:
		slide_timer -= delta
		target_speed = axis * 500.0
		velocity.x = move_toward(velocity.x, target_speed, acceleration * 1.7 * delta)
	else:
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
		if slide and abs(axis) > 0.1 and is_on_floor() and not last_slide:
			slide_timer = 0.30
			squash = 1.20
			action_sound.emit("slide", global_position)
	if abs(axis) < 0.01 and is_on_floor() and slide_timer <= 0: velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
	if rescue and main.mode == 2: rescue_requested.emit(global_position)
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		squash = 1.25
		stretch = 0.86
		action_sound.emit("land", global_position)
	was_on_floor = is_on_floor()
	last_jump = jump
	last_slide = slide
	squash = move_toward(squash, 1.0, delta * 5.0)
	stretch = move_toward(stretch, 1.0, delta * 5.0)
	queue_redraw()

func play_rescue_animation() -> void:
	rescued_timer = 0.65
	squash = 0.7
	stretch = 1.35
	queue_redraw()

func play_victory_animation() -> void:
	victory = true
	velocity = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var slide := slide_timer > 0
	var airborne := not is_on_floor()
	var bob := sin(anim_time * (10.0 if abs(velocity.x) > 40 else 3.0)) * (3.0 if is_on_floor() and abs(velocity.x) > 40 else 1.0)
	var body_scale := Vector2(stretch, squash)
	var body_center := Vector2(0, -40 + bob)
	if slide: body_center.y += 17
	# Sombra suave.
	draw_oval(Vector2(0, 0), Vector2(27, 7), Color(0,0,0,0.22))
	# Capa y bufanda, más expresivas al saltar y resbalar.
	var scarf := mode_color.lightened(0.35)
	if slide:
		draw_colored_polygon(PackedVector2Array([Vector2(-28 * facing, -34), Vector2(-60 * facing, -22), Vector2(-28 * facing, -12)]), scarf)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-13 * facing, -46), Vector2(-48 * facing, -45 + sin(anim_time * 8.0) * 4), Vector2(-22 * facing, -28)]), scarf)
	# Cuerpo y cabeza.
	draw_set_transform(body_center, 0.0, body_scale)
	draw_circle(Vector2(0, 0), 20, mode_color)
	draw_circle(Vector2(0, -24), 16, mode_color.lightened(0.18))
	draw_circle(Vector2(6 * facing, -27), 3.5, Color("#152538"))
	draw_circle(Vector2(11 * facing, -27), 1.4, Color("#fff4ca"))
	# Pies/estela de movimiento.
	var step := sin(anim_time * 12.0) * 5.0 if abs(velocity.x) > 35 and is_on_floor() else 0.0
	if slide:
		draw_line(Vector2(-17, 15), Vector2(22, 15), Color("#122d3b"), 8)
	else:
		draw_line(Vector2(-10, 17), Vector2(-13 + step, 31), Color("#122d3b"), 7)
		draw_line(Vector2(10, 17), Vector2(13 - step, 31), Color("#122d3b"), 7)
	# Indicador de jugador.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(0, -80), 5, Color("#fff1c2"))
	if victory:
		var star_y := -110 + sin(anim_time * 4.0) * 6
		draw_circle(Vector2(0, star_y), 10, Color("#ffe57b"))
	if rescued_timer > 0:
		draw_arc(Vector2.ZERO, 42 + (0.65 - rescued_timer) * 30, 0, TAU, 24, Color("#9ee8e0", rescued_timer), 4)

func draw_oval(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(20):
		var a := TAU * float(i) / 20.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
