# F3 · MVP 0.4 — Primeiro ciclo completo, treinos e UX
#25 (P1), #26 (P1). Depende de #23/#24; #26 após interface dos treinos. Primeiro MVP de produto: 10 minutos de diversão compreensível, sem Robux.

## #25 — Treinamentos ativos
Sessões de 20–40s, no servidor, uma por jogador/clone, start → active → complete/cancel → reward. Servidor inicia desafio com identificador, condições, prazo, cooldown e regra de pontuação; cliente só envia eventos de entrada plausíveis, não score/XP. O servidor calcula progresso, usa relógio próprio, valida ordem/rate/distância/limites; latência tem tolerância testada, PC e touch equivalentes. Fim fora da zona, morte/saída ou replay => sem duplicação e sem AFK. O mini-jogo não exige habilidade de usuário perfeita para ganhar progresso.
| Estação | Desafio proposto | Regra inicial |
|---|---|---|
| Força | Três a cinco repetições de alavanca em faixa de tempo | Eventos em janela, ritmo limitado; toque ou tecla |
| Velocidade | Percurso curto entre checkpoints sequenciais | Servidor verifica posição/ordem e tempo, sem teleporte; sem depender de dispositivo |
| Inteligência | Sequência de símbolos e formas de memória | Seed servidor, 4 etapas, não só cor, sem enviar resposta pronta |
| Defesa | Bloquear sinais de ataque de robô em intervalos | Janelas de defesa e ordem válidas, visual e texto |

### Recompensa proposta para piloto
Pontuação 0–100 calculada no servidor. Sessão elegível exige interação real e score mínimo 30, não apenas tempo; 30–59: +1 atributo/+12 XP/+5 moedas; 60–84: +2/+24/+10; 85–100: +3/+36/+15. Valores para estudo de economia e esforço; substituir recompensas baseline apenas após medir e aprovar, evitando duas vias pagarem o mesmo treino. Cooldown de 3,5 s entre sessões válidas. Campo Trains conta cada sessão elegível (não cada repetição). Cap de atributo 200 e nível 50: informar limite, sem premiar treino sem ganho de atributo quando no cap no piloto; oferece outro treino sem tirar progresso já obtido. Se N50, não guardar XP além do limite; recompensa de treino sem abuso se atributo ainda não estiver no cap. Preservar progressão e diário. Não usar Robux em treino/poder.

## #26 — Campus, HUD e onboarding
Mapa original conforme layout base: campus central/spawn, quatro estações norte, laboratório sudoeste, PvE/PvP nas áreas do sul. Proposta de estilo cartoon tecnológico: azul-noturno com coral, verde e roxo como apoio, sinalização por texto/ícone além de cor, espaços claros. Mini-Me em destaque; não copiar mapa/UI existentes. Rotas curtas, áreas sem colisão do seguidor e áudio não obrigatório. Não adicionar biomas nesta fase.
HUD: barras HP/XP, moedas, nível, classe/clone ativo, quatro atributos, painel recolhível, seleção e tutorial. Ações contextuais grandes, rótulo claro, feedback de carregamento/erro/saldo e indicadores de sessão temporária. Tela pequena e paisagem/retrato, rolagem sem bloquear controles; todos os caminhos gratuitos acessíveis.
5 passos do tutorial, retomáveis e puláveis: (1) ver clone e HUD, (2) ir ao treino guiado, (3) testar classe/lab, (4) concluir PvE, (5) apresentar o próximo objetivo (segundo clone). Não obrigar presente diário, comprar ou PvP. Primeiro Mini-Me grátis; segundo 250, terceiro 750 (se mantido balanceamento); primeiro contato conforme documento original: ver clone em 30s, treino em 2min, arena em 10min; objetivo de aquisição do segundo em cerca de 10–15min é hipótese, medir (não forçar compra ou grind).
Loja/lab gratuito do MVP: slots e troca de classe, indicação transparente de preço/custo; sem Robux, sorteios pagos, janela pós-derrota ou ofertas enganosas. Quarto e cosméticos adicionais F4.

## Testes e aceite
| Caso | Esperado |
|---|---|
| F3-01 | 4 treinos requerem ações diferentes e pagam faixa correta, PC e toque |
| F3-02 | Replay, tempo impossível, spam, fora da zona, morte e desconexão não pontuam/duplicam |
| F3-03 | Cap, XP N50, saldo, missões, troca de clone e cooldown consistentes |
| F3-04 | Tutorial retoma, pode pular, jogador conclui treino/PvE sem depender de outro jogador |
| F3-05 | Touch e PC, 2 orientações quando suportadas; painel sem cortes, botões e feedback legíveis |
| F3-06 | Piloto 5–10 jogadores convidados (alvo); ≥80% completam primeira missão sem ajuda; medir tempo até clone/treino/arena/2º clone, identificar abandono; resultados não inventados |

Gate: #25 F3-01–03; #26 F3-04–06, regressão dados/arena e loop gratuito íntegro. Se número de testadores insuficiente, registrar amostra e completar antes de declarar meta. Não executar F4 antes do MVP básico aprovado.
