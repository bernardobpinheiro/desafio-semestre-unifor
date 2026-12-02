class_name Hud
extends CanvasLayer
## HUD como no Storyboard (quadros #08 a #11):
##   canto superior esquerdo: "Dia 1 · Seg · Capítulo 1", hora grande, clima, dinheiro e humor,
##                            e os 5 anéis de status com o número dentro
##   canto superior direito:  "Agora: ..." / "Próxima: ..."
##   rodapé à esquerda:       Celular (Tab) · Rota (R) · Pausar (Espaço) · 1x 2x 3x
## Lê tudo do autoload Jogo. Chame atualizar() quando os status mudarem
## e mostrar_hora(bloco) quando o relógio andar.

signal pediu_celular
signal pediu_rota
signal pediu_pausa
signal pediu_velocidade(v: int)

const CORES: Dictionary = {
	"sono": Color("#8f98ff"), "nutricao": Color("#f0a15c"), "hidratacao": Color("#4fc3f7"),
	"energia": Color("#f6c445"), "estresse": Color("#ff8a7a"),
}
const NOMES: Dictionary = {"sono": "Sono", "nutricao": "Nutrição", "hidratacao": "Hidratação", "energia": "Energia", "estresse": "Estresse"}
const ICONE_HUMOR: Array[String] = ["humor_bem", "humor_cansado", "humor_ansioso", "humor_sobrecarregado", "humor_crise"]
const FUNDO: Color = Color(0.08, 0.1, 0.2, 0.9)

var _dia: Label
var _hora: Label
var _clima: Label
var _dinheiro: Label
var _humor_icone: TextureRect
var _aneis: Dictionary = {}
var _agora: Label
var _caixa_agora: PanelContainer
var _bloco: int = 0
var _botao_rota: Button
var _botao_pausa: Button
var _botoes_vel: Array[Button] = []


func _ready() -> void:
	set_meta("sem_escala", true)
	layer = 5
	# ---------------------------------------------------------------- caixa da esquerda
	var caixa: PanelContainer = PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UIStyle.box(FUNDO, 10, 10))
	caixa.position = Vector2(12, 10)
	add_child(caixa)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	caixa.add_child(h)

	var tempo: VBoxContainer = VBoxContainer.new()
	tempo.custom_minimum_size = Vector2(150, 0)
	tempo.add_theme_constant_override("separation", -3)
	h.add_child(tempo)
	_dia = _label("", 11, Color("#cfd6ff"))
	tempo.add_child(_dia)
	_hora = _label("07:00", 30, Color.WHITE)
	tempo.add_child(_hora)
	var linha: HBoxContainer = HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	tempo.add_child(linha)
	_clima = _label("", 11, Color("#f0a15c"))
	linha.add_child(_clima)
	var linha2: HBoxContainer = HBoxContainer.new()
	linha2.add_theme_constant_override("separation", 6)
	tempo.add_child(linha2)
	_dinheiro = _label("", 11, Color("#aab3e0"))
	linha2.add_child(_dinheiro)
	_humor_icone = _icone("res://assets/ui/icones/humor/humor_bem_branco.png", 14)
	linha2.add_child(_humor_icone)

	for k: String in Jogo.STATUS_NOMES:
		var col: VBoxContainer = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		var a: AnelStatus = AnelStatus.new()
		a.cor = CORES[k]
		a.custom_minimum_size = Vector2(44, 44)
		a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		a.invertido = k == "estresse"      # no estresse, alto é ruim
		a.tooltip_text = NOMES[k]
		_aneis[k] = a
		col.add_child(a)
		var n: Label = _label(NOMES[k], 10, Color("#aab3e0"))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.custom_minimum_size = Vector2(56, 0)
		col.add_child(n)
		h.add_child(col)

	# ---------------------------------------------------------------- canto direito
	_caixa_agora = PanelContainer.new()
	_caixa_agora.add_theme_stylebox_override("panel", UIStyle.box(FUNDO, 8, 10))
	_caixa_agora.anchor_left = 1.0
	_caixa_agora.anchor_right = 1.0
	_caixa_agora.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_caixa_agora.offset_right = -12
	_caixa_agora.offset_top = 10
	add_child(_caixa_agora)
	_agora = _label("", 13, Color.WHITE)
	_caixa_agora.add_child(_agora)

	# ---------------------------------------------------------------- barra de controles
	var barra: PanelContainer = PanelContainer.new()
	barra.add_theme_stylebox_override("panel", UIStyle.box(FUNDO, 10, 6))
	barra.position = Vector2(12, 674)
	add_child(barra)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	barra.add_child(hb)
	var cel: Button = _botao("Celular (Tab)")
	cel.pressed.connect(func() -> void: pediu_celular.emit())
	hb.add_child(cel)
	_botao_rota = _botao("")
	_botao_rota.pressed.connect(func() -> void: pediu_rota.emit())
	hb.add_child(_botao_rota)
	_botao_pausa = _botao("Pausar")
	_botao_pausa.pressed.connect(func() -> void: pediu_pausa.emit())
	hb.add_child(_botao_pausa)
	for v: int in [1, 2, 3]:
		var b: Button = _botao("%dx" % v)
		b.pressed.connect(func() -> void: pediu_velocidade.emit(v))
		hb.add_child(b)
		_botoes_vel.append(b)
	mostrar_controles(1, false)
	mostrar_agora("")
	atualizar()


## Lê os status, o dia, o clima, o humor e o dinheiro do Jogo.
func atualizar() -> void:
	var cap: int = Jogo.capitulo_do_dia()
	_dia.text = "Dia %d · %s · %s" % [Jogo.dia, Jogo.DIAS_DA_SEMANA[Jogo.dia_da_semana()], "Prólogo" if cap == 0 else "Capítulo %d" % cap]
	for k: String in _aneis:
		var a: AnelStatus = _aneis[k]
		a.valor = float(Jogo.status.get(k, 0.0))
		a.queue_redraw()
	_clima.text = Jogo.clima_texto(_bloco)
	_dinheiro.text = "R$ %d" % int(Jogo.dinheiro)
	_humor_icone.texture = load("res://assets/ui/icones/humor/%s_branco.png" % ICONE_HUMOR[Jogo.humor]) as Texture2D
	_humor_icone.tooltip_text = "Humor: " + Humor.ESTADOS[Jogo.humor]
	_botao_rota.text = "Rota: %s (R)" % ("saudável" if Jogo.rota_saudavel else "rápida")


## bloco 0 = 07:00, bloco 32 = 23:00
func mostrar_hora(bloco: int) -> void:
	_bloco = bloco
	_hora.text = Jogo.hora_de(bloco)
	_clima.text = Jogo.clima_texto(bloco)


## Texto do canto direito ("Agora: ... · Próxima: ...").
func mostrar_agora(texto: String) -> void:
	_agora.text = texto
	_caixa_agora.visible = texto != ""


## Destaca a velocidade atual e o botão de pausa.
func mostrar_controles(velocidade: int, pausado: bool) -> void:
	for i: int in range(_botoes_vel.size()):
		_marcar(_botoes_vel[i], i + 1 == velocidade and not pausado)
	_marcar(_botao_pausa, pausado)
	_botao_pausa.text = "Continuar" if pausado else "Pausar"


func _botao(t: String) -> Button:
	var b: Button = Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	_marcar(b, false)
	return b


func _marcar(b: Button, ativo: bool) -> void:
	UIStyle.style_button(b, Color("#2a9d8f") if ativo else Color(0, 0, 0, 0), Color("#34407a"))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER


func _icone(caminho: String, tamanho: int) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = load(caminho) as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(tamanho, tamanho)
	return t


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


## Anel de status com o número no meio.
## Fica vermelho piscando quando está perigoso (abaixo de 25, ou estresse acima de 75).
class AnelStatus extends Control:
	var valor: float = 50.0
	var cor: Color = Color.WHITE
	var invertido: bool = false
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _perigo():
			queue_redraw()

	func _perigo() -> bool:
		return valor > 75.0 if invertido else valor < 25.0

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = minf(size.x, size.y) / 2.0 - 4.0
		draw_circle(c, r + 2.0, Color(0.05, 0.06, 0.14))
		draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 4.0, true)
		var cor_arco: Color = cor
		if _perigo():
			cor_arco = cor.lerp(Color("#ff4d4d"), 0.5 + 0.5 * sin(_t * 6.0))
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(valor / 100.0, 0.0, 1.0), 48, cor_arco, 4.0, true)
		var f: Font = ThemeDB.fallback_font
		draw_string(f, Vector2(0, c.y + 5), str(int(round(valor))), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color.WHITE)
