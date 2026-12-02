extends CanvasLayer
## Autoload "Acessibilidade" (GDD, seção 6): tamanho da fonte, modo para daltonismo
## e opção de desligar efeitos de tela. Os valores ficam em user://ajustes.cfg.
##
##   Acessibilidade.escala_fonte   # 0,8 a 1,3 (todos os textos do jogo)
##   Acessibilidade.modo_cor       # 0 normal · 1 protanopia · 2 deuteranopia · 3 tritanopia
##   Acessibilidade.efeitos_tela   # false = sem vinheta da crise e sem partículas de chuva

const ARQUIVO: String = "user://ajustes.cfg"
const MODOS_COR: Array[String] = ["Normal", "Protanopia", "Deuteranopia", "Tritanopia"]
const ESCALA_MIN: float = 0.8
const ESCALA_MAX: float = 1.3
const CHAVES_RICH: Array[StringName] = [&"normal_font_size", &"bold_font_size", &"italics_font_size", &"bold_italics_font_size", &"mono_font_size"]

var escala_fonte: float = 1.0
var modo_cor: int = 0
var efeitos_tela: bool = true

var _filtro: ColorRect


func _ready() -> void:
	layer = 128                      # por cima de tudo, inclusive popups
	process_mode = Node.PROCESS_MODE_ALWAYS
	_filtro = ColorRect.new()
	_filtro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://daltonismo.gdshader") as Shader
	_filtro.material = m
	_filtro.set_meta("sem_escala", true)
	add_child(_filtro)
	carregar()
	get_tree().node_added.connect(_no_adicionado)


# ------------------------------------------------------------------ mudar ajustes

func definir_escala(valor: float) -> void:
	escala_fonte = clampf(valor, ESCALA_MIN, ESCALA_MAX)
	_reaplicar(get_tree().root)


func definir_modo_cor(m: int) -> void:
	modo_cor = clampi(m, 0, MODOS_COR.size() - 1)
	_filtro.visible = modo_cor != 0
	(_filtro.material as ShaderMaterial).set_shader_parameter("modo", modo_cor)


func definir_efeitos(ligados: bool) -> void:
	efeitos_tela = ligados


func salvar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(ARQUIVO)                # mantém os volumes que o Som salvou
	cfg.set_value("acessibilidade", "escala_fonte", escala_fonte)
	cfg.set_value("acessibilidade", "modo_cor", modo_cor)
	cfg.set_value("acessibilidade", "efeitos_tela", efeitos_tela)
	cfg.save(ARQUIVO)


func carregar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(ARQUIVO) == OK:
		escala_fonte = float(cfg.get_value("acessibilidade", "escala_fonte", 1.0))
		modo_cor = int(cfg.get_value("acessibilidade", "modo_cor", 0))
		efeitos_tela = bool(cfg.get_value("acessibilidade", "efeitos_tela", true))
	definir_modo_cor(modo_cor)


# ------------------------------------------------------------------ fonte

func _no_adicionado(n: Node) -> void:
	if n is Control and _tem_texto(n):
		_aplicar_fonte.call_deferred(n)


func _tem_texto(n: Node) -> bool:
	return n is Label or n is Button or n is LineEdit or n is RichTextLabel or n is TextEdit


## Guarda o tamanho original do texto (meta "fs_base") e aplica a escala por cima dele.
## Telas muito cheias (agenda, HUD, resumo do dia) marcam "sem_escala" e ficam no tamanho normal.
func _aplicar_fonte(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree() or _isento(n):
		return
	var c: Control = n as Control
	var chaves: Array[StringName] = [&"font_size"]
	if n is RichTextLabel:
		chaves = CHAVES_RICH
	if not c.has_meta("fs_base"):
		var base: Dictionary = {}
		for k: StringName in chaves:
			base[k] = c.get_theme_font_size(k)
		c.set_meta("fs_base", base)
	var bases: Dictionary = c.get_meta("fs_base")
	for k: StringName in chaves:
		if is_equal_approx(escala_fonte, 1.0) and not c.has_theme_font_size_override(k):
			continue
		c.add_theme_font_size_override(k, maxi(8, int(round(int(bases[k]) * escala_fonte))))


func _isento(n: Node) -> bool:
	var a: Node = n
	while a != null:
		if a.has_meta("com_escala"):     # um popup dentro de uma tela isenta volta a crescer
			return false
		if a.has_meta("sem_escala"):
			return true
		a = a.get_parent()
	return false


func _reaplicar(n: Node) -> void:
	if n is Control and _tem_texto(n):
		_aplicar_fonte(n)
	for f: Node in n.get_children():
		_reaplicar(f)
