# Desafio: um semestre na Unifor

Jogo de simulação feito em **Godot 4** sobre o primeiro semestre de Ciência da Computação na Unifor.
O jogador vive o semestre do Alex (ou da Alex): monta a agenda de cada dia, vai às aulas, come,
bebe água, dorme, faz amigos e, no fim, encara a Semana de Provas. Cada escolha muda as notas,
a saúde e a história. Algoritmos de Ciência da Computação estão dentro das mecânicas do jogo.

**Equipe:** Bernardo, Gustavo, Lucas e Marcelo · Unifor · 2026

**Vídeo de gameplay:** _(link do YouTube)_

---

## Como rodar

1. Instale o [Godot 4.7](https://godotengine.org/download) (versão padrão, sem .NET).
2. Baixe este repositório (**Code → Download ZIP**) e extraia.
3. No Godot: **Importar → selecione `project.godot` → Importar e editar**.
4. Aperte **F5** (ou o botão ▶) para jogar. O jogo abre na tela inicial.

Resolução: 1280 × 720. O progresso é salvo automaticamente ao fim de cada dia.

## Como se joga

1. **Novo jogo:** aviso de conteúdo, criação do personagem e chegada ao campus.
2. **Agenda:** arraste as atividades para a grade do dia (estudar, monitoria, tarefa, flashcards,
   grupo de estudo, refeições, bebedouro, pausa, cochilo, NAMI). As aulas são fixas. O painel da
   direita mostra a previsão dos status às 23:00 e a eficiência da agenda em relação à melhor
   agenda possível.
3. **O dia no campus 3D:** o personagem anda pelas rotas (sol, chuva, horário de pico) e cada
   atividade tem uma cena com escolhas. Toda aula tem uma atividade para o jogador:
   anotar a explicação, perguntas para a turma ou o mapa mental.
4. **Fim do dia:** resumo ("Como foi o seu dia"), recados e a escolha de quantas horas dormir.
5. **Capítulos:** Prólogo → Primeira semana → O ritmo aperta → Ninguém passa sozinho →
   Semana de Provas (dias 36 a 39). Depois vêm o boletim, um dos 5 finais e os créditos.

**Pular para o próximo acontecimento:** em dias sem acontecimento da história, a agenda mostra o
botão "Pular para o dia X (repetir esta agenda)". Os dias comuns passam repetindo a agenda montada,
com as mesmas regras (status, estudo, esquecimento, sono, tarefas). Assim uma partida completa cabe
em uns 20 minutos. Quem quiser pode jogar todos os dias, um por um.

### Controles

| Tecla | Ação |
|---|---|
| Mouse | arrastar atividades, clicar em escolhas e botões, avançar falas |
| Enter / Espaço | avançar fala |
| Tab | abrir o celular (mapa, saúde, tarefas, revisão, mensagens, ajuda) |
| R | alternar rota rápida / rota saudável (pela sombra) |
| Espaço / 1, 2, 3 | pausar / velocidade do dia (durante o dia no campus) |
| Q / E, roda do mouse, WASD, V, F | câmera do campus 3D |

## Algoritmos dentro do jogo

| Algoritmo | Onde aparece | Arquivo |
|---|---|---|
| Dijkstra | rota até cada atividade (sol, chuva e pico aumentam o custo) | `algoritmos/rotas.gd` |
| Programação Dinâmica (mochila 0/1) | melhor agenda possível e eficiência do dia; tabela da PD no resumo | `algoritmos/mochila.gd`, `tabela_pd.gd` |
| Mochila multidimensional | planejamento do dia de prova (tempo, energia, dinheiro) | `algoritmos/mochila.gd`, `semana_provas.gd` |
| Heap (fila de prioridade) | ordem das tarefas por prazo e peso | `algoritmos/fila_prioridade.gd` |
| Ordenação topológica (Kahn) | pré-requisitos dos tópicos e o mapa mental | `algoritmos/ordem_topologica.gd`, `minijogos/mapa_mental.gd` |
| Cadeia de Markov | humor (Bem, Cansado, Ansioso, Sobrecarregado, Crise), sorteado a cada 30 min | `algoritmos/humor.gd` |
| Curva do esquecimento + Yerkes-Dodson | memória dos tópicos e rendimento conforme o estresse | `algoritmos/aprendizado.gd` |
| Grafos (BFS e difusão) | grupo de estudo (componente conexa) e estresse se espalhando entre amigos | `algoritmos/grafo_social.gd` |
| Repetição espaçada | flashcards (fácil, difícil ou errei) | `minijogos/flashcards.gd` |

## Estrutura do projeto

```
project.godot          configuração do Godot (cena inicial: tela_inicial.tscn)
jogo.gd                autoload "Jogo": estado da partida, regras do dia, história, provas e save
som.gd                 autoload "Som": música (muda com o humor), efeitos e ambiente
acessibilidade.gd      autoload: tamanho do texto, modo para daltonismo, efeitos de tela

tela_inicial.*         menu (Novo jogo, Continuar, Como jogar, Ver elenco, Ajustes, Testar telas)
aviso.*  criacao.*     aviso de conteúdo e criação do personagem
abertura.*             chegada de ônibus e visão do campus
agenda.*               montar a agenda e o dia acontecendo no campus 3D
campus_3d.gd           campus em 3D (prédios, caminhos, NPCs, clima, rota)
hud.gd                 status, hora, clima, velocidade
progresso_dia.*        resumo do dia e escolha do sono ("Como foi o seu dia")
historia.*  leitor_cenas.gd  dialogue_box.gd  choice_box.gd   cenas e diálogos com escolhas
cartela.*              cartelas de capítulo
semana_provas.*        planejamento do dia de prova, prova e resultado
boletim.*  final.*  creditos.*   fim do semestre
cena_48.*              cena da Bia (difusão de estresse no grafo)
dormir.*               transição da noite

algoritmos/            os algoritmos da tabela acima
minijogos/             aulas interativas, flashcards, mapa mental, respiração e apps do celular
data/                  conteúdo em JSON: diálogos e escolhas, atividades, tópicos, provas,
                       flashcards, tarefas e mapa do campus
assets/                imagens (personagens, cenários, interface) e áudio

algoritmos_demo.*  cenas_demo.*  demo_ui.*  elenco.*   telas de demonstração ("Testar telas" no menu)
LEIA-ME.txt            notas de desenvolvimento por versão
```

Os diálogos, as escolhas e os efeitos de cada escolha ficam em `data/dialogos.json`. Dá para
editar a história sem mexer no código.

## Acessibilidade

Em **Ajustes** (menu ou celular): volume de música, efeitos e ambiente; tamanho do texto (80% a 130%);
modo para daltonismo (protanopia, deuteranopia, tritanopia); opção de desligar os efeitos de tela.
O jogo começa com um aviso de conteúdo sobre saúde mental, com o contato do CVV (188).
