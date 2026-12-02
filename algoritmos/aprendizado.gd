class_name Aprendizado
extends RefCounted
## Matemática do estudo:
##
## 1) CURVA DO ESQUECIMENTO (Ebbinghaus): o quanto você lembra cai com o tempo.
##      lembranca = e^(-dias / estabilidade)
##    Cada revisão e cada noite bem dormida aumentam a estabilidade,
##    então a curva cai mais devagar.
##
## 2) LEI DE YERKES-DODSON: um pouco de estresse ajuda, estresse demais atrapalha.
##    O rendimento é uma curva em U invertido com o pico em estresse = 45.
##      acima de 45: rendimento = e^(-(estresse - 45)² / (2 × 22²))
##      abaixo de 45: a queda é mais suave (mínimo de 70%)

const PICO_ESTRESSE: float = 45.0
const LARGURA: float = 22.0


## Quanto do conteúdo ainda está na memória depois de "dias" sem revisar (0 a 1).
static func lembranca(dias: float, estabilidade: float) -> float:
	return exp(-dias / maxf(estabilidade, 0.1))


## Nova estabilidade depois de uma revisão. Dormir pouco atrapalha a memória.
static func revisar(estabilidade: float, horas_sono: int) -> float:
	var fator: float = 2.0 if horas_sono >= 8 else (1.5 if horas_sono >= 6 else 1.1)
	return estabilidade * fator


## Domínio que sobra depois de alguns dias (o domínio estudado × o que ainda lembra).
static func dominio_efetivo(dominio: float, dias_sem_revisar: float, estabilidade: float) -> float:
	return dominio * lembranca(dias_sem_revisar, estabilidade)


## Rendimento de estudo/prova conforme o estresse (0 a 1).
## Abaixo do pico a queda é suave (sem pressão nenhuma rende ~70%);
## acima do pico a queda é forte (estresse demais trava).
static func rendimento(estresse: float) -> float:
	var d: float = estresse - PICO_ESTRESSE
	var sino: float = exp(-(d * d) / (2.0 * LARGURA * LARGURA))
	return 0.7 + 0.3 * sino if d < 0.0 else sino


## Chance de acertar uma questão: domínio efetivo × rendimento, com um mínimo de 25% (chute).
static func chance_acerto(dominio_ef: float, estresse: float) -> float:
	return clampf(0.25 + 0.75 * dominio_ef * rendimento(estresse), 0.25, 0.97)
