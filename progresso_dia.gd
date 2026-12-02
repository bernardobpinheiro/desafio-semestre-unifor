extends Control
## Tela de progresso do fim do dia (23:00).
## Mostra como o corpo terminou o dia, o que foi feito, a eficiência da agenda,
## recados dos personagens e a escolha de quanto dormir. Os dados vêm do autoload Jogo.

const CORES_STATUS: Dictionary = {
	"sono": Color("#7b8cde"), "nutricao": Color("#f4a261"), "hidratacao": Color("#4cc9f0"),
	"energia": Color("#f9c74f"), "estresse": Color("#e76f51"),
}
const NOMES_STATUS: Dictionary = {
	"sono": "Sono", "nutricao": "Nutrição", "hidratacao": "Hidratação", "energia": "Energia", "estresse": "Estresse",
}
const PAINEL: Color = Color(0.12, 0.145, 0.25, 0.94)
const TEXTO: Color = Color("#e8ecff")
const SUAVE: Color = Color("#aab3e0")
const DESTAQUE: Color = Color("#2a9d8f")
const LARANJA: Color = Color("#f0a15c")

var _paineis: Array[Control] = []
var _barras: Array = []            # [ProgressBar, valor_final]
var _eficiencia_label: Label
var _eficiencia_barra: ProgressBar
var _botoes_sono: Array[Button] = []
var _aviso: Label
var _fade: ColorRect
var _recados: Array[Control] = []


func _ready() -> void:
	set_meta("sem_escala", true)   # três colunas cheias: o texto não cresce nesta tela
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if Jogo.atividades.is_empty():   # aberto direto pelo "Testar telas": usa um dia de exemplo
		Jogo.carregar_exemplo()
	Jogo.registrar_eficiencia(Jogo.pontos_agenda / maxf(Jogo.pontos_otimo, 0.1))
	Som.musica("balanco_noite")
	Som.ambiente("quarto_noite_relogio")

	var fundo: TextureRect = TextureRect.new()
	fundo.texture = load("res://assets/cenarios/quarto_noite.png") as Texture2D
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var escuro: ColorRect = ColorRect.new()
	escuro.color = Color(0.04, 0.05, 0.12, 0.62)
	escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(escuro)

	_cabecalho()

	var linha: HBoxContainer = HBoxContainer.new()
	linha.position = Vector2(32, 112)
	linha.size = Vector2(1216, 430)
	linha.add_theme_constant_override("separation", 16)
	add_child(linha)
	linha.add_child(_painel_corpo())
	linha.add_child(_painel_atividades())
	linha.add_child(_painel_recados())

	_rodape_sono()

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_animar_entrada()


var _camada_pd: Control


func _abrir_pd() -> void:
	_camada_pd = ColorRect.new()
	(_camada_pd as ColorRect).color = Color("#141a2c")
	_camada_pd.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_camada_pd)
	var t: TabelaPDBalanco = TabelaPDBalanco.new()
	t.dono = self
	t.dados = Jogo.calcular_melhor_agenda()
	t.position = Vector2(28, 30)
	t.size = Vector2(1224, 660)
	_camada_pd.add_child(t)


func voltar_ao_resumo() -> void:
	if _camada_pd != null:
		_camada_pd.queue_free()
		_camada_pd = null


# ------------------------------------------------------------------ partes da tela

func _cabecalho() -> void:
	var v: VBoxContainer = VBoxContainer.new()
	v.position = Vector2(36, 26)
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	v.add_child(_label("FIM DO DIA %d" % Jogo.dia, 14, DESTAQUE))
	v.add_child(_label("Como foi o seu dia", 32, TEXTO))

	var chip: PanelContainer = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 10, 12))
	chip.position = Vector2(1048, 38)
	chip.custom_minimum_size = Vector2(200, 0)
	add_child(chip)
	var l: Label = _label("23:00  ·  R$ %d" % int(Jogo.dinheiro), 16, TEXTO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(l)
	# a tabela da programação dinâmica (mochila) continua disponível num botão
	var pd: Button = Button.new()
	pd.text = "Ver tabela da PD"
	pd.position = Vector2(840, 40)
	pd.custom_minimum_size = Vector2(190, 36)
	pd.add_theme_font_size_override("font_size", 14)
	UIStyle.style_button(pd, PAINEL, Color("#34407a"))
	pd.alignment = HORIZONTAL_ALIGNMENT_CENTER
	pd.pressed.connect(_abrir_pd)
	add_child(pd)


func _painel_corpo() -> PanelContainer:
	var p: PanelContainer = _novo_painel(360)
	var v: VBoxContainer = p.get_child(0) as VBoxContainer
	v.add_child(_label("Seu corpo", 20, TEXTO))
	v.add_child(_label("comparado com o começo do dia", 13, SUAVE))
	for chave: String in Jogo.STATUS_NOMES:
		var valor: float = float(Jogo.status.get(chave, 0.0))
		var antes: float = float(Jogo.status_manha.get(chave, valor))
		var linha: HBoxContainer = HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		v.add_child(linha)

		var icone: TextureRect = TextureRect.new()
		icone.texture = load("res://assets/ui/icones/status/%s.png" % chave) as Texture2D
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.custom_minimum_size = Vector2(30, 30)
		linha.add_child(icone)

		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 3)
		linha.add_child(col)
		var topo: HBoxContainer = HBoxContainer.new()
		col.add_child(topo)
		var nome: Label = _label(NOMES_STATUS[chave], 15, TEXTO)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(nome)
		var dif: int = int(round(valor - antes))
		# para o estresse, subir é ruim; para os outros, descer é ruim
		var ruim: bool = (dif > 0) if chave == "estresse" else (dif < 0)
		var dif_txt: String = ("+%d" % dif) if dif > 0 else ("%d" % dif if dif < 0 else "=")
		topo.add_child(_label("%d  " % int(valor), 15, TEXTO))
		topo.add_child(_label(dif_txt, 13, Color("#ff8a7a") if ruim else Color("#7fd6a4")))

		var barra: ProgressBar = _barra(CORES_STATUS[chave], 10)
		col.add_child(barra)
		_barras.append([barra, valor])
	return p


func _painel_atividades() -> PanelContainer:
	var p: PanelContainer = _novo_painel(440)
	var v: VBoxContainer = p.get_child(0) as VBoxContainer
	v.add_child(_label("O que você fez", 20, TEXTO))
	var nao_feitas: Array[String] = []
	var mostradas: int = 0
	for a: Dictionary in Jogo.atividades:
		if mostradas >= 8:   # cabe no painel
			break
		mostradas += 1
		var linha: HBoxContainer = HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		v.add_child(linha)
		var feita: bool = bool(a.get("feita", false))
		linha.add_child(_label("✓" if feita else "✗", 16, Color("#7fd6a4") if feita else Color("#ff8a7a")))
		linha.add_child(_label(str(a.get("hora", "")) if feita else "     ", 14, SUAVE))
		var nome: Label = _label(str(a.get("nome", "")), 15, TEXTO if feita else SUAVE)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.clip_text = true
		linha.add_child(nome)
		var det: String = str(a.get("detalhe", ""))
		if det != "":
			linha.add_child(_label(det, 13, LARANJA if not feita else SUAVE))
		if not feita and Jogo.melhor_agenda.has(str(a.get("nome", ""))):
			nao_feitas.append(str(a.get("nome", "")))

	v.add_child(HSeparator.new())
	var topo: HBoxContainer = HBoxContainer.new()
	v.add_child(topo)
	var t: Label = _label("Eficiência da agenda", 16, TEXTO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	_eficiencia_label = _label("0%", 26, DESTAQUE)
	topo.add_child(_eficiencia_label)
	_eficiencia_barra = _barra(DESTAQUE, 12)
	v.add_child(_eficiencia_barra)
	v.add_child(_label("Sua agenda valeu %d de %d pontos possíveis." % [int(Jogo.pontos_agenda), int(Jogo.pontos_otimo)], 13, SUAVE))
	return p


func _painel_recados() -> PanelContainer:
	var p: PanelContainer = _novo_painel(384)
	var v: VBoxContainer = p.get_child(0) as VBoxContainer
	v.add_child(_label("Recados", 20, TEXTO))
	for c: String in Jogo.conquistas_hoje:
		v.add_child(_label("Conquista: %s (%s)" % Jogo.CONQUISTAS[c], 14, LARANJA))
	var recados: Array = _escolher_recados()
	for r: Dictionary in recados:
		var caixa: PanelContainer = PanelContainer.new()
		caixa.add_theme_stylebox_override("panel", UIStyle.box(Color(1, 1, 1, 0.06), 10, 10))
		v.add_child(caixa)
		_recados.append(caixa)
		var linha: HBoxContainer = HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		caixa.add_child(linha)
		var foto: TextureRect = TextureRect.new()
		var cam: String = "res://assets/personagens/retratos/%s_%s.png" % [r["quem"], r["retrato"]]
		if not ResourceLoader.exists(cam):
			cam = "res://assets/personagens/retratos/%s_neutro.png" % r["quem"]
		if ResourceLoader.exists(cam):
			foto.texture = load(cam) as Texture2D
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foto.custom_minimum_size = Vector2(84, 100)
		linha.add_child(foto)
		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		linha.add_child(col)
		col.add_child(_label(str(r["nome"]), 15, Color(str(r["cor"]))))
		var fala: Label = _label(Jogo.texto(str(r["texto"])), 15, TEXTO)
		fala.autowrap_mode = TextServer.AUTOWRAP_WORD
		fala.custom_minimum_size = Vector2(230, 0)
		col.add_child(fala)
	if recados.is_empty():
		v.add_child(_label("Nenhum recado hoje. Bom trabalho!", 15, SUAVE))
	return p


func _rodape_sono() -> void:
	var v: VBoxContainer = VBoxContainer.new()
	v.position = Vector2(32, 566)
	v.size = Vector2(1216, 130)
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.add_child(_label("Hora de dormir. Quanto você vai descansar?", 18, TEXTO))
	var linha: HBoxContainer = HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	v.add_child(linha)
	var opcoes: Array = [
		[8, "Dormir 8 h", "amanhã: sono 100", Color("#2a9d8f"), Color("#34b8a8")],
		[6, "Estudar mais 1 h e dormir 6 h", "amanhã: sono 77", PAINEL, Color("#34407a")],
		[0, "Virar a noite", "amanhã: sono 41, rende menos", PAINEL, Color("#5a3a52")],
	]
	# última noite (cena 56): o sono já foi escolhido no quarto
	if Jogo.dia == Jogo.DIAS_DO_SEMESTRE - 1 and Jogo.cenas_vistas.has("ultima_noite"):
		var h: int = int(Jogo.variaveis.get("horas_sono", 8))
		opcoes = opcoes.filter(func(o: Array) -> bool: return int(o[0]) == h)
		(v.get_child(0) as Label).text = "Você já decidiu: amanhã é a última prova."
	for o: Array in opcoes:
		var b: Button = Button.new()
		b.text = "%s\n%s" % [o[1], o[2]]
		b.custom_minimum_size = Vector2(0, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		UIStyle.style_button(b, o[3], o[4])
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(_dormir.bind(int(o[0])))
		linha.add_child(b)
		_botoes_sono.append(b)
	_aviso = _label("", 15, LARANJA)
	v.add_child(_aviso)


# ------------------------------------------------------------------ recados (dicas do Balanço)

## Usa as dicas de data/dialogos.json ("dicas_balanco"). Mostra no máximo 2.
func _escolher_recados() -> Array:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogos.json"))
	if typeof(dados) != TYPE_DICTIONARY:
		return []
	var d: Dictionary = dados as Dictionary
	var personagens: Dictionary = d.get("personagens", {}) as Dictionary
	var s: Dictionary = Jogo.status
	var eficiencia: float = Jogo.pontos_agenda / maxf(Jogo.pontos_otimo, 1.0)
	var regras: Dictionary = {
		"pulou o almoço": func() -> bool: return not _fez("Almoço"),
		"não passou em nenhum bebedouro": func() -> bool: return float(s.get("hidratacao", 100.0)) < 50.0,
		"dormiu menos de 6 h": func() -> bool: return int(Jogo.variaveis.get("horas_sono", 8)) < 6,
		"estresse > 75": func() -> bool: return float(s.get("estresse", 0.0)) > 75.0,
		"algum tópico com memória < 40%": func() -> bool: return Jogo.topicos.keys().any(func(t: String) -> bool: return float(Jogo.pico_topico[t]) > 0.0 and Jogo.memoria(t) < 0.4),
		"eficiência do dia >= 90%": func() -> bool: return eficiencia >= 0.9,
	}
	var retratos: Dictionary = {"bia": "feliz", "rafa": "sorrindo", "lucia": "sorrindo", "tiago": "neutro", "helena": "neutro", "alex": "neutro"}
	var saida: Array = []
	for dica: Dictionary in d.get("dicas_balanco", []):
		var cond: String = str(dica.get("condicao", ""))
		if regras.has(cond) and (regras[cond] as Callable).call():
			var quem: String = str(dica.get("quem", "rafa"))
			var p: Dictionary = personagens.get(quem, {}) as Dictionary
			saida.append({"quem": quem, "retrato": retratos.get(quem, "neutro"), "texto": dica.get("texto", ""),
				"nome": p.get("nome", quem), "cor": p.get("cor", "#2a9d8f")})
		if saida.size() >= 2:
			break
	return saida


func _fez(trecho: String) -> bool:
	for a: Dictionary in Jogo.atividades:
		if str(a.get("nome", "")).contains(trecho) and bool(a.get("feita", false)):
			return true
	return false


# ------------------------------------------------------------------ animação e escolha

func _animar_entrada() -> void:
	Som.efeito("pagina_virando")
	var tw: Tween = create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.6)
	for i: int in range(_paineis.size()):
		var p: Control = _paineis[i]
		p.modulate.a = 0.0
		var t: Tween = create_tween()
		t.tween_interval(0.3 + i * 0.18)
		t.tween_property(p, "modulate:a", 1.0, 0.4)
	for par: Array in _barras:
		var b: ProgressBar = par[0]
		var t2: Tween = create_tween()
		t2.tween_interval(0.6)
		t2.tween_property(b, "value", float(par[1]), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var alvo: float = 100.0 * Jogo.pontos_agenda / maxf(Jogo.pontos_otimo, 1.0)
	var t3: Tween = create_tween()
	t3.tween_interval(1.0)
	t3.tween_method(_mostrar_eficiencia, 0.0, alvo, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t3.tween_callback(Som.efeito.bind("dominio_subiu_plim"))
	if not _recados.is_empty():
		var t4: Tween = create_tween()
		t4.tween_interval(1.4)
		t4.tween_callback(Som.efeito.bind("notificacao", -4.0))


func _mostrar_eficiencia(v: float) -> void:
	_eficiencia_label.text = "%d%%" % int(round(v))
	_eficiencia_barra.value = v


func _dormir(horas: int) -> void:
	for b: Button in _botoes_sono:
		b.disabled = true
	Som.efeito("hora_de_dormir")
	var dia_que_acabou: int = Jogo.dia
	Jogo.dormir(horas)
	_aviso.text = "Dia %d concluído · jogo salvo." % dia_que_acabou
	Som.parar_musica(2.0)
	Som.parar_ambiente(2.0)
	var tw: Tween = create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_fade, "color:a", 1.0, 1.0)
	# último dia do semestre -> boletim; senão, agenda do dia seguinte
	var proxima: String = "res://boletim.tscn" if Jogo.semestre_acabou() else "res://agenda.tscn"
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(proxima))


# ------------------------------------------------------------------ ajudantes

func _novo_painel(largura: float) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 14, 20))
	p.custom_minimum_size = Vector2(largura, 430)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	_paineis.append(p)
	return p


func _barra(cor: Color, altura: int) -> ProgressBar:
	var b: ProgressBar = ProgressBar.new()
	b.show_percentage = false
	b.min_value = 0.0
	b.max_value = 100.0
	b.value = 0.0
	b.custom_minimum_size = Vector2(0, altura)
	b.add_theme_stylebox_override("fill", UIStyle.box(cor, 6, 0))
	b.add_theme_stylebox_override("background", UIStyle.box(Color(1, 1, 1, 0.1), 6, 0))
	return b


func _label(t: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
