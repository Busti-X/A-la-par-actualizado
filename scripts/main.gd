extends Node2D

const PLAYER_SCRIPT = preload("res://scripts/par_player.gd")
const AUDIO_SCRIPT = preload("res://scripts/par_audio.gd")

const VIEW_SIZE := Vector2(1280, 720)
const ZONE_WIDTH := 1800.0
const ZONE_COUNT := 5
const WORLD_WIDTH := ZONE_WIDTH * ZONE_COUNT
const GROUND_Y := 600.0

var mode := 0 # 1 = individual, 2 = cooperativo local
var state := "menu"
var players: Array = []
var world_bodies: Array = []
var gate_bodies: Array = []
var pad_rects: Array = []
var checkpoints: Array = []
var current_zone := 0
var last_checkpoint := Vector2(120, 500)
var camera: Camera2D
var hud: Control
var audio
var particles: Array = []
var gate_flash: Array = []
var message := "Elegí un modo para comenzar"
var message_timer := 0.0
var time_played := 0.0
var zone_names := ["Bosque de los Ecos", "Río de las Piedras", "Cantera Silenciosa", "Montaña del Viento", "Faro del Alba"]
var zone_subtitles := ["Escuchen el camino", "Crucen sin separarse", "Observen y coordinen", "Sostengan el paso", "Enciendan juntos la luz"]
var zone_colors := [Color("#183f3b"), Color("#164662"), Color("#44365d"), Color("#5a354b"), Color("#714b35")]
var zone_accents := [Color("#8bd6ad"), Color("#6fd7e8"), Color("#cda5ff"), Color("#f3a778"), Color("#ffd76b")]

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#0d1927"))
	audio = AUDIO_SCRIPT.new()
	audio.name = "AlaParAudio"
	add_child(audio)
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HUDLayer"
	add_child(hud_layer)
	hud = preload("res://scripts/par_hud.gd").new()
	hud.name = "HUD"
	hud.main = self
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud)
	queue_redraw()

func _process(delta: float) -> void:
	if state == "playing":
		time_played += delta
		_update_camera(delta)
		_update_progress()
		_update_particles(delta)
		_check_falls()
		_check_gates()
		_check_goal()
		if int(time_played) % 7 == 0 and fmod(time_played, 7.0) < delta:
			audio.breath_note(current_zone)
	elif state == "menu":
		time_played += delta
	_update_message(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if state == "menu":
			if event.keycode == KEY_1 or event.keycode == KEY_KP_1:
				start_game(1)
			elif event.keycode == KEY_2 or event.keycode == KEY_KP_2:
				start_game(2)
		elif state == "playing":
			if event.keycode == KEY_ESCAPE:
				state = "paused"
				message = "Pausa — presionen ESC para continuar"
				message_timer = 99.0
			elif event.keycode == KEY_R:
				reset_run()
		elif state == "paused":
			if event.keycode == KEY_ESCAPE:
				state = "playing"
				message_timer = 0.0
			elif event.keycode == KEY_R:
				reset_run()
		elif state == "win":
			if event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
				start_game(mode)
			elif event.keycode == KEY_ESCAPE:
				return_to_menu()
	if event is InputEventMouseButton and event.pressed:
		var p := get_viewport().get_mouse_position()
		if state == "menu":
			if Rect2(390, 355, 500, 70).has_point(p): start_game(1)
			elif Rect2(390, 445, 500, 70).has_point(p): start_game(2)
		elif state == "paused" and Rect2(430, 350, 420, 66).has_point(p):
			state = "playing"
		elif state == "win" and Rect2(390, 485, 500, 68).has_point(p):
			start_game(mode)

func start_game(selected_mode: int) -> void:
	mode = selected_mode
	state = "playing"
	current_zone = 0
	time_played = 0.0
	last_checkpoint = Vector2(120, 500)
	message = "Avanzá a tu propio ritmo" if mode == 1 else "Dos aventureros, un mismo camino"
	message_timer = 4.5
	_clear_world()
	_build_world()
	_spawn_players()
	audio.unlock_audio()
	audio.start_song()
	_update_camera(1.0)

func return_to_menu() -> void:
	state = "menu"
	_clear_world()
	message = "Elegí un modo para comenzar"
	message_timer = 0.0

func reset_run() -> void:
	if state == "win": return
	state = "playing"
	current_zone = 0
	last_checkpoint = Vector2(120, 500)
	message = "El camino vuelve a abrirse"
	message_timer = 2.0
	_clear_world()
	_build_world()
	_spawn_players()
	audio.blip(180.0, 0.12, 0.16)

func _clear_world() -> void:
	for body in world_bodies:
		if is_instance_valid(body): body.queue_free()
	for body in gate_bodies:
		if is_instance_valid(body): body.queue_free()
	for p in players:
		if is_instance_valid(p): p.queue_free()
	world_bodies.clear()
	gate_bodies.clear()
	players.clear()
	pad_rects.clear()
	checkpoints.clear()
	particles.clear()
	gate_flash.clear()
	if camera and is_instance_valid(camera):
		camera.queue_free()
		camera = null

func _build_world() -> void:
	for zone in range(ZONE_COUNT):
		var x0 := zone * ZONE_WIDTH
		# Cada zona tiene un tramo firme, un salto central y un regreso seguro.
		_add_platform(Rect2(x0, GROUND_Y, 1360, 180))
		_add_platform(Rect2(x0 + 1480, GROUND_Y, 320, 180))
		_add_platform(Rect2(x0 + 230, 480 - (zone % 2) * 26, 230, 28))
		_add_platform(Rect2(x0 + 600, 390 + (zone % 3) * 22, 230, 28))
		_add_platform(Rect2(x0 + 980, 500 - (zone % 2) * 35, 220, 28))
		_add_platform(Rect2(x0 + 1240, 370 + (zone % 2) * 34, 180, 28))
		if zone == 1:
			_add_platform(Rect2(x0 + 420, 315, 150, 24))
			_add_platform(Rect2(x0 + 840, 270, 180, 24))
		if zone == 3:
			_add_platform(Rect2(x0 + 540, 300, 160, 24))
			_add_platform(Rect2(x0 + 1120, 260, 180, 24))
		checkpoints.append(Vector2(x0 + 100, 530))
		# Dos pads separados convierten cada puerta en un acto de coordinación.
		pad_rects.append([Rect2(x0 + 1380, 560, 56, 38), Rect2(x0 + 1450, 560, 56, 38)])
		_add_gate(zone)
	# El faro se mantiene como plataforma elevada y meta visible.
	_add_platform(Rect2(WORLD_WIDTH - 470, 470, 180, 28))
	_add_platform(Rect2(WORLD_WIDTH - 250, 360, 170, 28))

func _add_platform(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	world_bodies.append(body)

func _add_gate(zone: int) -> void:
	var x0 := zone * ZONE_WIDTH
	var body := StaticBody2D.new()
	body.name = "CoopGate_%02d" % zone
	body.position = Vector2(x0 + 1715, 420)
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(34, 360)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	gate_bodies.append(body)
	gate_flash.append(0.0)

func _spawn_players() -> void:
	for i in range(mode):
		var p = PLAYER_SCRIPT.new()
		p.player_id = i + 1
		p.mode_color = Color("#ffcf74") if i == 0 else Color("#7ee0df")
		p.position = last_checkpoint + Vector2(i * 42, 0)
		p.main = self
		p.action_sound.connect(_on_player_action)
		p.rescue_requested.connect(_on_rescue_requested)
		add_child(p)
		players.append(p)
	camera = Camera2D.new()
	camera.position = Vector2(640, 360)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	camera.limit_left = 0
	camera.limit_right = int(WORLD_WIDTH)
	camera.limit_top = 0
	camera.limit_bottom = 720
	camera.enabled = true
	add_child(camera)

func _update_camera(delta: float) -> void:
	if not camera or players.is_empty(): return
	var center := Vector2.ZERO
	for p in players: center += p.position
	center /= players.size()
	var target_x := clampf(center.x, VIEW_SIZE.x * 0.5, WORLD_WIDTH - VIEW_SIZE.x * 0.5)
	var target_y := clampf(center.y, 360.0, 440.0)
	camera.position = camera.position.lerp(Vector2(target_x, target_y), minf(1.0, delta * 5.5))

func _update_progress() -> void:
	if players.is_empty(): return
	var farthest := 0.0
	for p in players: farthest = maxf(farthest, p.position.x)
	current_zone = clampi(int(farthest / ZONE_WIDTH), 0, ZONE_COUNT - 1)
	if farthest > last_checkpoint.x + 500 and current_zone < checkpoints.size():
		last_checkpoint = checkpoints[current_zone]

func _check_falls() -> void:
	for p in players:
		if p.position.y > 820:
			p.position = last_checkpoint + Vector2(players.find(p) * 42, -30)
			p.velocity = Vector2.ZERO
			p.play_rescue_animation()
			message = "¡Rescate! Vuelvan a intentarlo juntos"
			message_timer = 2.2
			audio.rescue()

func _check_gates() -> void:
	for i in range(gate_bodies.size()):
		if gate_bodies[i] == null: continue
		var pads: Array = pad_rects[i]
		var first_on := false
		var second_on := false
		for p in players:
			first_on = first_on or pads[0].grow(8).has_point(p.position)
			second_on = second_on or pads[1].grow(8).has_point(p.position)
		var open := (first_on and second_on) if mode == 2 else (first_on or second_on)
		if open and gate_bodies[i].get_meta("open", false) != true:
			gate_bodies[i].set_meta("open", true)
			gate_bodies[i].get_child(0).set_deferred("disabled", true)
			gate_flash[i] = 1.0
			message = "Mecanismo sincronizado" if mode == 2 else "Paso despejado"
			message_timer = 2.0
			audio.cooperate()
		if gate_flash[i] > 0: gate_flash[i] = maxf(0.0, gate_flash[i] - get_process_delta_time())

func _check_goal() -> void:
	if current_zone < 4: return
	var goal := Rect2(WORLD_WIDTH - 190, 240, 160, 140)
	var reached := false
	for p in players:
		if goal.has_point(p.position): reached = true
	if reached:
		if mode == 1 or _both_near_goal():
			state = "win"
			message = "El Faro del Alba vuelve a iluminarse"
			message_timer = 99.0
			audio.fanfare()
			for p in players: p.play_victory_animation()

func _both_near_goal() -> bool:
	if players.size() < 2: return false
	return players[0].position.distance_to(players[1].position) < 160.0

func _on_player_action(kind: String, position: Vector2) -> void:
	if kind == "jump":
		audio.jump()
		_spawn_dust(position, Color("#ffe0a1"), 5)
	elif kind == "slide":
		audio.slide()
		_spawn_dust(position + Vector2(0, 20), Color("#b8e3d3"), 8)
	elif kind == "land":
		_spawn_dust(position + Vector2(0, 24), Color("#f7d9a2"), 4)

func _on_rescue_requested(position: Vector2) -> void:
	for p in players:
		if p.position.distance_to(position) < 120.0 and p.position.y > 650:
			p.position = last_checkpoint
			p.velocity = Vector2.ZERO
		message = "Se tendieron la mano"
		message_timer = 1.8
		audio.rescue()

func _spawn_dust(position: Vector2, color: Color, amount: int) -> void:
	for i in amount:
		particles.append({"p": position + Vector2(randf_range(-16, 16), randf_range(-4, 6)), "v": Vector2(randf_range(-70, 70), randf_range(-120, -30)), "life": randf_range(0.25, 0.55), "c": color})

func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		particles[i].life -= delta
		particles[i].p += particles[i].v * delta
		particles[i].v.y += 280.0 * delta
		if particles[i].life <= 0: particles.remove_at(i)

func _update_message(delta: float) -> void:
	if message_timer < 90.0: message_timer = maxf(0.0, message_timer - delta)

func _draw() -> void:
	if state == "menu": return
	var view_left := camera.position.x - VIEW_SIZE.x * 0.5 if camera else 0.0
	var view_right := view_left + VIEW_SIZE.x
	var zone := clampi(int((view_left + VIEW_SIZE.x * 0.5) / ZONE_WIDTH), 0, 4)
	# Cielo y bandas de atmósfera.
	draw_rect(Rect2(view_left - 80, 0, VIEW_SIZE.x + 160, 720), zone_colors[zone])
	for band in range(5):
		var c: Color = zone_colors[zone].lightened(0.04 * band)
		draw_rect(Rect2(view_left - 80, band * 105, VIEW_SIZE.x + 160, 106), c)
	# Montañas lejanas y vegetación dibujada en capas.
	for m in range(-2, 10):
		var mx := floorf(view_left / 360.0) * 360.0 + m * 360.0
		var mh := 150.0 + fmod(abs(mx) * 0.17, 150.0)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 240, 600), Vector2(mx + 40, 600 - mh), Vector2(mx + 320, 600)]), zone_colors[zone].darkened(0.22))
	for tree_x in range(int(view_left / 160.0) - 1, int(view_right / 160.0) + 2):
		var tx := tree_x * 160.0 + 90.0
		var sway := sin(time_played * 2.0 + tx * 0.03) * 5.0
		draw_rect(Rect2(tx - 7, 490, 14, 110), Color("#4f342d"))
		draw_circle(Vector2(tx + sway, 450), 52, zone_accents[zone].darkened(0.32))
		draw_circle(Vector2(tx + sway - 24, 470), 35, zone_accents[zone].darkened(0.18))
	# Plataformas visibles.
	for body in world_bodies:
		if not is_instance_valid(body): continue
		var rect := Rect2(body.position - body.get_child(0).shape.size * 0.5, body.get_child(0).shape.size)
		if rect.position.x > view_right + 80 or rect.end.x < view_left - 80: continue
		var top := rect.position.y
		draw_rect(rect, Color("#193239"))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 9)), zone_accents[clampi(int(rect.position.x / ZONE_WIDTH), 0, 4)])
		for stone in range(int(rect.size.x / 46.0)):
			draw_line(Vector2(rect.position.x + stone * 46 + 14, top + 16), Vector2(rect.position.x + stone * 46 + 38, top + 16), Color(1,1,1,0.08), 2.0)
	# Pads and puertas.
	for i in range(pad_rects.size()):
		var pads = pad_rects[i]
		for j in 2:
			var active := false
			for p in players:
				active = active or pads[j].grow(8).has_point(p.position)
			draw_rect(pads[j], zone_accents[i].lightened(0.2) if active else zone_accents[i].darkened(0.25), true)
			draw_rect(pads[j], Color("#f8e8bd"), false, 3.0)
			draw_circle(pads[j].get_center(), 8, Color(1,1,1,0.5) if active else Color(1,1,1,0.18))
	# Faro y haces de luz.
	var beacon_x := WORLD_WIDTH - 110.0
	draw_rect(Rect2(beacon_x - 28, 205, 56, 260), Color("#372a2d"))
	draw_rect(Rect2(beacon_x - 45, 205, 90, 22), zone_accents[4])
	draw_circle(Vector2(beacon_x, 177), 31 + sin(time_played * 3.0) * 4.0, Color(1.0, 0.84, 0.36, 0.85))
	draw_colored_polygon(PackedVector2Array([Vector2(beacon_x - 20, 180), Vector2(beacon_x + 20, 180), Vector2(beacon_x + 330, 330), Vector2(beacon_x - 330, 330)]), Color(1.0, 0.8, 0.3, 0.08))
	for particle in particles:
		draw_circle(particle.p, 3.0 + particle.life * 3.0, particle.c * Color(1,1,1,clampf(particle.life * 2.5, 0, 1)))
	# Destellos de puertas activadas.
	for i in range(gate_flash.size()):
		if gate_flash[i] > 0:
			var gx := i * ZONE_WIDTH + 1715.0
			draw_circle(Vector2(gx, 420), 50 + gate_flash[i] * 80, Color(1,0.9,0.4,gate_flash[i] * 0.16))
