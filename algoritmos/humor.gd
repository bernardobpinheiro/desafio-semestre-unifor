class_name Humor
extends RefCounted
## Humor do personagem com uma CADEIA DE MARKOV (Entregáveis: "Humor (Bem, Cansado, Ansioso,
## Sobrecarregado, Crise) sorteado a cada 30 min, com matriz modulada pelos status;
## distribuição estacionária pelo método da potência").
##
## A chance do próximo estado depende SÓ do estado atual (propriedade de Markov) e está numa
## matriz de transição: cada linha é o estado atual e soma 100%.
## Os status mexem na matriz: energia/sono baixos puxam para Cansado, estresse alto puxa para
## Ansioso e Sobrecarregado. Crise só pode ser sorteada com estresse acima de 90 (Narrativas, cena 50).

const ESTADOS: Array[String] = ["Bem", "Cansado", "Ansioso", "Sobrecarregado", "Crise"]
const BEM: int = 0
const CANSADO: int = 1
const ANSIOSO: int = 2
const SOBRECARREGADO: int = 3
const CRISE: int = 4

# matriz base (dia normal, sem crise): linha = de onde sai, coluna = para onde vai
const BASE: Array = [
	[0.70, 0.14, 0.12, 0.04, 0.0],   # Bem
	[0.35, 0.50, 0.10, 0.05, 0.0],   # Cansado
	[0.30, 0.10, 0.45, 0.15, 0.0],   # Ansioso
	[0.10, 0.15, 0.30, 0.45, 0.0],   # Sobrecarregado
	[0.00, 0.00, 0.70, 0.00, 0.30],  # Crise (sai pelo popup: NAMI ou Respiração)
]


## Matriz ajustada pelos status (0 a 100).
static func matriz(estresse: float, energia: float, sono: float = 70.0) -> Array:
	var m: Array = []
	var peso_cansado: float = 1.0 + maxf(50.0 - minf(energia, sono), 0.0) / 25.0   # até 3x
	var peso_ansioso: float = 1.0 + maxf(estresse - 50.0, 0.0) / 25.0              # até 3x
	var peso_sobrecarregado: float = 1.0 + maxf(estresse - 70.0, 0.0) / 10.0       # até 4x
	var chance_crise: float = 0.25 if estresse > 90.0 else 0.0
	for i: int in range(BASE.size()):
		var l: Array = BASE[i]
		var nova: Array = [l[0], l[1] * peso_cansado, l[2] * peso_ansioso, l[3] * peso_sobrecarregado, l[4]]
		if i == ANSIOSO or i == SOBRECARREGADO:
			nova[CRISE] = chance_crise
		var soma: float = 0.0
		for p: float in nova:
			soma += p
		for j: int in range(nova.size()):
			nova[j] = nova[j] / soma        # normaliza: a linha volta a somar 1
		m.append(nova)
	return m


## Sorteia o próximo humor a partir do atual.
static func proximo(atual: int, m: Array, rng: RandomNumberGenerator) -> int:
	var sorteio: float = rng.randf()
	var acumulado: float = 0.0
	for j: int in range(ESTADOS.size()):
		acumulado += m[atual][j]
		if sorteio < acumulado:
			return j
	return ESTADOS.size() - 1


## Simula um dia inteiro (uma mudança a cada 30 min). Devolve a lista de índices.
static func simular_dia(inicio: int, passos: int, m: Array, semente: int = 0) -> Array[int]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if semente != 0:
		rng.seed = semente
	var lista: Array[int] = [inicio]
	for h: int in range(passos - 1):
		lista.append(proximo(lista[-1], m, rng))
	return lista


## Para onde o humor tende no longo prazo (distribuição estacionária),
## pelo método da potência: multiplica a distribuição pela matriz várias vezes.
static func tendencia(m: Array, passos: int = 60) -> Array:
	var n: int = ESTADOS.size()
	var p: Array = []
	for i: int in range(n):
		p.append(1.0 / n)
	for k: int in range(passos):
		var q: Array = []
		q.resize(n)
		q.fill(0.0)
		for i: int in range(n):
			for j: int in range(n):
				q[j] += p[i] * m[i][j]
		p = q
	return p
