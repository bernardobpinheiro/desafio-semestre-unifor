extends Node
## Autoload "Som": efeitos, música e som de ambiente do jogo.
##
##   Som.efeito("notificacao")          # toca um efeito de assets/audio/sfx/
##   Som.musica("tema_principal")       # troca a música com fade (assets/audio/musica/)
##   Som.ambiente("noite_grilos")       # troca o ambiente com fade (assets/audio/ambiente/)
##   Som.parar_musica() / Som.parar_ambiente()
##   Som.definir_volume("Musica", 0.8)  # 0.0 a 1.0 (buses: Musica, Efeitos, Ambiente)
##
## Automático: todo botão do jogo toca "ui_clique" ao ser clicado e "ui_hover" ao
## passar o mouse, e a caixa de diálogo toca "dialogo_avancar" ao passar a fala.
## Para um botão ficar mudo: botao.set_meta("sem_som", true) antes de adicioná-lo.

const PASTA_SFX: String = "res://assets/audio/sfx/"
const PASTA_MUSICA: String = "res://assets/audio/musica/"
const PASTA_AMBIENTE: String = "res://assets/audio/ambiente/"
const BUSES: Array[String] = ["Musica", "Efeitos", "Ambiente"]
const ARQUIVO_AJUSTES: String = "user://ajustes.cfg"
const SILENCIO_DB: float = -40.0

var volumes: Dictionary = {"Musica": 0.7, "Efeitos": 0.9, "Ambiente": 0.6}

var _efeitos: Array[AudioStreamPlayer] = []
var _musica: Array[AudioStreamPlayer] = []
var _ambiente: Array[AudioStreamPlayer] = []
var _musica_ativa: int = 0
var _ambiente_ativo: int = 0
var _musica_atual: String = ""
var _ambiente_atual: String = ""
var _cache: Dictionary = {}
var _humor: int = 0
var _humor_db: float = 0.0
var _passa_baixa: AudioEffectLowPassFilter
var _coracao: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # toca mesmo com o jogo pausado
	_criar_buses()
	carregar_ajustes()
	for i: int in range(8):
		_efeitos.append(_novo_player("Efeitos"))
	for i: int in range(2):
		_musica.append(_novo_player("Musica"))
		_ambiente.append(_novo_player("Ambiente"))
	_coracao = _novo_player("Efeitos")
	_coracao.finished.connect(_repetir_coracao)
	_passa_baixa = AudioEffectLowPassFilter.new()
	_passa_baixa.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Musica"), _passa_baixa)
	get_tree().node_added.connect(_no_adicionado)


# ------------------------------------------------------------------ música que segue o humor

## Trilha adaptativa (GDD seção 5): o humor da Cadeia de Markov muda a música do dia.
##   0 Bem            -> música normal
##   1 Cansado        -> um pouco mais lenta e grave
##   2 Ansioso        -> mais rápida
##   3 Sobrecarregado -> graves abafados (filtro passa-baixa)
##   4 Crise          -> quase silêncio, só o batimento do coração
## O Balanço e a Semana de Provas têm faixa própria, então o humor só vale no tema do dia.
func humor(estado: int) -> void:
	_humor = estado
	_aplicar_humor()


func _repetir_coracao() -> void:
	if _humor == 4 and _musica_atual == "tema_principal":
		_coracao.play()


func _aplicar_humor() -> void:
	var e: int = _humor if _musica_atual == "tema_principal" else 0
	var tom: float = [1.0, 0.94, 1.07, 0.98, 0.9][e]
	var corte: float = [20000.0, 6000.0, 20000.0, 900.0, 450.0][e]
	var tw: Tween = create_tween().set_parallel(true)
	for p: AudioStreamPlayer in _musica:
		tw.tween_property(p, "pitch_scale", tom, 1.5)
	tw.tween_property(_passa_baixa, "cutoff_hz", corte, 1.5)
	_humor_db = -16.0 if e == 4 else 0.0
	definir_volume("Musica", float(volumes["Musica"]))
	if e == 4 and not _coracao.playing:
		_coracao.stream = _carregar(PASTA_SFX + "batimento.wav", false)
		_coracao.volume_db = -3.0
		_coracao.play()
	elif e != 4:
		_coracao.stop()


# ------------------------------------------------------------------ efeitos

func efeito(nome: String, volume_db: float = 0.0, variar_tom: bool = false) -> void:
	var stream: AudioStream = _carregar(PASTA_SFX + nome + ".wav", false)
	if stream == null:
		return
	var p: AudioStreamPlayer = _efeitos[0]
	for e: AudioStreamPlayer in _efeitos:
		if not e.playing:
			p = e
			break
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.94, 1.06) if variar_tom else 1.0
	p.play()


# ------------------------------------------------------------------ música e ambiente

func musica(nome: String, fade: float = 1.5) -> void:
	if nome == _musica_atual:
		return
	_musica_atual = nome
	_musica_ativa = _trocar(_musica, _musica_ativa, PASTA_MUSICA + nome + ".ogg", fade)
	_aplicar_humor()


func parar_musica(fade: float = 1.5) -> void:
	_musica_atual = ""
	_desligar(_musica[_musica_ativa], fade)
	_aplicar_humor()


func ambiente(nome: String, fade: float = 2.0) -> void:
	if nome == _ambiente_atual:
		return
	_ambiente_atual = nome
	_ambiente_ativo = _trocar(_ambiente, _ambiente_ativo, PASTA_AMBIENTE + nome + ".ogg", fade)


func parar_ambiente(fade: float = 2.0) -> void:
	_ambiente_atual = ""
	_desligar(_ambiente[_ambiente_ativo], fade)


func _trocar(par: Array[AudioStreamPlayer], ativo: int, caminho: String, fade: float) -> int:
	var stream: AudioStream = _carregar(caminho, true)
	if stream == null:
		return ativo
	var velho: AudioStreamPlayer = par[ativo]
	var novo_i: int = 1 - ativo
	var novo: AudioStreamPlayer = par[novo_i]
	_desligar(velho, fade)
	novo.stream = stream
	novo.volume_db = SILENCIO_DB
	novo.play()
	var tw: Tween = create_tween()
	tw.tween_property(novo, "volume_db", 0.0, maxf(fade, 0.01))
	return novo_i


func _desligar(p: AudioStreamPlayer, fade: float) -> void:
	if not p.playing:
		return
	var tw: Tween = create_tween()
	tw.tween_property(p, "volume_db", SILENCIO_DB, maxf(fade, 0.01))
	tw.tween_callback(p.stop)


# ------------------------------------------------------------------ volume e ajustes

func definir_volume(bus: String, valor: float) -> void:
	valor = clampf(valor, 0.0, 1.0)
	volumes[bus] = valor
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var extra: float = _humor_db if bus == "Musica" else 0.0
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(valor, 0.0001)) + extra)
	AudioServer.set_bus_mute(i, valor <= 0.001)


func salvar_ajustes() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(ARQUIVO_AJUSTES)        # mantém os ajustes de acessibilidade
	for bus: String in BUSES:
		cfg.set_value("volume", bus, volumes[bus])
	cfg.save(ARQUIVO_AJUSTES)


func carregar_ajustes() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(ARQUIVO_AJUSTES) == OK:
		for bus: String in BUSES:
			volumes[bus] = float(cfg.get_value("volume", bus, volumes[bus]))
	for bus: String in BUSES:
		definir_volume(bus, float(volumes[bus]))


# ------------------------------------------------------------------ interno

func _criar_buses() -> void:
	for nome: String in BUSES:
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, &"Master")


func _novo_player(bus: String) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _carregar(caminho: String, em_loop: bool) -> AudioStream:
	if _cache.has(caminho):
		return _cache[caminho] as AudioStream
	if not ResourceLoader.exists(caminho):
		push_warning("Som não encontrado: " + caminho)
		return null
	var stream: AudioStream = load(caminho) as AudioStream
	var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
	if ogg != null and em_loop:
		ogg.loop = true
	_cache[caminho] = stream
	return stream


func _no_adicionado(n: Node) -> void:
	if n is BaseButton and not n.has_meta("sem_som") and not n.has_meta("com_som"):
		var b: BaseButton = n as BaseButton
		b.set_meta("com_som", true)     # um botão que muda de lugar (reparent) não liga o som duas vezes
		b.pressed.connect(efeito.bind("ui_clique"))
		b.mouse_entered.connect(efeito.bind("ui_hover", -8.0))
	elif n is DialogueBox:
		(n as DialogueBox).line_finished.connect(efeito.bind("dialogo_avancar", -4.0))
