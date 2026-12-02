extends Control
## Agenda do dia (Storyboard #08 e #09): um tablet por cima do campus desfocado, com o HUD.
## À esquerda as atividades (arraste, ou clique e depois clique no horário); à direita a grade
## do dia em duas colunas (07:00–14:30 e 15:00–22:30) com as aulas fixas.
## "Começar o dia" esconde o tablet e o dia acontece no campus 3D (#10 a #19).
## No dia 1 aparece o tutorial "Arraste o Almoço para as 12:00".

const PAINEL: Color = Color(0.12, 0.145, 0.25, 0.95)
const TEXTO: Color = Color("#e8ecff")
const SUAVE: Color = Color("#aab3e0")
const LARANJA: Color = Color("#f0a15c")
const VERDE: Color = Color("#7fd6a4")
const CORES_CATEGORIA: Dictionary = {
	"estudo": Color("#2a9d8f"), "refeicao": Color("#e76f51"), "descanso": Color("#8f7fd6"),
	"saude": Color("#d9668f"), "aula": Color("#3f6fb5"),
}
const ICONES: Dictionary = {
	"estudar": "res://assets/ui/icones/geral/livro_branco.png", "monitoria": "res://assets/ui/icones/geral/livro_branco.png",
	"tarefa": "res://assets/ui/icones/apps/tarefas_branco.png", "revisar": "res://assets/ui/icones/apps/revisao_branco.png",
	"grupo": "res://assets/ui/icones/apps/mensagens_branco.png", "almoco": "res://assets/ui/icones/status/nutricao_branco.png",
	"lanche": "res://assets/ui/icones/status/nutricao_branco.png", "jantar": "res://assets/ui/icones/status/nutricao_branco.png",
	"bebedouro": "res://assets/ui/icones/status/hidratacao_branco.png", "pausa": "res://assets/ui/icones/geral/pausa_branco.png",
	"cochilo": "res://assets/ui/icones/status/sono_branco.png", "nami": "res://assets/ui/icones/geral/nami_branco.png",
}
const NOMES_STATUS: Dictionary = {"sono": "Sono", "nutricao": "Nutrição", "hidratacao": "Hidratação", "energia": "Energia", "estresse": "Estresse"}

var hud: Hud = Hud.new()
var popup: WellbeingPopup = WellbeingPopup.new()
var _grade: GradeDia
var _cartoes: Dictionary = {}
var _previsao: Dictionary = {}       # status -> [barra, rótulo]
var _resumo: Label
var _aviso: Label
var _comecar: Button
var _limpar: Button
var _avancar: Button              # "Avançar dias": simula os dias comuns até o próximo acontecimento
var _toast: Label
var _fade: ColorRect
var _rodando: bool = false
var _sobre: CanvasLayer              # camada dos minijogos e apps (acima do HUD)
var _fez_pomodoro: bool = false
var _pular: bool = false
var _pausado: bool = false
var _velocidade: int = 1
var _notas: VBoxContainer            # notificações no rodapé (como no Storyboard)
var campus: Campus3D                 # campus 3D atrás da agenda; o personagem anda nele durante o dia
var _escuro: ColorRect
var _paineis: Array[PanelContainer] = []
var _desfoque: ColorRect             # campus desfocado atrás do tablet
var _selecionado: String = ""        # atividade clicada (depois clica no horário)
var _tutorial: PanelContainer
const ESPERA_POR_VELOCIDADE: Array[float] = [0.7, 0.3, 0.08]   # segundos por bloco de 30 min


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Jogo.bloco_atual = 0
	Jogo.dia_rodando = false
	# de manhã, antes da agenda: cartela do capítulo e cenas da história do dia
	if Jogo.cartela_de_hoje() >= 0:
		get_tree().change_scene_to_file.call_deferred("res://cartela.tscn")
		return
	var manha: Array = Jogo.cenas_da_manha()
	if not manha.is_empty():
		Jogo.fila_cenas = manha
		Jogo.depois_das_cenas = "res://agenda.tscn"
		get_tree().change_scene_to_file.call_deferred("res://historia.tscn")
		return
	# Semana de Provas: dia de prova não tem agenda, tem o planejamento da prova (#53)
	if Jogo.prova_de_hoje() != "" and not Jogo.notas.has(Jogo.prova_de_hoje()):
		get_tree().change_scene_to_file.call_deferred("res://semana_provas.tscn")
		return
	# o campus 3D fica atrás de tudo; na hora de montar a agenda ele aparece escurecido
	campus = Campus3D.new()
	add_child(campus)
	campus.colocar_personagem(Jogo.local_atual if Jogo.local_atual != "" else "parada")
	campus.definir_hora(0, false, true)
	if Jogo.capitulo_do_dia() >= 3:
		campus.ativar_campus_vivo()       # #43: colegas pelo campus
	_desfoque = ColorRect.new()
	var sh: ShaderMaterial = ShaderMaterial.new()
	sh.shader = load("res://desfoque.gdshader") as Shader
	_desfoque.material = sh
	_desfoque.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desfoque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desfoque)
	_escuro = ColorRect.new()
	_escuro.color = Color(0.04, 0.05, 0.12, 0.25)
	_escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_escuro)

	add_child(hud)
	add_child(popup)
	_sobre = CanvasLayer.new()
	_sobre.layer = 30
	add_child(_sobre)
	_painel_atividades()
	_painel_grade()
	_painel_previsao()

	_toast = _label("", 15, TEXTO)
	_toast.position = Vector2(440, 676)
	_toast.size = Vector2(400, 26)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_toast)
	_notas = VBoxContainer.new()
	_notas.alignment = BoxContainer.ALIGNMENT_END
	_notas.add_theme_constant_override("separation", 6)
	_notas.position = Vector2(445, 8)
	_notas.size = Vector2(390, 356)
	_notas.alignment = BoxContainer.ALIGNMENT_BEGIN
	_notas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sobre.add_child(_notas)
	hud.pediu_celular.connect(_abrir_celular)
	hud.pediu_rota.connect(_trocar_rota)
	hud.pediu_pausa.connect(_trocar_pausa)
	hud.pediu_velocidade.connect(_mudar_velocidade)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.6)

	hud.mostrar_hora(0)
	atualizar()
	_mostrar_avisos()
	_notificar("Bom dia! Monte a agenda de hoje no celular.", Color("#2a9d8f"))
	# mensagens da manhã (amigos, mãe, grupo da turma): dão vida ao semestre
	if int(Jogo.variaveis.get("msg_dia", 0)) != Jogo.dia:
		Jogo.variaveis["msg_dia"] = Jogo.dia
		var k: int = 0
		for m: Array in Jogo.mensagens_de_hoje():
			Jogo.mensagens.append({"de": m[0], "texto": m[1], "minha": false, "dia": Jogo.dia})
			get_tree().create_timer(1.2 + k * 1.4).timeout.connect(_notificar.bind("%s: %s" % [m[0], m[1]], Color("#f4f2ee")))
			k += 1
	if Jogo.dia == 1:
		_mostrar_tutorial()

	_atualizar_agora(-1)
	Som.musica("tema_principal")
	Som.ambiente("dia_passaros")


# ================================================================ montagem da tela

func _painel_atividades() -> void:
	var p: PanelContainer = _painel(Vector2(20, 118), Vector2(400, 548))
	p.set_meta("sem_escala", true)   # cartões têm tamanho fixo: o texto não cresce aqui
	var v: VBoxContainer = p.get_child(0)
	var topo: HBoxContainer = HBoxContainer.new()
	v.add_child(topo)
	var titulo: Label = _label("Atividades", 20, TEXTO)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	var dica: Label = _label("Meta: " + str(Jogo.CAPITULOS[Jogo.capitulo_do_dia()].get("meta", "")), 13, Color("#f6c445"))
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(dica)
	var grade: GridContainer = GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	v.add_child(grade)
	for a: Dictionary in Jogo.catalogo:
		var c: CartaoAtividade = CartaoAtividade.new()
		c.id = a["id"]
		c.cor = CORES_CATEGORIA.get(a["categoria"], SUAVE)
		c.custom_minimum_size = Vector2(178, 62)
		grade.add_child(c)
		c.montar(a, _resumo_efeitos(a))
		_cartoes[a["id"]] = c


func _painel_grade() -> void:
	var p: PanelContainer = _painel(Vector2(440, 118), Vector2(400, 548))
	var v: VBoxContainer = p.get_child(0)
	v.add_child(_label("Seu dia  ·  07:00 às 23:00", 16, TEXTO))
	_grade = GradeDia.new()
	_grade.dono = self
	_grade.custom_minimum_size = Vector2(370, 32 * 14.6)
	v.add_child(_grade)


func _painel_previsao() -> void:
	var p: PanelContainer = _painel(Vector2(860, 118), Vector2(400, 548))
	var v: VBoxContainer = p.get_child(0)
	v.add_child(_label("Previsão para as 23:00", 20, TEXTO))
	for k: String in Jogo.STATUS_NOMES:
		var linha: HBoxContainer = HBoxContainer.new()
		v.add_child(linha)
		var n: Label = _label(NOMES_STATUS[k], 14, SUAVE)
		n.custom_minimum_size = Vector2(90, 0)
		linha.add_child(n)
		var b: ProgressBar = ProgressBar.new()
		b.show_percentage = false
		b.custom_minimum_size = Vector2(190, 14)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_theme_stylebox_override("fill", UIStyle.box(Hud.CORES[k], 5, 0))
		b.add_theme_stylebox_override("background", UIStyle.box(Color("#2b3358"), 5, 0))
		linha.add_child(b)
		var r: Label = _label("", 14, TEXTO)
		r.custom_minimum_size = Vector2(80, 0)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linha.add_child(r)
		_previsao[k] = [b, r]
	v.add_child(HSeparator.new())
	_resumo = _label("", 15, TEXTO)
	_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD
	_resumo.custom_minimum_size = Vector2(360, 0)
	v.add_child(_resumo)
	_aviso = _label("", 14, LARANJA)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD
	_aviso.custom_minimum_size = Vector2(360, 0)
	v.add_child(_aviso)
	var espaco: Control = Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(espaco)
	# dias comuns podem passar sozinhos, repetindo esta agenda, até o próximo acontecimento da história
	if not Jogo.dia_com_historia(Jogo.dia):
		_avancar = Button.new()
		_avancar.text = "Pular para o dia %d (repetir esta agenda)  >>" % Jogo.proximo_dia_de_historia()
		_avancar.tooltip_text = "Os dias comuns passam sozinhos com esta agenda. Para nos dias com acontecimentos da história."
		_avancar.custom_minimum_size = Vector2(0, 38)
		_avancar.add_theme_font_size_override("font_size", 14)
		UIStyle.style_button(_avancar, Color("#3d4a82"), Color("#4d5ca0"))
		_avancar.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_avancar.pressed.connect(_avancar_dias)
		v.add_child(_avancar)
	var botoes: HBoxContainer = HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 10)
	v.add_child(botoes)
	_limpar = Button.new()
	_limpar.text = "Limpar"
	_limpar.custom_minimum_size = Vector2(110, 48)
	UIStyle.style_button(_limpar, Color("#1f2540"), Color("#34407a"))
	_limpar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_limpar.pressed.connect(func() -> void:
		Jogo.agenda.clear()
		atualizar())
	botoes.add_child(_limpar)
	_comecar = Button.new()
	_comecar.text = "Começar o dia  ▶"
	_comecar.custom_minimum_size = Vector2(0, 48)
	_comecar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comecar.add_theme_font_size_override("font_size", 18)
	UIStyle.style_button(_comecar, Color("#2a9d8f"), Color("#34b8a8"))
	_comecar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_comecar.pressed.connect(_comecar_dia)
	botoes.add_child(_comecar)


## "Avançar dias": repete a agenda montada hoje nos dias comuns, com as mesmas regras do jogo,
## e para no próximo dia com acontecimento da história (Jogo.simular_dias).
func _avancar_dias() -> void:
	if _rodando or Jogo.agenda.is_empty():
		return
	_rodando = true
	_avancar.disabled = true
	_comecar.disabled = true
	_limpar.disabled = true
	var primeiro: int = Jogo.dia
	var n: int = Jogo.simular_dias(Jogo.agenda.duplicate(true))
	var camada: CanvasLayer = CanvasLayer.new()
	camada.layer = 40
	add_child(camada)
	var fundo: ColorRect = ColorRect.new()
	fundo.color = Color(0.03, 0.04, 0.1, 0.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var soma: float = 0.0
	for d: String in Jogo.dominio:
		soma += float(Jogo.dominio[d])
	var media: int = int(round(100.0 * soma / maxf(Jogo.dominio.size(), 1)))
	var texto: Label = _label("", 24, TEXTO)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.position = Vector2(0, 290)
	texto.size = Vector2(1280, 140)
	texto.text = "Dias %d a %d passaram com a sua agenda.\nDomínio médio: %d%%  ·  Saúde: %d%%  ·  R$ %d\n\nDia %d" % [
		primeiro, primeiro + n - 1, media, int(round(Jogo.saude_media())), int(Jogo.dinheiro), Jogo.dia]
	texto.modulate.a = 0.0
	camada.add_child(texto)
	Som.efeito("pagina_virando")
	var tw: Tween = create_tween()
	tw.tween_property(fundo, "color:a", 0.96, 0.5)
	tw.tween_property(texto, "modulate:a", 1.0, 0.4)
	tw.tween_interval(2.4)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file("res://agenda.tscn"))


func _botao_pequeno(t: String) -> Button:
	var b: Button = Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(80, 30)
	b.add_theme_font_size_override("font_size", 13)
	UIStyle.style_button(b, Color("#2b3450"), Color("#34407a"))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


## "1 h · Biblioteca · 16:00" (duração · lugar · horário fixo)
func _linha_local(a: Dictionary) -> String:
	var partes: Array[String] = [_duracao(int(a["blocos"]))]
	var l: String = str(a.get("local", ""))
	if l != "" and campus != null and campus._locais.has(l):
		partes.append(str(campus._locais[l]["nome"]).replace("Bebedouro da praça", "Praça central"))
	if a.has("horario"):
		partes.append("ter e qui " + str(a["horario"]))
	if int(a.get("dinheiro", 0)) > 0:
		partes.append("R$ %d" % int(a["dinheiro"]))
	return " · ".join(partes)


## Quadro #09: no dia 1, um balão ensina a arrastar o almoço para as 12:00.
func _mostrar_tutorial() -> void:
	if Jogo.agenda.any(func(i: Dictionary) -> bool: return i["id"] == "almoco"):
		return
	_tutorial = PanelContainer.new()
	_tutorial.add_theme_stylebox_override("panel", UIStyle.box(Color("#f4f2ee"), 10, 12))
	_tutorial.position = Vector2(600, 270)
	_tutorial.custom_minimum_size = Vector2(250, 0)
	_tutorial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tutorial)
	var v: VBoxContainer = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial.add_child(v)
	v.add_child(_label("TUTORIAL", 11, Color("#e76f51")))
	var t: Label = _label("Arraste o Almoço para as 12:00. Comer também conta!", 14, Color("#1c2340"))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(t)
	var tw: Tween = _tutorial.create_tween().set_loops()
	tw.tween_property(_tutorial, "position:y", 262.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_tutorial, "position:y", 270.0, 0.6).set_trans(Tween.TRANS_SINE)


# ================================================================ agenda

func colocar(id: String, bloco: int) -> void:
	if _rodando or not Jogo.cabe(id, bloco):
		return
	var item: Dictionary = {"id": id, "inicio": bloco}
	var a: Dictionary = Jogo.atividade(id)
	# "Estudar um tópico", "Monitoria" e "Fazer uma tarefa": escolhe o quê
	if a.has("escolhe"):
		var sel: Seletor = Seletor.new()
		sel.tipo = a["escolhe"]
		sel.titulo = a["nome"]
		_sobre.add_child(sel)
		var r: Dictionary = await sel.terminou
		if r.is_empty() or not Jogo.cabe(id, bloco):
			return
		item.merge(r)
	Jogo.agenda.append(item)
	Som.efeito("pagina_virando", -6.0)
	atualizar()


## Tira da agenda a atividade que começa no bloco "inicio".
func tirar(inicio: int) -> void:
	if _rodando:
		return
	Jogo.agenda = Jogo.agenda.filter(func(i: Dictionary) -> bool: return i["inicio"] != inicio)
	Som.efeito("ui_clique")
	atualizar()


func _abrir_app(classe: GDScript) -> void:
	_sobre.add_child(classe.new())


## Notificações da manhã: tarefas novas, entregas e prazos perdidos (Jogo.avisos).
func _mostrar_avisos() -> void:
	var lista: Array[String] = Jogo.avisos.duplicate()
	Jogo.avisos.clear()
	for i: int in range(lista.size()):
		get_tree().create_timer(0.6 + i * 0.5).timeout.connect(_notificar.bind(lista[i], Color("#f4f2ee")))


## Notificação no rodapé (como no Storyboard): aparece, fica alguns segundos e some.
func _notificar(texto: String, cor: Color = Color(0.08, 0.1, 0.2, 0.92)) -> void:
	if _notas == null:
		return
	var n: PanelContainer = PanelContainer.new()
	n.add_theme_stylebox_override("panel", UIStyle.box(cor, 8, 10))
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: Label = _label(texto, 13, Color("#1c2340") if cor.v > 0.8 else Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	t.custom_minimum_size = Vector2(366, 0)
	n.add_child(t)
	_notas.add_child(n)
	while _notas.get_child_count() > 4:
		_notas.get_child(0).free()
	if cor.v > 0.8:
		Som.efeito("notificacao", -6.0)
	n.modulate.a = 0.0
	var tw: Tween = n.create_tween()        # o tween morre junto com a notificação
	tw.tween_property(n, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.5)
	tw.tween_property(n, "modulate:a", 0.0, 0.4)
	tw.tween_callback(n.queue_free)


# ================================================================ celular, rota, pausa e velocidade

## _input (e não _unhandled) porque o Godot usa o Tab para trocar o foco dos botões.
func _input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var aberto: bool = _sobre.get_children().any(func(c: Node) -> bool: return c is Minijogo)
	match k.keycode:
		KEY_TAB:
			get_viewport().set_input_as_handled()
			if not aberto:
				_abrir_celular()
			else:
				for c: Node in _sobre.get_children():
					if c is Celular:
						(c as Celular).fechar({})     # Tab de novo fecha o celular
		KEY_R:
			_trocar_rota()
		KEY_SPACE:
			if _rodando and not aberto:
				_trocar_pausa()
		KEY_1, KEY_2, KEY_3:
			if _rodando and not aberto:
				_mudar_velocidade(k.keycode - KEY_0)


func _abrir_celular() -> void:
	if _sobre.get_children().any(func(c: Node) -> bool: return c is Minijogo):
		return
	Som.efeito("ui_clique")
	var cel: Celular = Celular.new()
	_sobre.add_child(cel)
	var r: Dictionary = await cel.terminou
	if r.get("app", "") == "agenda":
		_mostrar_paineis(not _paineis[0].visible if _rodando else true)   # o app Agenda abre o tablet
	elif r.get("app", "") == "rota":
		# app Mapa (#26): mostra no campus a rota do Dijkstra até o destino tocado
		var rr: Dictionary = Rotas.new().menor_caminho(Jogo.local_atual, r["destino"], Jogo.rota_saudavel, Jogo.chovendo(Jogo.bloco_atual))
		if not _rodando:
			_mostrar_paineis(false)
			campus.mostrar_rota(rr["caminho"])        # antes do dia começar: só mostra a rota
		else:
			# durante o dia (#08): "o personagem parte para o destino tocado"
			var ida: Dictionary = Jogo.deslocar(r["destino"], Jogo.bloco_atual)
			if not ida.is_empty():
				campus.andar(ida["caminho"], clampf(float(ida["minutos"]) * 0.3, 1.2, 3.5))
		_notificar("Rota até %s · %d min · −%s água · rota %s" % [campus._locais[r["destino"]]["nome"], int(round(rr["minutos"])),
			("%.1f" % float(rr["agua"])).replace(".", ","), "saudável" if Jogo.rota_saudavel else "rápida"])
		hud.atualizar()


func _trocar_rota() -> void:
	Jogo.rota_saudavel = not Jogo.rota_saudavel
	hud.atualizar()
	_notificar("Rota %s: %s" % ["saudável" if Jogo.rota_saudavel else "rápida",
		"prefere as passarelas cobertas" if Jogo.rota_saudavel else "caminho mais curto, pelo sol"])


func _trocar_pausa() -> void:
	_pausado = not _pausado
	hud.mostrar_controles(_velocidade, _pausado)


func _mudar_velocidade(v: int) -> void:
	_velocidade = clampi(v, 1, 3)
	_pausado = false
	hud.mostrar_controles(_velocidade, _pausado)


## A caminhada no campus para junto com o relógio (pausa ou celular aberto) e acelera com 2x/3x.
func _process(_delta: float) -> void:
	if campus == null:
		return
	var parado: bool = _pausado or _sobre.get_children().any(func(c: Node) -> bool: return c is Minijogo)
	campus.escala_tempo = 0.0 if parado else float([1.0, 1.8, 3.0][_velocidade - 1])


func _mostrar_paineis(ver: bool) -> void:
	for p: PanelContainer in _paineis:
		p.visible = ver
	_desfoque.visible = ver
	_escuro.visible = ver
	# com o tablet aberto as notificações descem do topo; no campus, sobem do rodapé (#10)
	_notas.alignment = BoxContainer.ALIGNMENT_BEGIN if ver else BoxContainer.ALIGNMENT_END
	_notas.position = Vector2(445, 8) if ver else Vector2(445, 300)
	if _tutorial != null:
		_tutorial.visible = ver


## Espera o tempo de um bloco conforme a velocidade; fica parado se pausou ou se o celular está aberto.
func _esperar_bloco() -> void:
	var t: float = 0.0
	while t < ESPERA_POR_VELOCIDADE[_velocidade - 1] and not _pular:
		await get_tree().process_frame
		var parado: bool = _pausado or _sobre.get_children().any(func(c: Node) -> bool: return c is Minijogo)
		if not parado:
			t += get_process_delta_time()


## Canto superior direito do HUD: o que está acontecendo agora e o que vem depois.
func _atualizar_agora(b: int) -> void:
	var texto: String = ""
	var o: Dictionary = Jogo.no_bloco(b) if b < Jogo.BLOCOS_DO_DIA else {"tipo": "livre"}
	if _rodando and o["tipo"] != "livre":
		var nome: String = str(o["nome"]) if o["tipo"] == "aula" else Jogo.nome_do_item(o["item"])
		var dur: int = int(o["blocos"]) if o["tipo"] == "aula" else int(o["atividade"]["blocos"])
		texto = "Agora: %s (%d%%)" % [nome, int(100.0 * (b - int(o["inicio"])) / dur)]
	for k: int in range(b + 1, Jogo.BLOCOS_DO_DIA):
		var p: Dictionary = Jogo.no_bloco(k)
		if p["tipo"] != "livre" and int(p["inicio"]) == k:
			var nome2: String = str(p["nome"]) if p["tipo"] == "aula" else Jogo.nome_do_item(p["item"])
			texto += ("\n" if texto != "" else "") + "Próxima: %s às %s" % [nome2, Jogo.hora_de(k)]
			break
	hud.mostrar_agora(texto)


## Recalcula a previsão, a eficiência e quais cartões já foram usados.
func atualizar() -> void:
	var usados: Array = Jogo.agenda.map(func(i: Dictionary) -> String: return i["id"])
	for id: String in _cartoes:
		var a: Dictionary = Jogo.atividade(id)
		var sem_tarefa: bool = a.get("escolhe", "") == "tarefa" and Jogo.tarefas_abertas().is_empty()
		(_cartoes[id] as CartaoAtividade).usado = usados.count(id) >= int(a.get("repetivel", 1)) or not Jogo.disponivel_hoje(id) or sem_tarefa
	var prev: Dictionary = Jogo.prever()
	for k: String in Jogo.STATUS_NOMES:
		var agora: float = float(Jogo.status_manha[k])
		var depois: float = float(prev[k])
		(_previsao[k][0] as ProgressBar).value = depois
		var rot: Label = _previsao[k][1]
		rot.text = "%d → %d" % [int(agora), int(depois)]
		var ruim: bool = depois > 75.0 if k == "estresse" else depois < 25.0
		rot.add_theme_color_override("font_color", Color("#ff8a7a") if ruim else TEXTO)

	var melhor: Dictionary = Jogo.calcular_melhor_agenda()
	var meu: float = Jogo.valor_da_agenda()
	var usados_blocos: int = 0
	for i: Dictionary in Jogo.agenda:
		usados_blocos += int(Jogo.atividade(i["id"])["blocos"])
	_resumo.text = "Valor da sua agenda: %d pts\nMelhor agenda possível hoje: %d pts\nEficiência: %d%%\nTempo livre usado: %s de %s\nGasto: R$ %d" % [
		int(meu), int(melhor["valor"]), int(round(100.0 * meu / maxf(melhor["valor"], 1.0))),
		_duracao(usados_blocos), _duracao(Jogo.blocos_livres()), int(Jogo.custo_da_agenda())]
	var avisos: Array[String] = []
	if not usados.has("almoco") and not usados.has("lanche"):
		avisos.append("Sem almoço nem lanche: a nutrição vai cair muito.")
	if float(prev["hidratacao"]) < 25.0:
		avisos.append("Passe no bebedouro, tá calor!")
	if float(prev["estresse"]) > 75.0:
		avisos.append("Estresse alto: uma pausa ou o NAMI ajudam.")
	_aviso.text = "\n".join(avisos)
	if _avancar != null and not _rodando:
		_avancar.disabled = Jogo.agenda.is_empty()
	if _tutorial != null and usados.has("almoco"):
		_tutorial.queue_free()
		_tutorial = null
		_notificar("Boa! Agora é só clicar em Começar o dia.", Color("#2a9d8f"))
	_grade.queue_redraw()


func _resumo_efeitos(a: Dictionary) -> String:
	var partes: Array[String] = [_duracao(int(a["blocos"]))]
	for k: String in a["efeitos"]:
		var v: int = int(a["efeitos"][k])
		partes.append("%s %s%d" % [NOMES_STATUS[k], "+" if v > 0 else "", v])
	if int(a.get("dinheiro", 0)) > 0:
		partes.append("R$ %d" % int(a["dinheiro"]))
	if int(a.get("repetivel", 1)) > 1:
		partes.append("até %dx" % int(a["repetivel"]))
	if a.has("horario"):
		partes.append("ter e qui, %s" % a["horario"])
	return " · ".join(partes)


func _duracao(blocos: int) -> String:
	var m: int = blocos * 30
	return ("%d h" % (m / 60) if m % 60 == 0 else "%dh%02d" % [m / 60, m % 60]) if m >= 60 else "%d min" % m


# ================================================================ o dia passando

## Vai até o local da atividade pela rota do Dijkstra (água, bebedouros, pico).
func _viajar(o: Dictionary, b: int) -> void:
	var r: Dictionary = Jogo.deslocar(Jogo.local_do_bloco(o), b)
	if r.is_empty():
		return
	_notificar("Indo para %s · %d min · −%s água · rota %s" % [r["destino"], int(round(r["minutos"])),
		("%.1f" % float(r["agua"])).replace(".", ","), "saudável" if Jogo.rota_saudavel else "rápida"])
	hud.atualizar()
	# tutorial do dia 1 (Entregáveis: "montar a agenda, seguir a rota, beber água")
	if Jogo.dia == 1 and not bool(Jogo.variaveis.get("tutorial_rota", false)):
		Jogo.variaveis["tutorial_rota"] = true
		_notificar("Tutorial: seu personagem segue a rota laranja (Dijkstra). Aperte R para a rota saudável, pela sombra.", Color("#f4f2ee"))
	# o personagem anda pela rota do Dijkstra no campus 3D (mais ou menos 1 s a cada 3 min de caminhada)
	if not _pular:
		await campus.andar(r["caminho"], clampf(float(r["minutos"]) * 0.3, 1.2, 3.5))
	else:
		campus.colocar_personagem(Jogo.local_atual)
	if int(r["bebedouros"]) > 0:
		Jogo.bebedouros_hoje += 1
		_notificar("+30 Hidratação · bebedouro no caminho", Color("#4fc3f7"))
		campus.texto_flutuante("+30 Hidratação", Color("#4fc3f7"))
		Som.efeito("bebedouro_gole", -4.0)


func _comecar_dia() -> void:
	if _rodando:
		return
	_rodando = true
	hud.mostrar_controles(_velocidade, _pausado)
	_limpar.disabled = true
	_comecar.text = "Pular o dia  ⏩"
	_comecar.pressed.disconnect(_comecar_dia)
	_comecar.pressed.connect(func() -> void:
		_pular = true
		campus.terminar_caminhada())
	for c: CartaoAtividade in _cartoes.values():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Jogo.comecar_dia()
	Jogo.dia_rodando = true
	hud.atualizar()
	var avisou: bool = false
	# a agenda sai da frente e o dia acontece no campus 3D
	_comecar.reparent(self)
	_comecar.position = Vector2(1080, 668)
	_comecar.size = Vector2(186, 44)
	_comecar.custom_minimum_size = Vector2(186, 44)
	_mostrar_paineis(false)
	campus.colocar_personagem("parada")
	_notificar("Q/E gira · roda do mouse dá zoom · WASD move · V visão aérea · F volta para você")
	await campus.chegar_onibus(_velocidade > 1)

	for b: int in range(Jogo.BLOCOS_DO_DIA):
		var o: Dictionary = Jogo.no_bloco(b)
		Jogo.bloco_atual = b
		_atualizar_agora(b)
		campus.definir_hora(b, Jogo.chovendo(b))
		if Jogo.dia == 1 and b == 10 and not bool(Jogo.variaveis.get("tutorial_agua", false)):
			Jogo.variaveis["tutorial_agua"] = true
			_notificar("Dica: passe nos bebedouros quando estiver calor!", Color("#2a9d8f"))     # quadro #11
		if b == 8 and Jogo.sol_forte(b) and not Jogo.rota_saudavel:
			_notificar("Sol forte · Horário de pico. Aperte R para a rota saudável.", Color("#f0a15c"))
		if b == Jogo.BLOCO_CHUVA and Jogo.chove_hoje():
			_notificar("Começou a chover · rota recalculada", Color("#457b9d"))
			Som.ambiente("chuva")
		if o["tipo"] != "livre" and o["inicio"] == b:
			await _viajar(o, b)
			if o["tipo"] == "atividade":
				# Balanço (#13): estudo rende conforme o estado na hora (estresse, sono, comida, água)
				var cat: String = str(o["atividade"]["categoria"])
				Jogo.fracao_realizada[b] = clampf(Jogo.rendimento_estudo(), 0.4, 1.0) if cat == "estudo" else 1.0
				if o["item"]["id"] == "bebedouro":
					Jogo.bebedouros_hoje += 1
			_toast.text = "Começou: " + (str(o["nome"]) if o["tipo"] == "aula" else Jogo.nome_do_item(o["item"]))
			Som.efeito("ui_hover", -4.0)
		# cenas da história que acontecem neste horário
		await _tocar_cenas(Jogo.cenas_do_bloco(b, o))
		# aula: o professor propõe uma atividade (os minijogos ficam dentro das aulas)
		if o["tipo"] == "aula" and o["inicio"] == b:
			Jogo.foco_aula = 1.0
			if not _pular and Jogo.disciplina_da_aula(o) != "":
				var aula: AulaInterativa = AulaInterativa.new()
				aula.disciplina = Jogo.disciplina_da_aula(o)
				_sobre.add_child(aula)
				var ra: Dictionary = await aula.terminou
				Jogo.foco_aula = float(ra.get("foco", 1.0))
				var pct: int = int(round((Jogo.foco_aula - 1.0) * 100.0))
				_notificar("Aula: aproveitamento %s%d%%" % ["+" if pct >= 0 else "", pct], Color("#2a9d8f") if pct >= 0 else Color(0.08, 0.1, 0.2, 0.92))
				hud.atualizar()
		if o["tipo"] != "livre" and o["inicio"] == b and o["tipo"] == "atividade":
			await _minijogo_da_atividade(o["item"])
		elif o["tipo"] == "livre":
			_toast.text = "Tempo livre"
		_grade.agora = b
		_grade.queue_redraw()
		await _esperar_bloco()
		var foco: float = float(o["item"].get("foco", 1.0)) if o["tipo"] == "atividade" else 1.0
		var antes: Dictionary = Jogo.ganhos_do_dia().duplicate()
		Jogo.passar_bloco(b, foco)
		hud.mostrar_hora(b + 1)
		hud.atualizar()
		# o que você aprendeu neste bloco
		for t: String in Jogo.ganhos_do_dia():
			var g: float = float(Jogo.ganhos_do_dia()[t]) - float(antes.get(t, 0.0))
			if g >= 0.005:
				var fim: bool = o["tipo"] != "livre" and b == int(o["inicio"]) + (int(o["blocos"]) if o["tipo"] == "aula" else int(o["atividade"]["blocos"])) - 1
				if fim:
					_notificar("+%d%% de domínio em %s" % [maxi(1, int(round(float(Jogo.ganhos_do_dia()[t]) * 100.0))), Jogo.topicos[t]["nome"]], Color("#2a9d8f"))
		await _tocar_cenas(Jogo.cenas_depois_do_bloco(b, o))
		# crise de ansiedade (estresse > 90 e humor ansioso): o popup do Marcelo pausa o jogo
		if not avisou and Jogo.em_crise():
			avisou = true
			_pular = false
			var vinheta: ColorRect = ColorRect.new()
			var shv: ShaderMaterial = ShaderMaterial.new()
			shv.shader = load("res://vinheta.gdshader") as Shader
			vinheta.material = shv
			vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
			vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vinheta.visible = Acessibilidade.efeitos_tela
			add_child(vinheta)
			Som.efeito("batimento", -4.0)
			popup.open()
			var nami: bool = await _resposta_popup()
			vinheta.queue_free()
			if nami:
				Jogo.status["estresse"] = maxf(float(Jogo.status["estresse"]) - 22.0, 0.0)
				Jogo.humor = Humor.BEM
				Som.humor(Jogo.humor)
				Jogo.registrar_conquista("pediu_ajuda")
			else:
				# Respiração (cena 51): "cada ciclo certo reduz o estresse e devolve o humor a Ansioso ou Bem"
				var resp: Respiracao = Respiracao.new()
				_sobre.add_child(resp)
				var rr: Dictionary = await resp.terminou
				var baixou: float = float(rr.get("estresse_antes", 0.0)) - float(rr.get("estresse_depois", 0.0))
				Jogo.humor = Humor.BEM if baixou >= 20.0 else Humor.ANSIOSO
				Som.humor(Jogo.humor)
			hud.atualizar()

	_toast.text = "23:00 · fim do dia"
	Jogo.dia_rodando = false
	Jogo.fechar_dia()
	Som.efeito("dominio_subiu_plim")
	# cenas da noite (antes do Balanço). A do dia 32 é a Cena 48 do Marcelo.
	var proxima: String = "res://progresso_dia.tscn"
	var noite: Array = Jogo.cenas_da_noite()
	if noite.has("bia_vai_trancar"):
		# #47: antes da Cena 48, o jogo mostra o estresse da Bia se espalhando pelo grafo
		var g2: GrafoOverlay = GrafoOverlay.new()
		g2.modo = "estresse"
		_sobre.add_child(g2)
		await g2.terminou
		Jogo.cena48_na_historia = true
		proxima = "res://cena_48.tscn"
	elif not noite.is_empty():
		Jogo.fila_cenas = noite
		Jogo.legenda_cenas = ""
		Jogo.depois_das_cenas = "res://progresso_dia.tscn"
		proxima = "res://historia.tscn"
	var tw: Tween = create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(_fade, "color:a", 1.0, 0.8)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(proxima))


## Toca cenas da história por cima da agenda, com o cenário de fundo.
func _tocar_cenas(ids: Array) -> void:
	if ids.is_empty():
		return
	_pular = false
	var camada: CanvasLayer = CanvasLayer.new()
	camada.layer = 8
	add_child(camada)
	var preto: ColorRect = ColorRect.new()
	preto.color = Color.BLACK
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(preto)
	var tela: TextureRect = TextureRect.new()
	tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.texture = load("res://assets/cenarios/passarela_meiodia.png") as Texture2D
	camada.add_child(tela)
	var leitor: LeitorCenas = LeitorCenas.new()
	leitor.fundo = tela
	add_child(leitor)
	camada.offset = Vector2.ZERO
	preto.modulate.a = 0.0
	tela.modulate.a = 0.0
	var tw: Tween = create_tween().set_parallel()
	tw.tween_property(preto, "modulate:a", 1.0, 0.35)
	tw.tween_property(tela, "modulate:a", 1.0, 0.35)
	await tw.finished
	for id: String in ids:
		await leitor.tocar(id)
	var tw2: Tween = create_tween().set_parallel()
	tw2.tween_property(preto, "modulate:a", 0.0, 0.35)
	tw2.tween_property(tela, "modulate:a", 0.0, 0.35)
	await tw2.finished
	leitor.queue_free()
	camada.queue_free()
	atualizar()


## Quando uma atividade começa, acontece uma interação com o jogador (data/dialogos.json,
## cenas com "atividade"): escolher o prato na cantina, com quem sentar, como estudar, qual
## dúvida levar ao Rafa, o que conversar no NAMI... As escolhas mudam status, dinheiro,
## amizades e o quanto a atividade rende. "Revisar com flashcards" abre os Flashcards.
func _minijogo_da_atividade(item: Dictionary) -> void:
	Jogo.foco_atividade = 1.0
	Jogo.topico_atual = str(item.get("topico", ""))
	if _pular:
		if item["id"] == "revisar":
			Jogo.revisar_sem_minijogo()     # pulou o dia: a revisão acontece sem os flashcards
		return
	if item["id"] == "grupo" and not bool(Jogo.variaveis.get("viu_grafo_grupo", false)):
		# #45: o grafo de amizades aparece sobre a biblioteca; o grupo é a componente conexa (BFS)
		Jogo.variaveis["viu_grafo_grupo"] = true
		var g: GrafoOverlay = GrafoOverlay.new()
		g.modo = "grupo"
		_sobre.add_child(g)
		await g.terminou
	var cena: String = Jogo.interacao_para(str(item["id"]))
	if cena != "":
		await _tocar_cenas([cena])
	if str(Jogo.variaveis.get("_minijogo", "")) == "respiracao":
		Jogo.variaveis.erase("_minijogo")
		var resp: Respiracao = Respiracao.new()
		_sobre.add_child(resp)
		await resp.terminou
	if item["id"] == "revisar":
		var f: Flashcards = Flashcards.new()
		_sobre.add_child(f)
		await f.terminou
	item["foco"] = Jogo.foco_atividade
	hud.atualizar()


## Pergunta se o jogador quer fazer o minijogo da atividade (o jogo pausa enquanto decide).
func _quer_minijogo(nome: String, explica: String, recusar: String) -> bool:
	var caixa: PanelContainer = PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UIStyle.box(Color(0.08, 0.1, 0.2, 0.96), 10, 16))
	caixa.position = Vector2(440, 250)
	caixa.custom_minimum_size = Vector2(400, 0)
	_sobre.add_child(caixa)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	caixa.add_child(v)
	v.add_child(_label("Minijogo: " + nome, 18, TEXTO))
	var e: Label = _label(explica, 13, SUAVE)
	e.autowrap_mode = TextServer.AUTOWRAP_WORD
	e.custom_minimum_size = Vector2(368, 0)
	v.add_child(e)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var estado: Dictionary = {"r": -1}
	var sim: Button = _botao_pequeno("Jogar (rende mais)")
	UIStyle.style_button(sim, Color("#2a9d8f"), Color("#34b8a8"))
	sim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim.pressed.connect(func() -> void: estado["r"] = 1)
	h.add_child(sim)
	var nao: Button = _botao_pequeno(recusar)
	nao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nao.pressed.connect(func() -> void: estado["r"] = 0)
	h.add_child(nao)
	_pausado = true
	hud.mostrar_controles(_velocidade, _pausado)
	while int(estado["r"]) < 0:
		await get_tree().process_frame
	caixa.queue_free()
	_pausado = false
	hud.mostrar_controles(_velocidade, _pausado)
	return int(estado["r"]) == 1


func _resposta_popup() -> bool:
	var estado: Dictionary = {"pronto": false, "nami": false}
	var a: Callable = func() -> void:
		estado["pronto"] = true
		estado["nami"] = true
	var b: Callable = func() -> void: estado["pronto"] = true
	popup.go_to_nami.connect(a, CONNECT_ONE_SHOT)
	popup.breathe.connect(b, CONNECT_ONE_SHOT)
	while not estado["pronto"]:
		await get_tree().process_frame
	if popup.go_to_nami.is_connected(a):
		popup.go_to_nami.disconnect(a)
	if popup.breathe.is_connected(b):
		popup.breathe.disconnect(b)
	return estado["nami"]


# ================================================================ ajudantes

func _painel(pos: Vector2, tam: Vector2) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 12, 14))
	p.position = pos
	p.size = tam
	add_child(p)
	_paineis.append(p)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return p


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


# ================================================================ cartão (arrastável)

class CartaoAtividade extends PanelContainer:
	var id: String = ""
	var cor: Color = Color.WHITE
	var usado: bool = false:
		set(v):
			usado = v
			modulate.a = 0.35 if v else 1.0
			mouse_default_cursor_shape = Control.CURSOR_ARROW if v else Control.CURSOR_DRAG

	func montar(a: Dictionary, resumo: String) -> void:
		add_theme_stylebox_override("panel", UIStyle.box(cor.darkened(0.55), 8, 8, cor, 2))
		mouse_default_cursor_shape = Control.CURSOR_DRAG
		tooltip_text = resumo
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(v)
		var n: Label = Label.new()
		n.text = a["nome"]
		n.add_theme_font_size_override("font_size", 14)
		n.add_theme_color_override("font_color", Color.WHITE)
		n.clip_text = true
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(n)
		var r: Label = Label.new()
		r.text = resumo
		r.autowrap_mode = TextServer.AUTOWRAP_WORD
		r.add_theme_font_size_override("font_size", 11)
		r.add_theme_color_override("font_color", Color("#cfd6ff"))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(r)

	func _get_drag_data(_pos: Vector2) -> Variant:
		if usado:
			return null
		var previa: PanelContainer = PanelContainer.new()
		previa.add_theme_stylebox_override("panel", UIStyle.box(cor, 8, 8))
		var l: Label = Label.new()
		l.text = Jogo.atividade(id)["nome"]
		previa.add_child(l)
		set_drag_preview(previa)
		return {"atividade": id}


# ================================================================ grade do dia (recebe os cartões)

class GradeDia extends Control:
	var dono: Node
	var agora: int = -1
	var _hover_bloco: int = -1
	var _hover_id: String = ""
	const LARG_HORA: float = 50.0

	func _altura() -> float:
		return size.y / float(Jogo.BLOCOS_DO_DIA)

	func _bloco_em(pos: Vector2) -> int:
		return clampi(int(pos.y / _altura()), 0, Jogo.BLOCOS_DO_DIA - 1)

	func _can_drop_data(pos: Vector2, data: Variant) -> bool:
		if typeof(data) != TYPE_DICTIONARY or not data.has("atividade"):
			return false
		_hover_bloco = _bloco_em(pos)
		_hover_id = data["atividade"]
		queue_redraw()
		return Jogo.cabe(_hover_id, _hover_bloco)

	func _drop_data(pos: Vector2, data: Variant) -> void:
		_hover_bloco = -1
		dono.colocar(data["atividade"], _bloco_em(pos))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
			_hover_bloco = -1
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var o: Dictionary = Jogo.no_bloco(_bloco_em(mb.position))
			if o["tipo"] == "atividade":
				dono.tirar(o["inicio"])

	func _draw() -> void:
		var f: Font = ThemeDB.fallback_font
		var h: float = _altura()
		var x0: float = LARG_HORA
		var w: float = size.x - LARG_HORA
		for b: int in range(Jogo.BLOCOS_DO_DIA):
			var y: float = b * h
			if b % 2 == 0:
				draw_string(f, Vector2(0, y + h * 0.8), Jogo.hora_de(b), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#aab3e0"))
			draw_rect(Rect2(x0, y, w, h - 1), Color(1, 1, 1, 0.05 if b % 2 == 0 else 0.03))
		# aulas e atividades
		var desenhados: Dictionary = {}
		for b: int in range(Jogo.BLOCOS_DO_DIA):
			var o: Dictionary = Jogo.no_bloco(b)
			if o["tipo"] == "livre" or desenhados.has(o["inicio"]):
				continue
			desenhados[o["inicio"]] = true
			var blocos: int = o["blocos"] if o["tipo"] == "aula" else int(o["atividade"]["blocos"])
			var nome: String = o["nome"] if o["tipo"] == "aula" else Jogo.nome_do_item(o["item"])
			var cat: String = "aula" if o["tipo"] == "aula" else str(o["atividade"]["categoria"])
			var cor: Color = CORES_CATEGORIA[cat]
			var r: Rect2 = Rect2(x0 + 2, o["inicio"] * h + 1, w - 4, blocos * h - 3)
			draw_rect(r, cor)
			draw_rect(Rect2(r.position, Vector2(4, r.size.y)), cor.lightened(0.4))
			var tam: int = 13 if blocos > 1 else 11
			draw_string(f, r.position + Vector2(10, minf(h * 0.82, r.size.y - 3)), nome, HORIZONTAL_ALIGNMENT_LEFT, w - 20, tam, Color.WHITE)
			if o["tipo"] == "aula":
				draw_string(f, r.position + Vector2(w - 70, h * 0.82), "fixa", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.7))
		# prévia ao arrastar
		if _hover_bloco >= 0 and _hover_id != "":
			var a: Dictionary = Jogo.atividade(_hover_id)
			var ok: bool = Jogo.cabe(_hover_id, _hover_bloco)
			var r2: Rect2 = Rect2(x0 + 2, _hover_bloco * h, w - 4, int(a["blocos"]) * h)
			draw_rect(r2, Color(0.5, 1, 0.7, 0.25) if ok else Color(1, 0.3, 0.3, 0.25))
			draw_rect(r2, Color(0.5, 1, 0.7) if ok else Color(1, 0.4, 0.4), false, 2.0)
		# linha do "agora" enquanto o dia passa
		if agora >= 0:
			var y2: float = (agora + 0.5) * h
			draw_line(Vector2(x0 - 6, y2), Vector2(size.x, y2), Color("#f0a15c"), 2.0)
			draw_circle(Vector2(x0 - 6, y2), 4, Color("#f0a15c"))
