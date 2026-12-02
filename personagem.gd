extends Node2D
class_name Personagem
# Personagem 2D desenhado por código (estilo flat), origem = centro dos pés.
# Uso:  var bia := Personagem.create("bia")
#       bia.set_expression("sad")   # neutral, smile, happy, sad, worried, surprised
#       bia.talking = true          # mexe a boca
#       await bia.walk_to(900, 2.0).finished

const HEAD := Vector2(0, -225)

var display_name := ""
var role := ""
var skin := Color("#c98b5e")
var hair_color := Color("#4a3020")
var hair_style := "short"          # short, curly, afro, bun, messy, buzz, long, ponytail
var shirt := Color("#e8edf5")
var sleeve := Color("#e8edf5")
var pants := Color("#2e3a5c")
var shoes := Color("#2a2a2e")
var accent := Color("#3b6bb5")
var extras: Array = []             # straps, headphones, crossbody, glasses, beard, lanyard, laptop, apron, cardigan, mug, hood, stripe, lashes, earrings
var blush := false

var expression := "neutral"
var facing := 1                    # 1 ou -1 (espelha acessórios assimétricos)
var look := 0.0                    # -1 (esquerda) .. 1 (direita): direção do olhar
var talking := false
var walking := false
var waving := false                # acena com a mão direita

var _t := 0.0
var _blink_timer := 2.0
var _blinking := false
var _sb_cache := {}

static func create(id: String) -> Personagem:
	var p := Personagem.new()
	p.apply_preset(id)
	return p

func apply_preset(id: String) -> void:
	match id:
		"alex":
			display_name = "Alex"; role = "protagonista"
			skin = Color("#c98b5e"); hair_color = Color("#4a3020"); hair_style = "short"
			shirt = Color("#e8edf5"); sleeve = shirt; pants = Color("#2e3a5c")
			accent = Color("#3b6bb5"); extras = ["straps"]; blush = true
			# aparência escolhida na criação do personagem (Jogo.variaveis)
			var j: Node = Engine.get_main_loop().root.get_node_or_null("Jogo") if Engine.get_main_loop() is SceneTree else null
			if j != null:
				var v: Dictionary = j.variaveis
				display_name = str(v.get("nome", "Alex"))
				shirt = Color(str(v.get("cor_roupa", "#e8edf5"))); sleeve = shirt
				skin = Color(str(v.get("pele", "#c98b5e")))
				hair_style = str(v.get("cabelo", "short"))
				if str(v.get("tratamento", "ele")) == "ela":
					extras = ["straps", "lashes", "earrings"]
					pants = Color("#3b4670")
		"bia":
			display_name = "Bia"; role = "melhor amiga"
			skin = Color("#a4673f"); hair_color = Color("#3a2418"); hair_style = "curly"
			shirt = Color("#f4a39a"); sleeve = shirt; pants = Color("#4d4a78")
			accent = Color("#f5b83d"); extras = ["headphones", "crossbody"]; blush = true
		"rafa":
			display_name = "Rafa"; role = "monitor"
			skin = Color("#8c5a3a"); hair_color = Color("#1c1816"); hair_style = "short"
			shirt = Color("#1f4a52"); sleeve = shirt; pants = Color("#272c42")
			extras = ["beard", "lanyard"]
		"tiago":
			display_name = "Tiago"; role = "colega rival"
			skin = Color("#e9b995"); hair_color = Color("#7a5a3e"); hair_style = "messy"
			shirt = Color("#20264a"); sleeve = shirt; pants = Color("#1f2540")
			extras = ["hood", "laptop"]
		"iara":
			display_name = "Iara"; role = "colega quieta"
			skin = Color("#9a6038"); hair_color = Color("#15110f"); hair_style = "afro"
			shirt = Color("#efc65a"); sleeve = shirt; pants = Color("#3c5a3e")
			extras = ["glasses", "stripe"]
		"lucia":
			display_name = "Dra. Lúcia"; role = "psicóloga NAMI"
			skin = Color("#8e5a3d"); hair_color = Color("#b8b8bd"); hair_style = "bun"
			shirt = Color("#5b8a4a"); sleeve = shirt; pants = Color("#4a5578")
			extras = ["cardigan", "mug"]
		"helena":
			display_name = "Profa. Helena"; role = "Cálculo I"
			skin = Color("#d9a07a"); hair_color = Color("#9a9aa3"); hair_style = "bun"
			shirt = Color("#6d597a"); sleeve = shirt; pants = Color("#2e2a3e")
			accent = Color("#f2e6c8"); extras = ["glasses", "lashes", "earrings"]
		"professor":
			display_name = "Professor"; role = "Lógica / Discreta"
			skin = Color("#b07a52"); hair_color = Color("#2b2b30"); hair_style = "buzz"
			shirt = Color("#457b9d"); sleeve = shirt; pants = Color("#2a2f45")
			extras = ["glasses", "beard"]
		"socorro":
			display_name = "D. Socorro"; role = "cantina"
			skin = Color("#8a5638"); hair_color = Color("#3f3f46"); hair_style = "bun"
			shirt = Color("#c62f35"); sleeve = shirt; pants = Color("#5a3b2e")
			extras = ["apron"]; blush = true

func set_expression(e: String) -> void:
	expression = e

func walk_to(x: float, duration: float) -> Tween:
	walking = true
	var tw := create_tween()
	tw.tween_property(self, "position:x", x, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.finished.connect(_stop_walk)
	return tw

func _stop_walk() -> void:
	walking = false

func _ready() -> void:
	_t = randf() * 10.0

func _process(delta: float) -> void:
	_t += delta
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		if _blinking:
			_blinking = false
			_blink_timer = randf_range(2.5, 5.0)
		else:
			_blinking = true
			_blink_timer = 0.12
	queue_redraw()

# ------------------------------------------------------------------ desenho

func _draw() -> void:
	var breath := sin(_t * 2.2) * 1.5
	var bounce := 0.0
	if walking:
		bounce = -absf(sin(_t * 12.0)) * 8.0

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_ellipse(Vector2(0, 2), 58.0, 11.0, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2(0, bounce), 0.0, Vector2(float(facing), 1.0 + breath * 0.004))

	var head := HEAD

	# ---- atrás do corpo
	if extras.has("hood"):
		draw_circle(head + Vector2(0, 8), 56.0, Color("#1b2140"))
	match hair_style:
		"curly":
			draw_circle(head + Vector2(0, 2), 48.0, hair_color)
			for k in 13:
				var a := deg_to_rad(150.0 + k * 20.0)
				draw_circle(head + Vector2(cos(a), sin(a)) * 46.0, 13.0, hair_color)

		"afro":
			draw_circle(head + Vector2(0, -6), 57.0, hair_color)
		"bun":
			draw_circle(head + Vector2(0, -44), 16.0, hair_color)
		"long":
			draw_circle(head + Vector2(0, -4), 46.0, hair_color)
			_rr(Rect2(head.x - 50, head.y - 6, 100, 84), hair_color, 26)
		"ponytail":
			draw_circle(head + Vector2(0, -4), 43.0, hair_color)
			draw_circle(head + Vector2(42, -26), 13.0, hair_color.darkened(0.15))
			_rr(Rect2(head.x + 34, head.y - 24, 22, 78), hair_color, 11)

	# ---- pernas e sapatos
	_rr(Rect2(-25, -92, 22, 80), pants, 8)
	_rr(Rect2(3, -92, 22, 80), pants, 8)
	_rr(Rect2(-29, -14, 28, 14), shoes, 7)
	_rr(Rect2(1, -14, 28, 14), shoes, 7)

	# ---- tronco
	_rr(Rect2(-42, -188, 84, 104), shirt, 20)
	if extras.has("cardigan"):
		_rr(Rect2(-16, -188, 32, 100), Color("#f4f1e8"), 6)
	if extras.has("stripe"):
		_rr(Rect2(-20, -172, 16, 66), Color("#ee6aa0"), 5)
		_rr(Rect2(2, -172, 16, 66), Color("#4db3e6"), 5)
	if extras.has("straps"):
		_rr(Rect2(-33, -186, 12, 92), accent, 4)
		_rr(Rect2(21, -186, 12, 92), accent, 4)
	if extras.has("apron"):
		_rr(Rect2(-30, -172, 60, 88), Color("#f6f1e6"), 10)
		draw_line(Vector2(-22, -172), Vector2(-14, -188), Color("#f6f1e6"), 4.0)
		draw_line(Vector2(22, -172), Vector2(14, -188), Color("#f6f1e6"), 4.0)
	if extras.has("lanyard"):
		var gold := Color("#e6b93c")
		draw_line(Vector2(-14, -188), Vector2(0, -132), gold, 4.0, true)
		draw_line(Vector2(14, -188), Vector2(0, -132), gold, 4.0, true)
		_rr(Rect2(-11, -134, 22, 30), Color("#f4f1e8"), 4)
		_rr(Rect2(-11, -134, 22, 8), Color("#2a9d8f"), 3)
		# texto "CC" sem espelhar
		draw_set_transform(Vector2(0, bounce), 0.0, Vector2(1.0, 1.0 + breath * 0.004))
		var tx := -40.0 if facing == 1 else 14.0
		draw_string(ThemeDB.fallback_font, Vector2(tx, -112), "CC", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, gold)
		draw_set_transform(Vector2(0, bounce), 0.0, Vector2(float(facing), 1.0 + breath * 0.004))
	if extras.has("crossbody"):
		var tan := Color("#d9b27c")
		draw_line(Vector2(-30, -186), Vector2(44, -100), tan, 6.0, true)
		_rr(Rect2(28, -120, 34, 30), tan, 8)

	# ---- braços e mãos
	_rr(Rect2(-60, -184, 20, 78), sleeve, 10)
	if waving:
		var ang := -1.05 + sin(_t * 7.0) * 0.28
		var ombro := Vector2(48, -176)
		var mao := ombro + Vector2(cos(ang), sin(ang)) * 74.0
		draw_line(ombro, mao, sleeve, 20.0, true)
		draw_circle(ombro, 10.0, sleeve)
		draw_circle(mao, 11.0, skin)
	else:
		_rr(Rect2(40, -184, 20, 78), sleeve, 10)
		draw_circle(Vector2(50, -102), 10.0, skin)
	draw_circle(Vector2(-50, -102), 10.0, skin)
	if extras.has("mug"):
		_rr(Rect2(42, -126, 22, 26), Color("#f4f1e8"), 5)
		draw_arc(Vector2(64, -113), 7.0, -PI / 2.0, PI / 2.0, 10, Color("#f4f1e8"), 3.0, true)
		draw_circle(Vector2(50, -102), 10.0, skin)
	if extras.has("laptop"):
		_rr(Rect2(-54, -98, 108, 8), Color("#5d6678"), 4)
		_rr(Rect2(-48, -156, 96, 62), Color("#7f8aa0"), 8)
		_rr(Rect2(-42, -150, 84, 50), Color("#a9b3c8"), 5)
		draw_circle(Vector2(0, -125), 6.0, Color("#7f8aa0"))

	# ---- pescoço, orelhas, cabeça
	_rr(Rect2(-9, -202, 18, 22), skin.darkened(0.12), 6)
	draw_circle(head + Vector2(-38, 2), 8.0, skin.darkened(0.05))
	draw_circle(head + Vector2(38, 2), 8.0, skin.darkened(0.05))
	draw_circle(head, 38.0, skin)

	if extras.has("beard"):
		_segment(head, 39.5, 9.0, false, hair_color)
	if extras.has("earrings"):
		draw_circle(head + Vector2(-38, 14), 4.0, Color("#f5c542"))
		draw_circle(head + Vector2(38, 14), 4.0, Color("#f5c542"))

	_face(head)

	# ---- cabelo da frente
	match hair_style:
		"short":
			_segment(head, 41.0, -14.0, true, hair_color)
			draw_circle(head + Vector2(-18, -38), 13.0, hair_color)
			draw_circle(head + Vector2(0, -42), 14.0, hair_color)
			draw_circle(head + Vector2(18, -38), 13.0, hair_color)
		"curly":
			_segment(head, 41.0, -16.0, true, hair_color)
			if extras.has("lashes"):   # versão "ela": cachos caindo até os ombros
				for k in 4:
					draw_circle(head + Vector2(-46 + (k % 2) * 5, 4 + k * 15), 13.0, hair_color)
					draw_circle(head + Vector2(46 - (k % 2) * 5, 4 + k * 15), 13.0, hair_color)
			draw_circle(head + Vector2(-16, -36), 12.0, hair_color)
			draw_circle(head + Vector2(0, -40), 13.0, hair_color)
			draw_circle(head + Vector2(16, -36), 12.0, hair_color)
		"afro", "bun":
			_segment(head, 41.0, -15.0, true, hair_color)
		"buzz":
			_segment(head, 39.5, -20.0, true, hair_color.lightened(0.12))
		"long":
			_segment(head, 42.0, -12.0, true, hair_color)
			draw_circle(head + Vector2(-20, -34), 14.0, hair_color)
			draw_circle(head + Vector2(4, -40), 15.0, hair_color)
			_rr(Rect2(head.x - 46, head.y - 22, 16, 70), hair_color, 8)
			_rr(Rect2(head.x + 30, head.y - 22, 16, 70), hair_color, 8)
		"ponytail":
			_segment(head, 41.5, -13.0, true, hair_color)
			draw_circle(head + Vector2(-18, -36), 13.0, hair_color)
			draw_circle(head + Vector2(6, -40), 13.0, hair_color)
			_rr(Rect2(head.x + 33, head.y - 34, 12, 20), Color("#f06292"), 5)
		"messy":
			_segment(head, 41.0, -14.0, true, hair_color)
			draw_circle(head + Vector2(-22, -36), 12.0, hair_color)
			draw_circle(head + Vector2(-4, -44), 13.0, hair_color)
			draw_circle(head + Vector2(16, -40), 13.0, hair_color)
			draw_circle(head + Vector2(30, -28), 9.0, hair_color)

	# ---- acessórios do rosto
	if extras.has("lashes") and hair_style == "afro":   # faixa no cabelo
		draw_arc(head + Vector2(0, -6), 50.0, PI + 0.55, TAU - 0.55, 24, accent.lightened(0.1) if accent != Color("#3b6bb5") else Color("#f06292"), 9.0, true)
	if extras.has("headphones"):
		var y := Color("#f5b83d")
		draw_arc(head, 45.0, PI + 0.15, TAU - 0.15, 28, y, 7.0, true)
		_rr(Rect2(head.x - 54, head.y - 12, 15, 30), y, 7)
		_rr(Rect2(head.x + 39, head.y - 12, 15, 30), y, 7)
	if extras.has("glasses"):
		var g := Color("#2a1d1a")
		var lx := look * 3.0
		draw_arc(head + Vector2(-14 + lx, 0), 11.0, 0.0, TAU, 24, g, 2.5, true)
		draw_arc(head + Vector2(14 + lx, 0), 11.0, 0.0, TAU, 24, g, 2.5, true)
		draw_line(head + Vector2(-3 + lx, -1), head + Vector2(3 + lx, -1), g, 2.5, true)

func _face(head: Vector2) -> void:
	var dark := Color("#2a1d1a")
	var lx := look * 3.0

	if blush:
		draw_circle(head + Vector2(-26, 12), 7.0, Color(1.0, 0.42, 0.42, 0.35))
		draw_circle(head + Vector2(26, 12), 7.0, Color(1.0, 0.42, 0.42, 0.35))

	# olhos
	for sx in [-1.0, 1.0]:
		var c: Vector2 = head + Vector2(sx * 14.0 + lx, 0.0)
		if expression == "happy":
			draw_arc(c + Vector2(0, 3), 6.5, PI, TAU, 12, dark, 3.0, true)
			if extras.has("lashes"):
				draw_line(c + Vector2(sx * 6.0, 2.0), c + Vector2(sx * 10.0, -1.0), dark, 2.5, true)
		elif _blinking:
			draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), dark, 3.0, true)
		else:
			draw_circle(c, 5.0 if expression == "surprised" else 4.2, dark)
			if extras.has("lashes"):   # cílios no canto de fora do olho
				draw_line(c + Vector2(sx * 3.5, -2.5), c + Vector2(sx * 9.0, -6.5), dark, 2.5, true)
				draw_line(c + Vector2(sx * 2.0, -4.0), c + Vector2(sx * 5.5, -9.5), dark, 2.5, true)
				draw_line(c + Vector2(sx * 0.0, -4.4), c + Vector2(sx * 1.0, -10.0), dark, 2.5, true)

	# sobrancelhas
	var brow := hair_color.darkened(0.3)
	if expression == "sad" or expression == "worried":
		for sx in [-1.0, 1.0]:
			draw_line(head + Vector2(sx * 23.0, -9.0), head + Vector2(sx * 8.0, -16.0), brow, 3.0, true)
	elif expression == "surprised":
		for sx in [-1.0, 1.0]:
			draw_line(head + Vector2(sx * 21.0, -17.0), head + Vector2(sx * 8.0, -17.0), brow, 3.0, true)

	# boca
	var m := head + Vector2(0, 19)
	var mcol := Color("#f0d8c8") if extras.has("beard") else (Color("#a8434b") if extras.has("lashes") else Color("#3a2220"))
	if talking and sin(_t * 16.0) > 0.0:
		draw_circle(m + Vector2(0, 2), 5.5, mcol)
		return
	match expression:
		"smile":
			draw_arc(m + Vector2(0, -5), 9.0, 0.3, PI - 0.3, 14, mcol, 3.0, true)
		"happy":
			draw_arc(m + Vector2(0, -6), 11.0, 0.25, PI - 0.25, 14, mcol, 3.0, true)
		"sad":
			draw_arc(m + Vector2(0, 9), 8.0, PI + 0.5, TAU - 0.5, 12, mcol, 3.0, true)
		"worried":
			draw_arc(m + Vector2(0, 8), 6.0, PI + 0.5, TAU - 0.5, 12, mcol, 3.0, true)
		"surprised":
			draw_circle(m + Vector2(0, 3), 5.0, mcol)
		_:
			draw_line(m + Vector2(-6, 0), m + Vector2(6, 0), mcol, 3.0, true)

# ------------------------------------------------------------------ helpers

func _rr(rect: Rect2, color: Color, radius: int = 10) -> void:
	var key := "%s_%d" % [color.to_html(), radius]
	var sb: StyleBoxFlat = _sb_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = color
		sb.set_corner_radius_all(radius)
		_sb_cache[key] = sb
	draw_style_box(sb, rect)

func _ellipse(c: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)

# Segmento de círculo: upper=true → região acima de chord_y (negativo);
# upper=false → região abaixo de chord_y (positivo).
func _segment(c: Vector2, r: float, chord_y: float, upper: bool, color: Color) -> void:
	var s := asin(clampf(absf(chord_y) / r, 0.0, 1.0))
	var a0 := PI + s if upper else s
	var a1 := TAU - s if upper else PI - s
	var pts := PackedVector2Array()
	for i in 21:
		var a := lerpf(a0, a1, i / 20.0)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, color)
