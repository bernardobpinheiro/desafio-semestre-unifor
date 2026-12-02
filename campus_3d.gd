class_name Campus3D
extends Node3D
## Campus 3D low-poly, gerado por código a partir de data/campus.json (como no documento de Entregáveis):
## prédios em blocos de cor, passarelas cobertas, caminhos no sol, bebedouros, praça com chafariz,
## árvores, postes, rua com parada de ônibus. Câmera isométrica ortográfica.
##
## Controles: roda do mouse = zoom · Q/E = girar · WASD/setas = mover · F = voltar ao personagem
##            V = visão aérea
##
## Uso (agenda.gd e abertura.gd):
##   campus.colocar_personagem("parada")
##   await campus.andar(rota["caminho"], 2.0)      # anda pela rota do Dijkstra, com setas no chão
##   campus.definir_hora(bloco, chovendo)          # sol, entardecer, noite e chuva
##   campus.texto_flutuante("+30 Hidratação", cor) # texto que sobe em cima do personagem
##   await campus.chegar_onibus()                  # ônibus chega na parada e o personagem desce
##   campus.escala_tempo = 0.0                     # pausa a caminhada (pausa / celular aberto)

signal chegou

const ESCALA: float = 0.12                  # 1 pixel do mapa 2D (800 x 460) = 0,12 m
const CENTRO: Vector2 = Vector2(400, 230)
const CAMERA_NORMAL: Vector3 = Vector3(0, 30, 27)
const CAMERA_AEREA: Vector3 = Vector3(0, 80, 2)

## Prédios: deslocamento da porta até o centro do prédio (m), tamanho (m) e cores.
## Estilos como no Storyboard (#06, #10, #19): bloco azul alto, laboratório verde-água,
## biblioteca lilás com colunas, cantina branca com toldo listrado, NAMI casinha rosa
## e a área de convivência com quiosque e mesas de guarda-sol.
const PREDIOS: Dictionary = {
	"bloco_aulas": {"desloc": Vector2(0, -6), "tam": Vector3(13, 11, 7), "cor": "#5b8fd9", "teto": "#e8eef5", "estilo": "torre"},
	"laboratorio": {"desloc": Vector2(6, 0), "tam": Vector3(8, 6, 10), "cor": "#36a89a", "teto": "#e8eef5", "estilo": "torre"},
	"biblioteca": {"desloc": Vector2(0, 6), "tam": Vector3(12, 6.5, 7), "cor": "#a596dc", "teto": "#6f5fb8", "estilo": "colunas"},
	"cantina": {"desloc": Vector2(-4, -4), "tam": Vector3(9, 4, 7), "cor": "#f6f3ec", "teto": "#e0644f", "estilo": "toldo"},
	"convivencia": {"desloc": Vector2(0, -5), "tam": Vector3(8, 3.6, 5), "cor": "#c58b52", "teto": "#8a5a32", "estilo": "quiosque"},
	"nami": {"desloc": Vector2(-6, 0), "tam": Vector3(7, 4, 7), "cor": "#f6b7c8", "teto": "#d9667f", "estilo": "casa"},
}

var escala_tempo: float = 1.0
var seguindo: bool = true
var personagem: Node3D

var _locais: Dictionary = {}               # id -> {"pos": Vector3, "nome": String, ...}
var _caminhos: Array = []
var _pivo: Node3D
var _giro: Node3D
var _camera: Camera3D
var _sol: DirectionalLight3D
var _ambiente: Environment
var _chuva: CPUParticles3D
var _onibus: Node3D
var _lampadas: Array[StandardMaterial3D] = []
var _janelas: StandardMaterial3D
var _setas: Array[Node3D] = []
var _mats: Dictionary = {}

var _rota: Array[Vector3] = []
var _rota_dist: float = 0.0
var _rota_total: float = 0.0
var _velocidade_rota: float = 1.0
var _fase: float = 0.0
var _zoom: float = 30.0
var _zoom_alvo: float = 30.0
var _giro_alvo: float = 45.0
var _aerea: bool = false
var _animando: bool = false             # câmera sendo animada por tween (abertura)
var _alvo_ceu: Color = Color("#a8dcff")
var _alvo_luz: Color = Color.WHITE
var _alvo_energia: float = 1.1
var _alvo_ambiente: float = 0.7
var _alvo_lampada: float = 0.0


func _ready() -> void:
	_ler_campus()
	_montar_luz_e_camera()
	_montar_chao_e_rua()
	_montar_caminhos()
	_montar_predios()
	_montar_praca_e_bebedouros()
	_montar_arvores()
	_montar_chuva()
	_onibus = _montar_onibus()
	_onibus.visible = false
	personagem = Boneco3D.new()
	add_child(personagem)
	personagem.visible = false
	colocar_personagem("parada")
	definir_hora(0, false, true)


# ================================================================ API

func posicao(id: String) -> Vector3:
	return _locais[id]["pos"] if _locais.has(id) else Vector3.ZERO


func colocar_personagem(id: String) -> void:
	personagem.position = posicao(id)
	_pivo.position = personagem.position


## Anda pela lista de ids da rota (do Dijkstra) em `duracao` segundos (na velocidade 1x).
func andar(caminho: Array, duracao: float) -> void:
	_limpar_setas()
	_rota.clear()
	for id: Variant in caminho:
		_rota.append(posicao(str(id)))
	if _rota.size() < 2:
		return
	_rota_total = 0.0
	for i: int in range(1, _rota.size()):
		_rota_total += _rota[i - 1].distance_to(_rota[i])
	_rota_dist = 0.0
	_velocidade_rota = _rota_total / maxf(duracao, 0.05)
	personagem.visible = true
	personagem.position = _rota[0]
	seguindo = true
	_desenhar_setas()
	(personagem as Boneco3D).andando = true
	await chegou


## Só desenha as setas da rota no chão por alguns segundos (app Mapa), sem andar.
func mostrar_rota(caminho: Array) -> void:
	if not _rota.is_empty():
		return
	_limpar_setas()
	_rota.clear()
	for id: Variant in caminho:
		_rota.append(posicao(str(id)))
	if _rota.size() < 2:
		_rota.clear()
		return
	_rota_total = 0.0
	for i: int in range(1, _rota.size()):
		_rota_total += _rota[i - 1].distance_to(_rota[i])
	_desenhar_setas()
	_rota.clear()
	seguindo = false
	_pivo.position = (posicao(str(caminho[0])) + posicao(str(caminho[caminho.size() - 1]))) / 2.0
	var setas: Array[Node3D] = _setas.duplicate()
	await get_tree().create_timer(5.0).timeout
	for s: Node3D in setas:
		if is_instance_valid(s):
			s.queue_free()
	seguindo = true


## Campus vivo (capítulo 3, quadro #43): colegas pelo campus, alguns com balão de fala.
func ativar_campus_vivo() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = Jogo.dia
	var falas: Array = [
		["bia", "praca", Vector3(-2.5, 0, 1.5), {"cor_roupa": "#f4a6a0", "pele": "#7a4a2a", "tratamento": "ela", "cabelo_cor": "#1b120c"}, "Alex! Aqui!"],
		["tiago", "biblioteca", Vector3(-2.0, 0, -1.5), {"cor_roupa": "#2b2f3a", "pele": "#d9a77c", "cabelo_cor": "#6b4a2b"}, "Virei a noite de novo. Tô de boa."],
	]
	for f: Array in falas:
		var b: Boneco3D = Boneco3D.new()
		b.colega = f[3]
		add_child(b)
		b.position = posicao(f[1]) + f[2]
		b.rotation.y = rng.randf() * TAU
		_placa(Jogo.texto(str(f[4])).replace("Alex", str(Jogo.variaveis.get("nome", "Alex"))), b.position + Vector3(0, 4.8, 0), 0.8, true)
	# alunos andando entre os prédios
	var ids: Array = _locais.keys().filter(func(i: String) -> bool: return not i.begins_with("passarela"))
	var cores: Array[String] = ["#8bc46a", "#f2a65a", "#a58fd6", "#4fc3f7", "#f08a8a", "#e8edf5"]
	for i: int in range(8):
		var a: Andarilho = Andarilho.new()
		a.colega = {"cor_roupa": cores[i % cores.size()], "pele": ["#f1c7a1", "#c98b5e", "#8a5a3a"][i % 3], "tratamento": "ela" if i % 2 == 0 else "ele"}
		a.campus = self
		a.lugares = ids
		add_child(a)
		a.position = posicao(ids[rng.randi() % ids.size()])
		a.andando = true


class Andarilho extends Boneco3D:
	var campus: Campus3D
	var lugares: Array = []
	var _alvo: Vector3 = Vector3.ZERO

	func _process(delta: float) -> void:
		super._process(delta)
		if _alvo == Vector3.ZERO or position.distance_to(_alvo) < 0.3:
			_alvo = campus.posicao(str(lugares[randi() % lugares.size()])) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		var dir: Vector3 = (_alvo - position).normalized()
		position += dir * delta * 3.0 * maxf(campus.escala_tempo, 0.0)
		ritmo = campus.escala_tempo
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 8.0))


## Termina a caminhada na hora (quando o jogador aperta Pular).
func terminar_caminhada() -> void:
	if not _rota.is_empty():
		_rota_dist = _rota_total


func texto_flutuante(texto: String, cor: Color) -> void:
	var l: Label3D = _rotulo(texto, 40, cor)
	l.position = personagem.position + Vector3(0, 3.2, 0)
	add_child(l)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 2.5, 1.8)
	tw.tween_property(l, "modulate:a", 0.0, 1.8).set_delay(0.8)
	tw.chain().tween_callback(l.queue_free)


## Ônibus chega pela rua, para na parada e o personagem desce. `rapido` encurta tudo.
func chegar_onibus(rapido: bool = false) -> void:
	var parada: Vector3 = posicao("parada")
	var z: float = parada.z + 4.5
	_onibus.visible = true
	_onibus.position = Vector3(parada.x - 60, 0, z)
	personagem.visible = false
	var t: float = 0.6 if rapido else 2.4
	var tw: Tween = create_tween()
	tw.tween_property(_onibus, "position:x", parada.x + 2.0, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	personagem.position = parada + Vector3(0, 0, 1.5)
	personagem.visible = true
	var tw2: Tween = create_tween()
	tw2.tween_property(personagem, "position", parada, 0.3 if rapido else 0.6)
	tw2.tween_interval(0.1 if rapido else 0.5)
	tw2.tween_property(_onibus, "position:x", parada.x + 80, 0.8 if rapido else 2.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_callback(func() -> void: _onibus.visible = false)
	await get_tree().create_timer(0.4 if rapido else 1.0).timeout


## Luz do dia: manhã, sol forte, entardecer (18h), noite (19h30) e chuva.
func definir_hora(bloco: int, chovendo: bool, imediato: bool = false) -> void:
	var dia: float = 1.0
	if bloco >= 22:
		dia = clampf(1.0 - (bloco - 22) / 4.0, 0.0, 1.0)
	var ceu_dia: Color = Color("#8e9aa8") if chovendo else Color("#a8dcff")
	var ceu_tarde: Color = Color("#6a6f86") if chovendo else Color("#f2a77c")
	var ceu_noite: Color = Color("#0d1330")
	_alvo_ceu = ceu_noite.lerp(ceu_tarde, clampf(dia * 2.0, 0.0, 1.0)).lerp(ceu_dia, clampf(dia * 2.0 - 1.0, 0.0, 1.0))
	_alvo_luz = Color("#7f8cff").lerp(Color("#ffc08a"), clampf(dia * 2.0, 0.0, 1.0)).lerp(Color("#fff6e8"), clampf(dia * 2.0 - 1.0, 0.0, 1.0))
	_alvo_energia = lerpf(0.15, 0.22 if chovendo else 0.34, dia)
	_alvo_ambiente = lerpf(0.22, 0.24, dia)
	_alvo_lampada = 1.0 - dia
	_chuva.emitting = chovendo and Acessibilidade.efeitos_tela
	# o sol anda no céu ao longo do dia
	_sol.rotation_degrees = Vector3(lerpf(-35.0, -70.0, sin(PI * clampf(bloco / 26.0, 0.0, 1.0))), 30.0 + bloco * 2.5, 0)
	if imediato:
		_aplicar_luz(1.0)


func alternar_visao_aerea() -> void:
	_aerea = not _aerea
	_zoom_alvo = 75.0 if _aerea else 30.0


## Câmera de abertura: começa no céu e desce até a parada.
func camera_do_ceu() -> void:
	_aerea = true
	_zoom = 110.0
	_zoom_alvo = 110.0
	_camera.position = CAMERA_AEREA
	_pivo.position = Vector3.ZERO


func descer_camera(ate: String, duracao: float) -> void:
	_aerea = false
	seguindo = false
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_zoom", 20.0, duracao)
	tw.tween_property(_camera, "position", CAMERA_NORMAL, duracao)
	tw.tween_property(_pivo, "position", posicao(ate), duracao)
	_zoom_alvo = 20.0
	_animando = true
	await tw.finished
	_animando = false
	seguindo = true


# ================================================================ quadro a quadro

func _process(delta: float) -> void:
	# caminhada
	if not _rota.is_empty():
		_rota_dist += _velocidade_rota * delta * escala_tempo
		var p: Vector3 = _ponto_na_rota(minf(_rota_dist, _rota_total))
		var dir: Vector3 = p - personagem.position
		if dir.length() > 0.001:
			personagem.rotation.y = lerp_angle(personagem.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 12.0))
		personagem.position = p
		(personagem as Boneco3D).ritmo = escala_tempo
		for s: Node3D in _setas:
			if s.get_meta("d", 0.0) < _rota_dist:
				s.visible = false
		if _rota_dist >= _rota_total:
			_rota.clear()
			(personagem as Boneco3D).andando = false
			_limpar_setas()
			chegou.emit()
	# câmera
	if seguindo and personagem.visible:
		_pivo.position = _pivo.position.lerp(personagem.position, minf(1.0, delta * 4.0))
	if not _animando:
		_zoom = lerpf(_zoom, _zoom_alvo, minf(1.0, delta * 6.0))
		var alvo_cam: Vector3 = CAMERA_AEREA if _aerea else CAMERA_NORMAL
		_camera.position = _camera.position.lerp(alvo_cam, minf(1.0, delta * 4.0))
	_camera.size = _zoom
	_camera.look_at(_pivo.global_position)
	_giro.rotation_degrees.y = lerpf(_giro.rotation_degrees.y, _giro_alvo, minf(1.0, delta * 8.0))
	var mover: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A): mover.x -= 1
	if Input.is_physical_key_pressed(KEY_D): mover.x += 1
	if Input.is_physical_key_pressed(KEY_W): mover.y -= 1
	if Input.is_physical_key_pressed(KEY_S): mover.y += 1
	if mover != Vector2.ZERO and get_viewport().gui_get_focus_owner() == null:
		seguindo = false
		var v: Vector3 = Vector3(mover.x, 0, mover.y).rotated(Vector3.UP, deg_to_rad(_giro.rotation_degrees.y))
		_pivo.position += v * delta * _zoom * 0.8
	_pivo.position.x = clampf(_pivo.position.x, -55, 55)
	_pivo.position.z = clampf(_pivo.position.z, -35, 35)
	_aplicar_luz(minf(1.0, delta * 1.5))
	_chuva.global_position = _pivo.global_position + Vector3(0, 22, 0)


func _unhandled_input(event: InputEvent) -> void:
	var m: InputEventMouseButton = event as InputEventMouseButton
	if m != null and m.pressed:
		if m.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_alvo = clampf(_zoom_alvo - 3.0, 14.0, 90.0)
		elif m.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_alvo = clampf(_zoom_alvo + 3.0, 14.0, 90.0)
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and not k.echo:
		match k.keycode:
			KEY_Q: _giro_alvo -= 45.0
			KEY_E: _giro_alvo += 45.0
			KEY_F: seguindo = true
			KEY_V: alternar_visao_aerea()


func _aplicar_luz(t: float) -> void:
	_ambiente.background_color = _ambiente.background_color.lerp(_alvo_ceu, t)
	_ambiente.ambient_light_color = _ambiente.background_color.lerp(Color("#c9d6ff"), 0.6)
	_ambiente.ambient_light_energy = lerpf(_ambiente.ambient_light_energy, _alvo_ambiente, t)
	_sol.light_color = _sol.light_color.lerp(_alvo_luz, t)
	_sol.light_energy = lerpf(_sol.light_energy, _alvo_energia, t)
	for mat: StandardMaterial3D in _lampadas:
		mat.emission_energy_multiplier = lerpf(mat.emission_energy_multiplier, _alvo_lampada * 3.0, t)
	_janelas.emission_energy_multiplier = lerpf(_janelas.emission_energy_multiplier, _alvo_lampada * 1.6, t)


func _ponto_na_rota(d: float) -> Vector3:
	var resto: float = d
	for i: int in range(1, _rota.size()):
		var seg: float = _rota[i - 1].distance_to(_rota[i])
		if resto <= seg:
			return _rota[i - 1].lerp(_rota[i], resto / maxf(seg, 0.001))
		resto -= seg
	return _rota[_rota.size() - 1]


func _desenhar_setas() -> void:
	var d: float = 1.2
	var mat: StandardMaterial3D = _mat("#ff8a3d")
	while d < _rota_total - 0.5:
		var p: Vector3 = _ponto_na_rota(d)
		var q: Vector3 = _ponto_na_rota(d + 0.3)
		var seta: MeshInstance3D = MeshInstance3D.new()
		var pm: PrismMesh = PrismMesh.new()
		pm.size = Vector3(0.7, 0.8, 0.08)
		seta.mesh = pm
		seta.material_override = mat
		seta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(seta)
		seta.position = p + Vector3(0, 0.12, 0)
		seta.rotation = Vector3(-PI / 2.0, atan2(q.x - p.x, q.z - p.z) + PI, 0)
		seta.set_meta("d", d)
		_setas.append(seta)
		d += 1.6


func _limpar_setas() -> void:
	for s: Node3D in _setas:
		s.queue_free()
	_setas.clear()


# ================================================================ montagem do campus

func _ler_campus() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campus.json"))
	for l: Dictionary in dados["locais"]:
		var p: Vector2 = (Vector2(float(l["x"]), float(l["y"])) - CENTRO) * ESCALA
		var info: Dictionary = l.duplicate()
		info["pos"] = Vector3(p.x, 0, p.y)
		_locais[str(l["id"])] = info
	_caminhos = dados["caminhos"]


func _montar_luz_e_camera() -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color("#a8dcff")
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color("#d8ecff")
	_ambiente.ambient_light_energy = 0.42
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_ACES
	_ambiente.tonemap_exposure = 1.0
	we.environment = _ambiente
	add_child(we)
	_sol = DirectionalLight3D.new()
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 120.0
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sol.light_energy = 0.8
	_sol.shadow_opacity = 0.7
	_sol.rotation_degrees = Vector3(-55, 35, 0)
	add_child(_sol)
	_pivo = Node3D.new()
	add_child(_pivo)
	_giro = Node3D.new()
	_giro.rotation_degrees.y = 45.0
	_pivo.add_child(_giro)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _zoom
	_camera.near = 0.5
	_camera.far = 300.0
	_camera.position = CAMERA_NORMAL
	_giro.add_child(_camera)
	_camera.current = true


func _montar_chao_e_rua() -> void:
	_caixa(Vector3(320, 0.2, 240), Vector3(0, -0.1, 0), "#8cc865")
	var z: float = posicao("parada").z + 4.5
	_caixa(Vector3(320, 0.06, 7), Vector3(0, 0.02, z), "#6b7280")
	_caixa(Vector3(320, 0.08, 0.6), Vector3(0, 0.03, z - 3.8), "#d9dde3")
	for i: int in range(-34, 35):
		_caixa(Vector3(2.2, 0.08, 0.25), Vector3(i * 4.5, 0.05, z), "#f4f4f4")
	# abrigo da parada de ônibus
	var p: Vector3 = posicao("parada")
	for dx: float in [-1.6, 1.6]:
		_caixa(Vector3(0.18, 2.6, 0.18), p + Vector3(dx, 1.3, 1.2), "#4b5563")
	_caixa(Vector3(4.2, 0.18, 1.8), p + Vector3(0, 2.65, 1.0), "#2f6fb0")
	_caixa(Vector3(3.2, 0.3, 0.5), p + Vector3(0, 0.6, 1.4), "#9ca3af")
	_caixa(Vector3(0.12, 2.8, 0.12), p + Vector3(-2.6, 1.4, 1.6), "#4b5563")
	_caixa(Vector3(0.9, 0.6, 0.08), p + Vector3(-2.6, 2.7, 1.6), "#2a9d8f")
	_placa("Entrada / Parada de Ônibus", p + Vector3(-3.5, 4.8, 1.0), 0.8)
	# portão da entrada
	var e: Vector3 = posicao("entrada")
	for dx: float in [-2.4, 2.4]:
		_caixa(Vector3(0.6, 3.2, 0.6), e + Vector3(dx, 1.6, 0), "#e5e7eb")
	_caixa(Vector3(5.6, 0.6, 0.7), e + Vector3(0, 3.4, 0), "#1d4f91")
	_placa("UNIFOR", e + Vector3(0, 4.6, 0), 0.8)


func _montar_caminhos() -> void:
	for c: Dictionary in _caminhos:
		var a: Vector3 = posicao(str(c["de"]))
		var b: Vector3 = posicao(str(c["para"]))
		var meio: Vector3 = (a + b) / 2.0
		var comp: float = a.distance_to(b)
		var ang: float = atan2(b.x - a.x, b.z - a.z)
		var coberto: bool = bool(c["coberto"])
		var borda: MeshInstance3D = _caixa(Vector3(2.4, 0.05, comp + 1.2), meio + Vector3(0, 0.025, 0), "#fbfaf5")
		borda.rotation.y = ang
		var chao: MeshInstance3D = _caixa(Vector3(1.9, 0.07, comp + 1.0), meio + Vector3(0, 0.04, 0), "#dfe8f2" if coberto else "#e8d6ad")
		chao.rotation.y = ang
		if coberto:
			# passarela coberta: telhado translúcido em postes
			var teto: MeshInstance3D = _caixa(Vector3(2.8, 0.12, comp), meio + Vector3(0, 3.0, 0), "#e6f3ff", 0.55)
			teto.rotation.y = ang
			var n: int = maxi(1, int(comp / 4.0))
			for i: int in range(n + 1):
				var p: Vector3 = a.lerp(b, float(i) / n)
				for lado: float in [-1.15, 1.15]:
					var off: Vector3 = Vector3(lado, 0, 0).rotated(Vector3.UP, ang)
					_caixa(Vector3(0.12, 3.0, 0.12), p + off + Vector3(0, 1.5, 0), "#cfd8e3")
		elif comp > 5.0:
			# poste no meio dos caminhos no sol (acende à noite)
			var off2: Vector3 = Vector3(1.3, 0, 0).rotated(Vector3.UP, ang)
			_poste(meio + off2)


func _poste(p: Vector3) -> void:
	_caixa(Vector3(0.14, 3.2, 0.14), p + Vector3(0, 1.6, 0), "#4b5563")
	var mat: StandardMaterial3D = _mat("#fff3c4").duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color("#ffd27a")
	mat.emission_energy_multiplier = 0.0
	_lampadas.append(mat)
	var bulbo: MeshInstance3D = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = 0.28
	s.height = 0.56
	s.radial_segments = 8
	s.rings = 4
	bulbo.mesh = s
	bulbo.material_override = mat
	bulbo.position = p + Vector3(0, 3.3, 0)
	add_child(bulbo)


func _montar_predios() -> void:
	_janelas = _mat("#bfe3ff").duplicate() as StandardMaterial3D
	_janelas.emission_enabled = true
	_janelas.emission = Color("#ffe39a")
	_janelas.emission_energy_multiplier = 0.0
	for id: String in PREDIOS:
		var d: Dictionary = PREDIOS[id]
		var porta: Vector3 = posicao(id)
		var t: Vector3 = d["tam"]
		var desl: Vector2 = d["desloc"]
		var c: Vector3 = porta + Vector3(desl.x, 0, desl.y)
		match str(d["estilo"]):
			"torre":
				_torre(c, t, d)
			"colunas":
				_biblioteca(c, t, d, porta)
			"toldo":
				_cantina(c, t, d, porta)
			"quiosque":
				_quiosque(c, t, d)
			"casa":
				_casa(c, t, d)
		if str(d["estilo"]) != "quiosque":
			var dir: Vector3 = porta - c
			dir.y = 0
			var n: Vector3 = dir.normalized()
			var na_frente: Vector3 = c + n * (absf(n.x) * t.x / 2.0 + absf(n.z) * t.z / 2.0)
			var porta_m: MeshInstance3D = _caixa(Vector3(1.6, 2.2, 0.15), na_frente + Vector3(0, 1.1, 0), "#3b2f2f")
			porta_m.rotation.y = atan2(dir.x, dir.z)
			var degrau: MeshInstance3D = _caixa(Vector3(2.4, 0.15, 0.8), na_frente + n * 0.4 + Vector3(0, 0.08, 0), "#e5e7eb")
			degrau.rotation.y = atan2(dir.x, dir.z)
		_placa(str(_locais[id]["nome"]), c + Vector3(0, t.y + 2.6, 0))


## Grade de janelas numa fachada (lado = direção da normal: x ou z).
func _janelas_fachada(c: Vector3, t: Vector3, andares: int, por_andar: int, no_x: bool, lado: float, base: float = 1.4) -> void:
	var largura: float = t.z if no_x else t.x
	for a: int in range(andares):
		var y: float = base + a * ((t.y - 1.0) / andares)
		for k: int in range(por_andar):
			var u: float = -largura / 2.0 + (k + 0.5) * largura / por_andar
			var pos: Vector3 = c + (Vector3(lado * (t.x / 2.0 + 0.03), y, u) if no_x else Vector3(u, y, lado * (t.z / 2.0 + 0.03)))
			var j: MeshInstance3D = _caixa(Vector3(0.06, 1.0, largura / por_andar * 0.62) if no_x else Vector3(largura / por_andar * 0.62, 1.0, 0.06), pos, "#bfe3ff")
			j.material_override = _janelas


func _torre(c: Vector3, t: Vector3, d: Dictionary) -> void:
	_caixa(t, c + Vector3(0, t.y / 2.0, 0), d["cor"])
	var andares: int = maxi(2, int(t.y / 2.6))
	# faixas brancas entre os andares (como no quadro #10)
	for a: int in range(1, andares + 1):
		_caixa(Vector3(t.x + 0.2, 0.18, t.z + 0.2), c + Vector3(0, a * (t.y / andares), 0), "#f2f5fa")
	for lado: float in [-1.0, 1.0]:
		_janelas_fachada(c, t, andares, int(t.x / 1.6), false, lado)
		_janelas_fachada(c, t, andares, int(t.z / 1.6), true, lado)
	_caixa(Vector3(t.x + 0.5, 0.35, t.z + 0.5), c + Vector3(0, t.y + 0.18, 0), d["teto"])
	# máquinas de ar-condicionado no telhado
	_caixa(Vector3(1.6, 0.9, 1.2), c + Vector3(-t.x * 0.25, t.y + 0.8, -t.z * 0.15), "#c9d1db")
	_caixa(Vector3(1.2, 0.7, 1.0), c + Vector3(t.x * 0.2, t.y + 0.7, t.z * 0.1), "#c9d1db")


func _biblioteca(c: Vector3, t: Vector3, d: Dictionary, porta: Vector3) -> void:
	_caixa(t, c + Vector3(0, t.y / 2.0, 0), d["cor"])
	_caixa(Vector3(t.x + 0.8, 0.6, t.z + 0.8), c + Vector3(0, t.y + 0.3, 0), d["teto"])
	_caixa(Vector3(t.x + 0.4, 0.3, t.z + 0.4), c + Vector3(0, 0.15, 0), "#e9e4f5")
	# colunata na frente (lado da porta)
	var lado: float = signf(porta.z - c.z)
	for k: int in range(7):
		var x: float = -t.x / 2.0 + 0.8 + k * (t.x - 1.6) / 6.0
		_cilindro(0.28, t.y - 0.6, c + Vector3(x, (t.y - 0.6) / 2.0 + 0.3, lado * (t.z / 2.0 + 0.7)), "#f8f6fc")
	_caixa(Vector3(t.x + 0.6, 0.5, 1.8), c + Vector3(0, t.y - 0.05, lado * (t.z / 2.0 + 0.6)), "#efeaf8")
	_janelas_fachada(c, t, 2, 6, false, -lado)
	for l2: float in [-1.0, 1.0]:
		_janelas_fachada(c, t, 2, 3, true, l2)


func _cantina(c: Vector3, t: Vector3, d: Dictionary, porta: Vector3) -> void:
	_caixa(t, c + Vector3(0, t.y / 2.0, 0), d["cor"])
	# telhado de duas águas vermelho
	var teto: MeshInstance3D = MeshInstance3D.new()
	var pm: PrismMesh = PrismMesh.new()
	pm.size = Vector3(t.x + 0.8, 1.8, t.z + 0.8)
	teto.mesh = pm
	teto.material_override = _mat(d["teto"])
	teto.position = c + Vector3(0, t.y + 0.9, 0)
	add_child(teto)
	# toldo listrado vermelho e branco virado para a porta
	var n: Vector3 = Vector3(porta.x - c.x, 0, porta.z - c.z).normalized()
	var frente_z: bool = absf(n.z) >= absf(n.x)
	var faixas: int = 9
	for k: int in range(faixas):
		var u: float = -(t.x if frente_z else t.z) / 2.0 + (k + 0.5) * (t.x if frente_z else t.z) / faixas
		var pos: Vector3 = c + (Vector3(u, t.y - 0.8, signf(n.z) * (t.z / 2.0 + 0.9)) if frente_z else Vector3(signf(n.x) * (t.x / 2.0 + 0.9), t.y - 0.8, u))
		var f: MeshInstance3D = _caixa(Vector3((t.x if frente_z else 0.1) / faixas * 0.98 if frente_z else 1.8, 0.12, 1.8 if frente_z else (t.z / faixas * 0.98)), pos, "#e0644f" if k % 2 == 0 else "#ffffff")
		f.rotation = Vector3(-0.35 * signf(n.z), 0, 0) if frente_z else Vector3(0, 0, 0.35 * signf(n.x))
	for k2: int in range(2):
		_janelas_fachada(c, t, 1, 4, false, float(k2 * 2 - 1))
	# mesas com guarda-sol na frente
	for k3: int in range(3):
		var mpos: Vector3 = porta + Vector3(-3.0 + k3 * 3.0, 0, 0) + n * 2.5
		_guarda_sol(mpos, "#e0644f" if k3 % 2 == 0 else "#f6c445")


func _quiosque(c: Vector3, t: Vector3, d: Dictionary) -> void:
	# pergolado de madeira com telhado e bancos (Área de Convivência)
	for x: float in [-t.x / 2.0, t.x / 2.0]:
		for z: float in [-t.z / 2.0, t.z / 2.0]:
			_caixa(Vector3(0.3, t.y, 0.3), c + Vector3(x, t.y / 2.0, z), d["cor"])
	var teto: MeshInstance3D = MeshInstance3D.new()
	var pm: PrismMesh = PrismMesh.new()
	pm.size = Vector3(t.x + 1.4, 1.5, t.z + 1.4)
	teto.mesh = pm
	teto.material_override = _mat(d["teto"])
	teto.position = c + Vector3(0, t.y + 0.75, 0)
	add_child(teto)
	_caixa(Vector3(t.x - 1.0, 0.9, 1.2), c + Vector3(0, 0.45, 0), "#e9d3b0")
	for z2: float in [-1.6, 1.6]:
		_caixa(Vector3(t.x - 1.5, 0.45, 0.5), c + Vector3(0, 0.25, z2), "#a8733f")
	for k: int in range(3):
		_guarda_sol(c + Vector3(-t.x / 2.0 - 2.5 + k * 3.0, 0, t.z / 2.0 + 3.0), ["#2a9d8f", "#f6c445", "#e0644f"][k])


func _casa(c: Vector3, t: Vector3, d: Dictionary) -> void:
	_caixa(t, c + Vector3(0, t.y / 2.0, 0), d["cor"])
	var teto: MeshInstance3D = MeshInstance3D.new()
	var pm: PrismMesh = PrismMesh.new()
	pm.size = Vector3(t.x + 0.8, 2.4, t.z + 0.8)
	teto.mesh = pm
	teto.material_override = _mat(d["teto"])
	teto.position = c + Vector3(0, t.y + 1.2, 0)
	add_child(teto)
	for l2: float in [-1.0, 1.0]:
		_janelas_fachada(c, t, 1, 2, false, l2)
		_janelas_fachada(c, t, 1, 2, true, l2)
	# floreiras
	for k: int in range(3):
		_caixa(Vector3(0.9, 0.5, 0.9), c + Vector3(t.x / 2.0 + 0.8, 0.25, -2.0 + k * 2.0), "#8a5a32")
		_cilindro(0.5, 0.5, c + Vector3(t.x / 2.0 + 0.8, 0.75, -2.0 + k * 2.0), "#f08a8a" if k % 2 == 0 else "#f6c445")


func _guarda_sol(p: Vector3, cor: String) -> void:
	_cilindro(0.6, 0.08, p + Vector3(0, 0.75, 0), "#f6f3ec")
	_cilindro(0.06, 2.4, p + Vector3(0, 1.2, 0), "#6b7280")
	var topo: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 1.4
	cm.height = 0.6
	cm.radial_segments = 8
	topo.mesh = cm
	topo.material_override = _mat(cor)
	topo.position = p + Vector3(0, 2.5, 0)
	add_child(topo)
	for a: float in [0.0, PI]:
		_caixa(Vector3(0.45, 0.45, 0.45), p + Vector3(cos(a) * 1.0, 0.22, sin(a) * 1.0), "#d9c3a0")


## Plaquinha de nome como no Storyboard: caixa azul-marinho com texto branco.
func _placa(texto: String, pos: Vector3, escala: float = 1.0, balao: bool = false) -> void:
	var vp: SubViewport = SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(texto.length() * 15 + 40, 52)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE if balao else Color(0.1, 0.13, 0.25, 0.92), 14 if balao else 10, 8))
	painel.size = Vector2(vp.size)
	vp.add_child(painel)
	var l: Label = Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color("#1c2340") if balao else Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	painel.add_child(l)
	var spr: Sprite3D = Sprite3D.new()
	spr.texture = vp.get_texture()
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.no_depth_test = true
	spr.pixel_size = 0.03 * escala
	spr.position = pos
	spr.render_priority = 10
	add_child(spr)


func _montar_praca_e_bebedouros() -> void:
	var p: Vector3 = posicao("praca")
	var disco: MeshInstance3D = MeshInstance3D.new()
	var cil: CylinderMesh = CylinderMesh.new()
	cil.top_radius = 6.0
	cil.bottom_radius = 6.0
	cil.height = 0.1
	cil.radial_segments = 24
	disco.mesh = cil
	disco.material_override = _mat("#efe3c6")
	disco.position = p + Vector3(0, 0.05, 0)
	add_child(disco)
	_cilindro(2.4, 0.6, p + Vector3(0, 0.3, 0), "#f3f4f6")
	_cilindro(2.0, 0.62, p + Vector3(0, 0.32, 0), "#4fb3e8")
	_cilindro(0.35, 1.8, p + Vector3(0, 0.9, 0), "#f3f4f6")
	_cilindro(0.9, 0.2, p + Vector3(0, 1.8, 0), "#4fb3e8")
	_placa("Praça central", p + Vector3(0, 3.6, 0), 0.85)
	for ang2: float in [0.8, 2.4, 3.9, 5.5]:
		var bp: Vector3 = p + Vector3(cos(ang2), 0, sin(ang2)) * 4.3
		var banco: MeshInstance3D = _caixa(Vector3(1.8, 0.45, 0.6), bp + Vector3(0, 0.3, 0), "#a8733f")
		banco.rotation.y = -ang2 + PI / 2.0
	for ang: float in [0.0, 1.57, 3.14, 4.71]:
		_poste(p + Vector3(cos(ang), 0, sin(ang)) * 5.2)
	for id: String in _locais:
		if bool(_locais[id].get("bebedouro", false)):
			var b: Vector3 = posicao(id) + Vector3(1.2, 0, 0)
			_caixa(Vector3(0.6, 1.1, 0.6), b + Vector3(0, 0.55, 0), "#4fc3f7")
			_caixa(Vector3(0.7, 0.12, 0.7), b + Vector3(0, 1.15, 0), "#e5f6ff")
			_placa("Bebedouro", b + Vector3(0, 2.2, 0), 0.6)


func _montar_arvores() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2026
	var copa_a: StandardMaterial3D = _mat("#5cb85c")
	var copa_b: StandardMaterial3D = _mat("#43a047")
	var tronco: StandardMaterial3D = _mat("#7a5232")
	var esfera: SphereMesh = SphereMesh.new()
	esfera.radius = 1.3
	esfera.height = 2.4
	esfera.radial_segments = 8
	esfera.rings = 4
	var tronco_mesh: CylinderMesh = CylinderMesh.new()
	tronco_mesh.top_radius = 0.18
	tronco_mesh.bottom_radius = 0.24
	tronco_mesh.height = 1.6
	tronco_mesh.radial_segments = 6
	var rua_z: float = posicao("parada").z + 1.0
	var feitas: int = 0
	var tentativas: int = 0
	while feitas < 240 and tentativas < 5000:
		tentativas += 1
		var p: Vector3 = Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-45, rua_z - 1.0))
		if rng.randf() < 0.25:
			p.z = rng.randf_range(rua_z + 9.0, 50.0)       # algumas do outro lado da rua
		if not _lugar_livre(p):
			continue
		feitas += 1
		var esc: float = rng.randf_range(0.8, 1.35)
		var t: MeshInstance3D = MeshInstance3D.new()
		t.mesh = tronco_mesh
		t.material_override = tronco
		t.position = p + Vector3(0, 0.8 * esc, 0)
		t.scale = Vector3.ONE * esc
		add_child(t)
		var c: MeshInstance3D = MeshInstance3D.new()
		c.mesh = esfera
		c.material_override = copa_a if rng.randf() < 0.5 else copa_b
		c.position = p + Vector3(0, 2.4 * esc, 0)
		c.scale = Vector3.ONE * esc
		c.rotation.y = rng.randf() * TAU
		add_child(c)
		# segunda copa menor por cima (árvore arredondada, como no Storyboard)
		var c2: MeshInstance3D = MeshInstance3D.new()
		c2.mesh = esfera
		c2.material_override = copa_a
		c2.position = p + Vector3(0.3, 3.3 * esc, 0.2)
		c2.scale = Vector3.ONE * esc * 0.65
		add_child(c2)


func _lugar_livre(p: Vector3) -> bool:
	for id: String in _locais:
		if p.distance_to(posicao(id)) < 3.5:
			return false
	if p.distance_to(posicao("praca")) < 7.5:
		return false
	for id: String in PREDIOS:
		var d: Dictionary = PREDIOS[id]
		var desl: Vector2 = d["desloc"]
		var c: Vector3 = posicao(id) + Vector3(desl.x, 0, desl.y)
		var t: Vector3 = d["tam"]
		if absf(p.x - c.x) < t.x / 2.0 + 2.0 and absf(p.z - c.z) < t.z / 2.0 + 2.0:
			return false
	for c2: Dictionary in _caminhos:
		var a: Vector3 = posicao(str(c2["de"]))
		var b: Vector3 = posicao(str(c2["para"]))
		var ab: Vector3 = b - a
		var t2: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if p.distance_to(a + ab * t2) < 2.6:
			return false
	var z: float = posicao("parada").z + 4.5
	return absf(p.z - z) > 5.5


func _montar_chuva() -> void:
	_chuva = CPUParticles3D.new()
	_chuva.amount = 1400
	_chuva.lifetime = 0.9
	_chuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_chuva.emission_box_extents = Vector3(45, 1, 45)
	_chuva.direction = Vector3(0.1, -1, 0)
	_chuva.spread = 2.0
	_chuva.initial_velocity_min = 24.0
	_chuva.initial_velocity_max = 30.0
	_chuva.gravity = Vector3(0, -10, 0)
	var gota: BoxMesh = BoxMesh.new()
	gota.size = Vector3(0.04, 0.8, 0.04)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.92, 1.0, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gota.material = m
	_chuva.mesh = gota
	_chuva.emitting = false
	add_child(_chuva)


func _montar_onibus() -> Node3D:
	var o: Node3D = Node3D.new()
	add_child(o)
	var corpo: MeshInstance3D = _caixa(Vector3(11, 3.0, 3.0), Vector3(0, 1.9, 0), "#2f6fb0")
	corpo.reparent(o, false)
	var faixa: MeshInstance3D = _caixa(Vector3(11.05, 0.5, 3.05), Vector3(0, 1.0, 0), "#f2c94c")
	faixa.reparent(o, false)
	var vidros: MeshInstance3D = _caixa(Vector3(10.2, 1.0, 3.06), Vector3(0, 2.5, 0), "#1f2937")
	vidros.reparent(o, false)
	for x: float in [-3.6, 3.6]:
		for zz: float in [-1.45, 1.45]:
			var r: MeshInstance3D = _cilindro(0.55, 0.4, Vector3(x, 0.55, zz), "#111827")
			r.rotation.x = PI / 2.0
			r.reparent(o, false)
	return o


# ================================================================ ajudantes

func _mat(cor: String, alpha: float = 1.0) -> StandardMaterial3D:
	var chave: String = "%s/%.2f" % [cor, alpha]
	if _mats.has(chave):
		return _mats[chave]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(cor, alpha)
	m.roughness = 0.9
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[chave] = m
	return m


func _caixa(tam: Vector3, pos: Vector3, cor: String, alpha: float = 1.0) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var b: BoxMesh = BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = _mat(cor, alpha)
	mi.position = pos
	if alpha < 1.0:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _cilindro(raio: float, altura: float, pos: Vector3, cor: String) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 16
	mi.mesh = c
	mi.material_override = _mat(cor)
	mi.position = pos
	add_child(mi)
	return mi


func _rotulo(texto: String, tamanho: int, cor: Color = Color.WHITE) -> Label3D:
	var l: Label3D = Label3D.new()
	l.text = texto
	l.font_size = tamanho
	l.outline_size = 12
	l.outline_modulate = Color(0.08, 0.1, 0.2, 0.9)
	l.modulate = cor
	l.pixel_size = 0.024
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	return l


func _rotulo_fixo(texto: String, pos: Vector3, tamanho: int, cor: Color = Color.WHITE) -> void:
	var l: Label3D = _rotulo(texto, tamanho, cor)
	l.position = pos
	add_child(l)


## Personagem low-poly (Alex), com as cores escolhidas na criação.
class Boneco3D extends Node3D:
	var andando: bool = false
	var ritmo: float = 1.0
	var colega: Dictionary = {}        # cores de um colega (campus vivo); vazio = o personagem do jogador
	var _fase: float = 0.0
	var _pernas: Array[Node3D] = []
	var _bracos: Array[Node3D] = []
	var _corpo: Node3D

	func _ready() -> void:
		var v: Dictionary = colega if not colega.is_empty() else Jogo.variaveis
		var roupa: Color = Color(str(v.get("cor_roupa", "#e8edf5")))
		var pele: Color = Color(str(v.get("pele", "#c98b5e")))
		var ela: bool = str(v.get("tratamento", "ele")) == "ela"
		_corpo = Node3D.new()
		add_child(_corpo)
		for lado: float in [-0.2, 0.2]:
			var perna: Node3D = Node3D.new()
			perna.position = Vector3(lado, 0.9, 0)
			_corpo.add_child(perna)
			perna.add_child(_peca(Vector3(0.26, 0.9, 0.28), Vector3(0, -0.45, 0), Color("#2b3a67")))
			perna.add_child(_peca(Vector3(0.3, 0.16, 0.42), Vector3(0, -0.85, 0.06), Color("#1f2937")))
			_pernas.append(perna)
		_corpo.add_child(_peca(Vector3(0.72, 0.85, 0.42), Vector3(0, 1.32, 0), roupa))
		_corpo.add_child(_peca(Vector3(0.5, 0.55, 0.12), Vector3(0, 1.35, -0.26), Color("#e76f51")))   # mochila
		for lado: float in [-0.46, 0.46]:
			var braco: Node3D = Node3D.new()
			braco.position = Vector3(lado, 1.68, 0)
			_corpo.add_child(braco)
			braco.add_child(_peca(Vector3(0.2, 0.7, 0.22), Vector3(0, -0.35, 0), roupa.darkened(0.08)))
			braco.add_child(_peca(Vector3(0.18, 0.18, 0.18), Vector3(0, -0.78, 0), pele))
			_bracos.append(braco)
		var cabeca: MeshInstance3D = _peca(Vector3(0.56, 0.56, 0.52), Vector3(0, 2.05, 0), pele)
		_corpo.add_child(cabeca)
		var cabelo: Color = Color(str(v.get("cabelo_cor", "#2b1d14")))
		_corpo.add_child(_peca(Vector3(0.62, 0.2, 0.58), Vector3(0, 2.38, -0.02), cabelo))
		_corpo.add_child(_peca(Vector3(0.62, 0.42, 0.14), Vector3(0, 2.15, -0.26), cabelo))
		if ela:
			_corpo.add_child(_peca(Vector3(0.6, 0.7, 0.16), Vector3(0, 1.85, -0.3), cabelo))     # cabelo comprido
		# sombra suave no chão
		var sombra: MeshInstance3D = MeshInstance3D.new()
		var cil: CylinderMesh = CylinderMesh.new()
		cil.top_radius = 0.55
		cil.bottom_radius = 0.55
		cil.height = 0.02
		sombra.mesh = cil
		var ms: StandardMaterial3D = StandardMaterial3D.new()
		ms.albedo_color = Color(0, 0, 0, 0.25)
		ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sombra.material_override = ms
		sombra.position.y = 0.13
		add_child(sombra)
		scale = Vector3.ONE * 1.5

	func _peca(tam: Vector3, pos: Vector3, cor: Color) -> MeshInstance3D:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var b: BoxMesh = BoxMesh.new()
		b.size = tam
		mi.mesh = b
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.85
		mi.material_override = m
		mi.position = pos
		return mi

	func _process(delta: float) -> void:
		if andando and ritmo > 0.0:
			_fase += delta * 9.0 * clampf(ritmo, 0.5, 2.0)
			var s: float = sin(_fase)
			_pernas[0].rotation.x = s * 0.6
			_pernas[1].rotation.x = -s * 0.6
			_bracos[0].rotation.x = -s * 0.5
			_bracos[1].rotation.x = s * 0.5
			_corpo.position.y = absf(cos(_fase)) * 0.08
		else:
			for n: Node3D in _pernas + _bracos:
				n.rotation.x = lerpf(n.rotation.x, 0.0, minf(1.0, delta * 10.0))
			_corpo.position.y = 0.0
