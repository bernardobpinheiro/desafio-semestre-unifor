class_name Anotacoes
extends Minijogo
## Atividade de aula "Anotar a explicação" (substitui o antigo Pomodoro de esperar o tempo).
## O professor fala e as palavras passam pelo quadro, da direita para a esquerda.
## Clique só no que é da matéria da aula para anotar no caderno:
##   termo da matéria          -> anotou (+1)
##   termo de outra matéria    -> anotou errado (−1)
##   conversa paralela/celular -> se distraiu (−1)
##   termo da matéria que passou sem clique -> perdeu a anotação
## No fim, a qualidade das anotações vira o multiplicador do aprendizado da aula (×0,8 a ×1,3).

const DURACAO: float = 22.0
const TERMOS: Dictionary = {
	"calculo": ["Limite", "Derivada", "Integral", "Continuidade", "Taxa de variação", "Reta tangente",
		"Regra da cadeia", "Assíntota", "Máximo e mínimo", "Área sob a curva", "Domínio", "Gráfico"],
	"logica": ["Variável", "Laço for", "Laço while", "if / else", "Vetor", "Recursão", "Algoritmo",
		"Ordenação", "Pseudocódigo", "Tipo inteiro", "Teste de mesa", "Caso base"],
	"intro": ["Bit", "Byte", "Sistema binário", "Hexadecimal", "Porta AND", "Porta OR", "CPU",
		"Memória RAM", "Sistema operacional", "Rede", "Álgebra booleana", "Von Neumann"],
	"discreta": ["Conjunto", "Grafo", "Vértice", "Aresta", "Indução", "Relação", "Permutação",
		"Combinação", "Prova por absurdo", "Proposição", "União", "Interseção"],
}
const CONVERSA: Array[String] = ["meme do Tiago", "cardápio da cantina", "fofoca do grupo", "notificação",
	"placar do jogo", "promoção relâmpago", "série nova", "vídeo de gato"]

var disciplina: String = "calculo"
var titulo: String = ""
var _t: float = 0.0
var _proxima: float = 0.6
var _palavras: Array = []        # [Button, faixa, tipo]  tipo: "certo" | "outra" | "conversa"
const VEL_FAIXA: Array[float] = [175.0, 200.0, 160.0, 215.0, 185.0, 165.0]   # cada faixa do quadro tem sua velocidade
var _quadro: Panel
var _notas: PackedStringArray = []
var _anotadas: int = 0
var _erradas: int = 0
var _perdidas: int = 0
var _acabou: bool = false
var _relogio: ProgressBar
var _placar: Label
var _caderno: Label
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func montar() -> void:
	_rng.seed = Jogo.dia * 131 + int(Jogo.variaveis.get("aulas_feitas", 0))
	var nome: String = str(Jogo.NOMES_DISCIPLINAS.get(disciplina, disciplina))
	no_centro(label(titulo if titulo != "" else "Anotar a explicação", 24), 24, 900)
	no_centro(label("Clique só no que é de %s. Ignore as outras matérias e a conversa paralela." % nome, 15, SUAVE), 60, 1000)
	_relogio = ProgressBar.new()
	_relogio.show_percentage = false
	_relogio.max_value = DURACAO
	_relogio.value = DURACAO
	_relogio.add_theme_stylebox_override("fill", UIStyle.box(LARANJA, 6, 0))
	_relogio.add_theme_stylebox_override("background", UIStyle.box(Color("#2f3756"), 6, 0))
	_relogio.custom_minimum_size = Vector2(700, 10)
	no_centro(_relogio, 92, 700)
	# o quadro por onde as palavras passam
	_quadro = Panel.new()
	_quadro.add_theme_stylebox_override("panel", UIStyle.box(Color("#2e4a3a"), 12, 0))
	_quadro.position = Vector2(60, 115)
	_quadro.size = Vector2(1160, 430)
	_quadro.clip_contents = true
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quadro)
	# caderno do Alex
	var cad: PanelContainer = PanelContainer.new()
	cad.add_theme_stylebox_override("panel", UIStyle.box(Color("#f4f2ee"), 10, 14))
	cad.position = Vector2(390, 565)
	cad.custom_minimum_size = Vector2(500, 0)
	add_child(cad)
	var v: VBoxContainer = VBoxContainer.new()
	cad.add_child(v)
	_placar = label("", 16, Color("#1c2340"))
	v.add_child(_placar)
	_caderno = label("", 13, Color("#444a66"))
	_caderno.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_caderno.custom_minimum_size = Vector2(470, 0)
	v.add_child(_caderno)
	_atualizar()


func _process(delta: float) -> void:
	if _acabou:
		return
	_t += delta
	_relogio.value = DURACAO - _t
	_proxima -= delta
	if _proxima <= 0.0 and _t < DURACAO - 2.0:
		_nova_palavra()
		# fica um pouco mais rápido com o tempo
		_proxima = _rng.randf_range(0.65, 1.0) * (1.0 - 0.3 * _t / DURACAO)
	for p: Array in _palavras.duplicate():
		var b: Button = p[0]
		if not is_instance_valid(b):
			_palavras.erase(p)
			continue
		b.position.x -= VEL_FAIXA[int(p[1])] * (1.0 + 0.3 * _t / DURACAO) * delta
		if b.position.x + b.size.x < 0.0:
			if p[2] == "certo":
				_perdidas += 1
				_atualizar()
			_palavras.erase(p)
			b.queue_free()
	if _t >= DURACAO and _palavras.is_empty():
		_fim()


func _nova_palavra() -> void:
	var sorte: float = _rng.randf()
	var tipo: String = "certo" if sorte < 0.55 else ("outra" if sorte < 0.82 else "conversa")
	var texto: String
	match tipo:
		"certo":
			var lista: Array = TERMOS[disciplina]
			texto = lista[_rng.randi() % lista.size()]
		"outra":
			var outras: Array = TERMOS.keys().filter(func(k: String) -> bool: return k != disciplina)
			var lista2: Array = TERMOS[outras[_rng.randi() % outras.size()]]
			texto = lista2[_rng.randi() % lista2.size()]
		_:
			texto = CONVERSA[_rng.randi() % CONVERSA.size()]
	var cor: Color = Color("#3d5f4c") if tipo != "conversa" else Color("#5a4a6e")
	# escolhe uma faixa livre (a última palavra dela já andou o bastante)
	var livres: Array = []
	for f: int in range(VEL_FAIXA.size()):
		var ok: bool = true
		for p: Array in _palavras:
			var pb: Button = p[0]
			if int(p[1]) == f and is_instance_valid(pb) and pb.position.x + pb.size.x > _quadro.size.x - 40.0:
				ok = false
		if ok:
			livres.append(f)
	if livres.is_empty():
		return
	var faixa: int = livres[_rng.randi() % livres.size()]
	var b: Button = botao(texto, cor, 0, 44)
	b.add_theme_font_size_override("font_size", 18)
	b.position = Vector2(_quadro.size.x, 16 + faixa * 69)
	_quadro.add_child(b)
	var entrada: Array = [b, faixa, tipo]
	_palavras.append(entrada)
	b.pressed.connect(_clicou.bind(entrada))


func _clicou(p: Array) -> void:
	if _acabou or not _palavras.has(p):
		return
	_palavras.erase(p)
	var b: Button = p[0]
	b.disabled = true
	if p[2] == "certo":
		_anotadas += 1
		_notas.insert(0, b.text)
		_caderno.text = " · ".join(_notas.slice(0, 5))
		Som.efeito("prova_acerto", -6.0)
		UIStyle.style_button(b, TEAL, TEAL)
	else:
		_erradas += 1
		Som.efeito("prova_erro", -6.0)
		UIStyle.style_button(b, CORAL, CORAL)
	_atualizar()
	var tw: Tween = b.create_tween()
	tw.tween_property(b, "modulate:a", 0.0, 0.35)
	tw.tween_callback(b.queue_free)


func _nota() -> float:
	var possiveis: int = _anotadas + _perdidas
	if possiveis == 0:
		return 0.0
	return clampf(float(_anotadas - _erradas) / float(possiveis), 0.0, 1.0)


func _multiplicador() -> float:
	return 0.8 + 0.5 * _nota()


func _atualizar() -> void:
	_placar.text = "Caderno: %d anotadas · %d erradas · %d perdidas" % [_anotadas, _erradas, _perdidas]


func _fim() -> void:
	_acabou = true
	Som.efeito("dominio_subiu_plim")
	var m: String = ("%.2f" % _multiplicador()).replace(".", ",")
	var frase: String = "Caderno caprichado!" if _nota() >= 0.7 else ("Deu pra pegar o principal." if _nota() >= 0.4 else "Muita coisa passou batida...")
	no_centro(label(frase, 26), 260, 800)
	no_centro(label("Anotou %d termos certos, errou %d e deixou passar %d." % [_anotadas, _erradas, _perdidas], 17, SUAVE), 305, 800)
	var ok: Button = botao("Continuar  ·  aprendizado ×%s" % m, TEAL, 340, 46)
	no_centro(ok, 360, 340)
	ok.pressed.connect(func() -> void: fechar({"nota": _nota(), "multiplicador": _multiplicador()}))
	ok.grab_focus()
