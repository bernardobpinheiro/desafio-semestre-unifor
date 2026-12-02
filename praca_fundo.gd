extends Node2D
class_name PracaFundo
# Cenário: praça central à noite (1280x720).

const W := 1280.0
const HORIZON := 430.0

var stars: Array = []
var buildings: Array = []
var _t := 0.0

func _ready() -> void:
	z_index = -100
	var rng := RandomNumberGenerator.new()
	rng.seed = 48
	for i in 70:
		stars.append([Vector2(rng.randf_range(0, W), rng.randf_range(0, 300)),
			rng.randf_range(0.8, 2.0), rng.randf_range(0, TAU)])
	var x := -20.0
	while x < W + 20.0:
		var w := rng.randf_range(60, 130)
		var h := rng.randf_range(70, 190)
		var rect := Rect2(x, HORIZON - h, w, h)
		var wins: Array = []
		var wy := rect.position.y + 14
		while wy < HORIZON - 12:
			var wx := rect.position.x + 10
			while wx < rect.end.x - 14:
				if rng.randf() < 0.3:
					wins.append(Vector2(wx, wy))
				wx += 20
			wy += 24
		buildings.append([rect, Color("#161c3c").lerp(Color("#232b55"), rng.randf()), wins])
		x += w + rng.randf_range(0, 10)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	# céu
	var top := Color("#0b1030")
	var bot := Color("#2b3665")
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, HORIZON + 10), Vector2(0, HORIZON + 10)]),
		PackedColorArray([top, top, bot, bot]))

	# estrelas
	for s in stars:
		var a := 0.55 + 0.45 * sin(_t * 1.5 + s[2])
		draw_circle(s[0], s[1], Color(1, 1, 0.95, a))

	# lua
	var moon := Vector2(1030, 110)
	for i in 8:
		draw_circle(moon, 42.0 + i * 10.0, Color(1, 0.97, 0.8, 0.03))
	draw_circle(moon, 42.0, Color("#f7f1cf"))
	draw_circle(moon + Vector2(-12, -8), 9.0, Color("#e9e1b8"))
	draw_circle(moon + Vector2(14, 12), 6.0, Color("#e9e1b8"))

	# prédios ao fundo
	for b in buildings:
		var r: Rect2 = b[0]
		draw_rect(r, b[1])
		for wpos in b[2]:
			draw_rect(Rect2(wpos, Vector2(8, 11)), Color("#f3d98a"))

	# chão
	var g1 := Color("#323962")
	var g2 := Color("#171a33")
	draw_polygon(PackedVector2Array([Vector2(0, HORIZON), Vector2(W, HORIZON), Vector2(W, 720), Vector2(0, 720)]),
		PackedColorArray([g1, g1, g2, g2]))
	for y in [440.0, 455.0, 476.0, 504.0, 540.0, 586.0, 646.0]:
		draw_line(Vector2(0, y), Vector2(W, y), Color(1, 1, 1, 0.05), 2.0)
	for gx in range(-500, 1800, 150):
		draw_line(Vector2(640 + (gx - 640) * 0.25, HORIZON), Vector2(gx, 720), Color(1, 1, 1, 0.05), 2.0)

	# árvores
	_tree(60.0)
	_tree(1190.0)

	# poste de luz (esquerda)
	var lamp := Vector2(170, 252)
	draw_rect(Rect2(165, 252, 10, 272), Color("#0e1229"))
	draw_rect(Rect2(150, 236, 40, 16), Color("#0e1229"))
	for i in 14:
		draw_circle(lamp, 180.0 - i * 12.0, Color(1, 0.85, 0.5, 0.022))
	draw_circle(lamp, 9.0, Color("#ffe9a8"))
	_ellipse(Vector2(170, 530), 170.0, 30.0, Color(1, 0.85, 0.5, 0.10))

	# banco (direita)
	var by := 520.0
	draw_rect(Rect2(960, by - 48, 220, 10), Color("#4a3a52"))
	draw_rect(Rect2(960, by - 30, 220, 12), Color("#5a4764"))
	draw_rect(Rect2(972, by - 18, 10, 30), Color("#1a1830"))
	draw_rect(Rect2(1158, by - 18, 10, 30), Color("#1a1830"))

func _tree(x: float) -> void:
	draw_rect(Rect2(x - 9, 300, 18, 140), Color("#0d1426"))
	draw_circle(Vector2(x, 270), 72.0, Color("#0f1c30"))
	draw_circle(Vector2(x - 52, 318), 52.0, Color("#112137"))
	draw_circle(Vector2(x + 52, 318), 52.0, Color("#112137"))
	draw_circle(Vector2(x - 14, 252), 34.0, Color("#16304a"))

func _ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
