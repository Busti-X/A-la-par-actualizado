extends Control

var main
var pulse := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _process(delta: float) -> void:
	pulse += delta
	queue_redraw()

func _draw() -> void:
	if main == null: return
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size
	if main.state == "menu":
		_draw_menu(font, size)
	elif main.state == "playing":
		_draw_hud(font, size)
	elif main.state == "paused":
		_draw_hud(font, size)
		_draw_overlay(font, size, "PAUSA", "ESC para continuar  ·  R para reiniciar")
	elif main.state == "win":
		_draw_hud(font, size)
		_draw_overlay(font, size, "LO LOGRARON A LA PAR", "El Faro del Alba está encendido")

func _draw_menu(font: Font, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a1725"))
	for i in range(8):
		var y := 80.0 + i * 80.0
		draw_circle(Vector2(size.x * 0.76 + sin(pulse * 0.4 + i) * 35, y), 130.0 + i * 12.0, Color(0.12, 0.33, 0.38, 0.08))
	# Lago de color detrás del título.
	draw_circle(Vector2(size.x * 0.73, size.y * 0.42), 180 + sin(pulse) * 8, Color("#164a56"))
	draw_circle(Vector2(size.x * 0.73, size.y * 0.42), 122 + sin(pulse * 1.2) * 5, Color("#2d766e"))
	var title := "A LA PAR"
	var subtitle := "EL CAMINO DE LOS DOS"
	draw_string(font, Vector2(92, 150), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 76, Color("#ffe4a3"))
	draw_string(font, Vector2(98, 194), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#91ddd0"))
	draw_string(font, Vector2(100, 252), "Una aventura de plataformas sobre avanzar juntos.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#d5e7dc"))
	_draw_button(Rect2(100, 335, 470, 72), "1   UN AVENTURERO", "La misma historia, a tu ritmo", Color("#e7ad61"), font)
	_draw_button(Rect2(100, 435, 470, 72), "2   DOS AVENTUREROS", "Cooperativo local en la misma pantalla", Color("#71d6d0"), font)
	draw_string(font, Vector2(100, 575), "A/D + W o ESPACIO   ·   P1", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#b2c9c3"))
	draw_string(font, Vector2(100, 603), "←/→ + ↑   ·   P2       S / ↓ resbalar   ·   E / Numpad 0 rescatar", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#b2c9c3"))
	draw_string(font, Vector2(100, 655), "ENTER / 1 / 2 para comenzar", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#789696"))
	# Dos figuras de bienvenida.
	_draw_avatar(Vector2(size.x * 0.70, 530), Color("#ffcf74"), 1.0)
	_draw_avatar(Vector2(size.x * 0.80, 530), Color("#7ee0df"), -1.0)

func _draw_button(rect: Rect2, heading: String, caption: String, color: Color, font: Font) -> void:
	draw_rect(rect, Color("#142b39"), true)
	draw_rect(rect, color, false, 3.0)
	draw_circle(Vector2(rect.position.x + 28, rect.position.y + rect.size.y * 0.5), 7 + sin(pulse * 3.0) * 2, color)
	draw_string(font, rect.position + Vector2(55, 31), heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)
	draw_string(font, rect.position + Vector2(55, 55), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#d1e2dc"))

func _draw_hud(font: Font, size: Vector2) -> void:
	var zone := clampi(main.current_zone, 0, 4)
	var accent: Color = main.zone_accents[zone]
	draw_rect(Rect2(20, 18, 410, 82), Color(0.04, 0.11, 0.16, 0.82))
	draw_rect(Rect2(20, 18, 6, 82), accent)
	draw_string(font, Vector2(44, 49), main.zone_names[zone], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#fff0c9"))
	draw_string(font, Vector2(44, 76), main.zone_subtitles[zone], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#b6d8d0"))
	var mode_text := "UN AVENTURERO" if main.mode == 1 else "COOPERATIVO LOCAL"
	draw_string(font, Vector2(size.x - 320, 44), mode_text, HORIZONTAL_ALIGNMENT_RIGHT, 280, 16, accent)
	draw_string(font, Vector2(size.x - 320, 72), "ESC pausa  ·  R reinicia", HORIZONTAL_ALIGNMENT_RIGHT, 280, 14, Color("#c5d7d1"))
	if main.message_timer > 0.0 and main.message != "":
		var w := minf(700.0, size.x - 80.0)
		var x := (size.x - w) * 0.5
		draw_rect(Rect2(x, size.y - 92, w, 50), Color(0.04, 0.11, 0.16, 0.9))
		draw_string(font, Vector2(x + 20, size.y - 60), main.message, HORIZONTAL_ALIGNMENT_CENTER, w - 40, 20, Color("#ffe6a2"))
	if main.mode == 2:
		draw_string(font, Vector2(34, size.y - 25), "P1  A/D + W   ·   P2  ←/→ + ↑   ·   resbalada: S / ↓", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b4cec9"))
	else:
		draw_string(font, Vector2(34, size.y - 25), "A/D mover   ·   W o ESPACIO saltar   ·   S resbalar   ·   E rescatar", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#b4cec9"))

func _draw_overlay(font: Font, size: Vector2, heading: String, caption: String) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.08, 0.72))
	var box := Rect2(size.x * 0.5 - 300, size.y * 0.5 - 120, 600, 240)
	draw_rect(box, Color("#142b39"), true)
	draw_rect(box, Color("#ffe0a0"), false, 3.0)
	draw_string(font, box.position + Vector2(0, 88), heading, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 34, Color("#ffe0a0"))
	draw_string(font, box.position + Vector2(0, 132), caption, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 18, Color("#d1e2dc"))
	draw_string(font, box.position + Vector2(0, 185), "R reiniciar  ·  ESC volver", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 15, Color("#97bcb5"))

func _draw_avatar(center: Vector2, color: Color, facing: float) -> void:
	draw_oval(center + Vector2(0, 35), Vector2(32, 8), Color(0,0,0,0.25))
	draw_circle(center + Vector2(0, -16), 25, color)
	draw_circle(center + Vector2(0, -45), 19, color.lightened(0.18))
	draw_circle(center + Vector2(7 * facing, -48), 4, Color("#16283a"))
	draw_line(center + Vector2(-11, 8), center + Vector2(-13, 34), Color("#16283a"), 8)
	draw_line(center + Vector2(11, 8), center + Vector2(13, 34), Color("#16283a"), 8)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-12 * facing, -61), center + Vector2(-57 * facing, -60), center + Vector2(-22 * facing, -35)]), color.lightened(0.35))

func draw_oval(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(20):
		var a := TAU * float(i) / 20.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
