class_name LeitorCenas
extends Node
## Leitor de cenas: toca qualquer cena de data/dialogos.json.
##
## Uso:
##     var leitor := LeitorCenas.new()
##     add_child(leitor)
##     await leitor.tocar("bia_vai_trancar")
##
## O que ele faz em cada cena:
##   - troca o fundo pelo "cenario" da cena (se a cena tiver um)
##   - mostra cada fala na caixa de diálogo do Marcelo, com quem fala de corpo inteiro
##     no cenário (personagem.gd); quem não fala fica um pouco apagado
##   - tipo "quadro" -> aula sem fala: o professor e o texto no quadro
##   - "pensamento": true -> texto em itálico com o nome "Alex (pensando)"
##   - troca {nome} e o "(a)" pelo que o jogador escolheu (Jogo.variaveis)
##   - tipo "celular" -> mostra as falas como mensagens no celular
##   - se a cena tem "escolha": mostra os botões, aplica o efeito nas variáveis
##     do Jogo e mostra a resposta do personagem

signal cena_terminada(id: String, escolha: int)

const ARQUIVO: String = "res://data/dialogos.json"

var dados: Dictionary = {}
var fundo: TextureRect            # opcional: o leitor troca a textura pelo cenário da cena

var _dialogo: DialogueBox
var _escolhas: ChoiceBox
var _camada: CanvasLayer
var _retrato: TextureRect
var _palco: Control                 # área recortada onde ficam os personagens da cena
var _lousa: Control
var _corpos: Dictionary = {}        # quem -> Personagem (o Alex com a aparência escolhida)
var _celular: PanelContainer
var _mensagens: VBoxContainer
var _quem_atual: String = ""


func _ready() -> void:
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if typeof(lido) == TYPE_DICTIONARY:
		dados = lido as Dictionary
	else:
		push_error("Não consegui ler " + ARQUIVO)

	_camada = CanvasLayer.new()
	_camada.layer = 9                 # logo abaixo da caixa de diálogo (10)
	add_child(_camada)
	_retrato = TextureRect.new()
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_retrato.size = Vector2(250, 300)
	_retrato.position = Vector2(30, 290)
	_retrato.visible = false
	_camada.add_child(_retrato)
	# palco recortado: os personagens aparecem só até a borda de cima da caixa de diálogo
	_palco = Control.new()
	_palco.clip_contents = true
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.size = Vector2(1280, 594)
	_camada.add_child(_palco)
	_montar_celular()

	_dialogo = DialogueBox.new()
	add_child(_dialogo)
	_escolhas = ChoiceBox.new()
	add_child(_escolhas)


## Procura uma cena pelo id. Devolve {} se não existir.
func cena(id: String) -> Dictionary:
	for c: Dictionary in dados.get("cenas", []):
		if c["id"] == id:
			return c
	return {}


## Lista de cenas de um capítulo (0 = prólogo, 5 = finais).
func cenas_do_capitulo(capitulo: int) -> Array:
	return dados.get("cenas", []).filter(func(c: Dictionary) -> bool: return int(c["capitulo"]) == capitulo)


## Toca a cena inteira. Devolve o índice da opção escolhida (ou -1 se não tinha escolha).
func tocar(id: String) -> int:
	var c: Dictionary = cena(id)
	if c.is_empty():
		push_warning("Cena não encontrada: " + id)
		return -1
	if fundo != null and c.get("cenario") != null:
		var caminho: String = "res://assets/cenarios/%s.png" % c["cenario"]
		if ResourceLoader.exists(caminho):
			fundo.texture = load(caminho) as Texture2D

	var celular: bool = c.get("tipo", "") == "celular"
	# "elenco": quem está na cena mesmo sem falar (ex.: Rafa, Alex e Bia no final Equilíbrio, #59).
	# Nas cenas de diálogo o Alex está sempre presente, como nos quadros do Storyboard.
	var elenco: Array = c.get("elenco", []).duplicate()
	if c.get("tipo", "") == "dialogo" and not elenco.has("alex"):
		elenco.push_front("alex")
	for q: Variant in elenco:
		if PRESETS.has(str(q)) and not _corpos.has(str(q)):
			_corpos[str(q)] = _entrar(str(q))
			(_corpos[str(q)] as Personagem).set_expression("happy" if str(c["id"]) == "final_equilibrio" else "neutral")
	if c.get("tipo", "") == "quadro":
		await _quadro(c)
	for f: Dictionary in c["falas"]:
		if not Jogo.condicao_ok(f.get("se", {})):
			continue                     # fala que só aparece se uma escolha anterior aconteceu
		if celular:
			await _mensagem(f)
		else:
			await _falar(f)

	var escolhida: int = -1
	var segue: String = ""
	if c.has("escolha"):
		escolhida = await _escolher(c["escolha"], celular)
		segue = _segue
	# a escolha pode levar para outra cena ("segue"): o diálogo continua por outro caminho
	if segue != "":
		_segue = ""
		await tocar(segue)
		return escolhida

	_dialogo.close()
	_esconder_retrato()
	if _lousa != null:
		_lousa.queue_free()
		_lousa = null
	if celular:
		await get_tree().create_timer(0.6).timeout
		_celular.visible = false
	cena_terminada.emit(id, escolhida)
	return escolhida


# ------------------------------------------------------------------ falas

func _falar(f: Dictionary) -> void:
	var quem: String = f["quem"]
	var p: Dictionary = dados["personagens"].get(quem, {})
	var nome: String = _nome_de(quem)
	var pensando: bool = bool(f.get("pensamento", false))
	if pensando:
		nome += " (pensando)"
	_mostrar_retrato(quem, str(f.get("retrato", "neutro")))
	await _dialogo.say(nome, _texto(f["texto"]), Color(p.get("cor", "#2a9d8f")), pensando)


var _segue: String = ""


func _escolher(e: Dictionary, celular: bool) -> int:
	var textos: Array = []
	var validas: Array = []
	for o: Dictionary in e["opcoes"]:
		if Jogo.condicao_ok(o.get("se", {})):     # opção que só aparece em certos caminhos
			textos.append(_texto(o["texto"]))
			validas.append(o)
	var i: int = await _escolhas.ask(textos, "ESCOLHA")
	var opcao: Dictionary = validas[i]
	_aplicar(opcao.get("efeito", {}))
	if celular:
		_adicionar_bolha(_texto(opcao["texto"]), true)
		Jogo.mensagens.append({"de": "Você", "texto": _texto(opcao["texto"]), "minha": true, "dia": Jogo.dia})
	var respostas: Array = []
	if opcao.has("resposta"):
		respostas = opcao["resposta"] if typeof(opcao["resposta"]) == TYPE_ARRAY else [opcao["resposta"]]
	for r: Dictionary in respostas:
		if celular:
			await _mensagem(r)
		else:
			await _falar(r)
	_segue = str(opcao.get("segue", ""))
	return (e["opcoes"] as Array).find(opcao)


## Aplica o efeito da escolha nas variáveis do Jogo.
## "+0.1" soma ao valor atual; qualquer outro valor substitui.
func _aplicar(efeito: Dictionary) -> void:
	Jogo.aplicar_efeito(efeito)


## Troca {nome} e o "(a)" (a regra fica em Jogo.texto).
func _texto(t: String) -> String:
	return Jogo.texto(t)


func _nome_de(quem: String) -> String:
	if quem == "alex":
		return str(Jogo.variaveis.get("nome", "Alex"))
	return str(dados["personagens"].get(quem, {}).get("nome", quem.capitalize()))


# ------------------------------------------------------------------ retrato

const EXPRESSOES: Dictionary = {"feliz": "happy", "rindo": "happy", "sorrindo": "smile", "cansado": "sad",
	"triste": "sad", "preocupado": "worried", "ansioso": "worried", "surpreso": "surprised", "neutro": "neutral"}
## Lugares no palco: o Alex à esquerda; os outros entram da direita.
const LUGARES: Array[float] = [1040.0, 820.0, 620.0]
const PRESETS: Array[String] = ["alex", "bia", "rafa", "tiago", "lucia", "helena", "professor", "iara", "socorro", "ricardo", "joao"]
## Professores que usam o mesmo desenho do "professor"
const VISUAL: Dictionary = {"ricardo": "professor", "joao": "professor"}


## Mostra quem fala de corpo inteiro. Quem já falou na cena continua no palco, apagado.
func _mostrar_retrato(quem: String, expressao: String) -> void:
	if not PRESETS.has(quem):
		_mostrar_foto(quem, expressao)
		return
	_retrato.visible = false
	if not _corpos.has(quem):
		_corpos[quem] = _entrar(quem)
	var p: Personagem = _corpos[quem]
	p.set_expression(EXPRESSOES.get(expressao, "neutral"))
	for k: String in _corpos:
		var destaque: bool = k == quem
		create_tween().tween_property(_corpos[k], "modulate", Color(1, 1, 1, 1) if destaque else Color(0.62, 0.64, 0.75, 1), 0.2)
	_quem_atual = quem


## Coloca um personagem no palco, entrando com um deslize curto.
func _entrar(quem: String, x: float = -1.0) -> Personagem:
	var p: Personagem = Personagem.create(str(VISUAL.get(quem, quem)))
	if x < 0.0:
		var outros: int = _corpos.keys().filter(func(k: String) -> bool: return k != "alex").size()
		x = 230.0 if quem == "alex" else LUGARES[mini(outros, LUGARES.size() - 1)]
	p.facing = 1 if x < 640.0 else -1
	p.position = Vector2(x + (-60.0 if x < 640.0 else 60.0), 800)
	p.scale = Vector2(1.45, 1.45)
	p.modulate.a = 0.0
	_palco.add_child(p)
	var tw: Tween = create_tween().set_parallel()
	tw.tween_property(p, "position:x", x, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.3)
	return p


## Personagem sem desenho no personagem.gd: usa a foto do pacote de assets.
func _mostrar_foto(quem: String, expressao: String) -> void:
	var caminho: String = "res://assets/personagens/retratos/%s_%s.png" % [quem, expressao]
	if not ResourceLoader.exists(caminho):
		caminho = "res://assets/personagens/retratos/%s_neutro.png" % quem
	if not ResourceLoader.exists(caminho):
		_retrato.visible = false
		return
	_retrato.texture = load(caminho) as Texture2D
	_retrato.visible = true
	_quem_atual = quem


func _esconder_retrato() -> void:
	_retrato.visible = false
	for k: String in _corpos:
		(_corpos[k] as Node).queue_free()
	_corpos.clear()
	_quem_atual = ""


## Aula sem fala (quadros 25 e 31): o professor ao lado do quadro com o texto.
## Fica alguns segundos ou até o clique.
func _quadro(c: Dictionary) -> void:
	var quem_prof: String = str(c.get("professor", "professor"))
	var prof: Personagem = _entrar(quem_prof, 1060.0)
	prof.set_expression("smile")
	_corpos[quem_prof] = prof          # o professor continua no palco para as falas depois do quadro
	var lousa: PanelContainer = PanelContainer.new()
	lousa.add_theme_stylebox_override("panel", UIStyle.box(Color(0, 0, 0, 0), 0, 34))
	lousa.position = Vector2(262, 86)          # escreve no quadro verde do cenário
	lousa.custom_minimum_size = Vector2(752, 290)
	lousa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(lousa)
	var t: Label = Label.new()
	t.text = str(c.get("quadro", ""))
	t.add_theme_font_size_override("font_size", 28)
	t.add_theme_color_override("font_color", Color("#eef2e6"))
	lousa.add_child(t)
	lousa.modulate.a = 0.0
	create_tween().tween_property(lousa, "modulate:a", 1.0, 0.4)
	var espera: Dictionary = {"fim": false}
	var tempo: SceneTreeTimer = get_tree().create_timer(4.5)
	tempo.timeout.connect(func() -> void: espera["fim"] = true)
	await get_tree().create_timer(0.6).timeout
	while not espera["fim"]:
		await get_tree().process_frame
		if Input.is_action_just_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			espera["fim"] = true
	# o quadro continua aparecendo enquanto o professor fala; some no fim da cena
	_lousa = lousa


# ------------------------------------------------------------------ celular

func _montar_celular() -> void:
	_celular = PanelContainer.new()
	_celular.add_theme_stylebox_override("panel", UIStyle.box(Color("#0d1022"), 28, 14, Color("#3d4a82"), 3))
	_celular.position = Vector2(470, 70)
	_celular.custom_minimum_size = Vector2(340, 500)
	_celular.visible = false
	_camada.add_child(_celular)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_celular.add_child(v)
	var topo: Label = Label.new()
	topo.text = "Mensagens"
	topo.add_theme_font_size_override("font_size", 16)
	topo.add_theme_color_override("font_color", Color("#aab3e0"))
	topo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(topo)
	v.add_child(HSeparator.new())
	_mensagens = VBoxContainer.new()
	_mensagens.add_theme_constant_override("separation", 8)
	_mensagens.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_mensagens)


func _mensagem(f: Dictionary) -> void:
	if not _celular.visible:
		for c: Node in _mensagens.get_children():
			c.queue_free()
		_celular.visible = true
	Som.efeito("notificacao")
	_adicionar_bolha("%s: %s" % [_nome_de(f["quem"]), _texto(f["texto"])], false)
	Jogo.mensagens.append({"de": _nome_de(f["quem"]), "texto": _texto(f["texto"]), "minha": false, "dia": Jogo.dia})
	await get_tree().create_timer(1.1).timeout


func _adicionar_bolha(texto: String, minha: bool) -> void:
	var linha: HBoxContainer = HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_END if minha else BoxContainer.ALIGNMENT_BEGIN
	var bolha: PanelContainer = PanelContainer.new()
	bolha.add_theme_stylebox_override("panel", UIStyle.box(Color("#2a9d8f") if minha else Color("#2b3358"), 12, 10))
	var l: Label = Label.new()
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(220, 0)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color("#e8ecff"))
	bolha.add_child(l)
	linha.add_child(bolha)
	_mensagens.add_child(linha)
