# F2 · MVP 0.3 — Arena interativa e identidade de classe
#23 (P0), #24 (P1). Depende dos gates de #21 e #22. #24 depois da engine #23. PvE primeiro; PvP casual só depois da validação efetiva de #22 e regressão em combate ativo. Sem ranking, vantagem paga ou 3v3.

## #23 — Primeiro duelo comandado
Objetivo: jogador escolhe ação real, não apenas observa cálculo. Usar uma arena visível, Mini-Me ativo, robô de treino e HUD de luta. Estruturar motor de combate independente de animações e seleção de bot. Estado: MatchCreated → Ready → ChooseAction → Resolve → NextTurn ou Finished → Rewarded → Cleanup; cancelamento/timeout sempre fecha sessão. Uma luta por jogador, snapshot imutável de atributos/classe/nível, ID de match/turno; servidor resolve, cliente só envia ação válida e mostra estado/efeitos. Aplicar ação única por turno, sem saldo ou dano informado pelo cliente.
- Turno 8 s de escolha, 12 turnos máximo (referência v0.2/visão original); energia 100 com +15 por turno, limitada a 100; atacar, defender, técnica; sem ação selecionada a tempo = defesa básica. Match termina com HP zero, empate simultâneo ou no limite por comparação de HP relativo; empate genuíno explícito, sem favorecer lado direito. Use relógio/estado autoritativo.
- Rascunho de balanceamento: HP base (80 + 4×DEF + 3×nível) × multiplicador de classe; ataque (8 + 0,8×FOR + 0,25×INT + 1,5×nível) × multiplicador, mitigação suave DEF/(DEF+100) limitada a 60%; velocidade afeta esquiva com chances controladas e teto 30%; dano final arredondado mínimo 1 quando acertar. Defesa reduz dano recebido em 45% no turno, técnica custa energia/cooldown; efeitos com limites. Bot utiliza as mesmas regras (não lê ação antes de escolher).
- Escolhas: ataque básico custo 0; técnica custo 30–40, cooldown 2–4 turnos; defesa sem custo. Sem perda de XP, itens ou moeda por derrota. Números abaixo são hipóteses a simular, não contrato final.
- Recompensa: manter PvE vitória 35 moedas/35 XP, derrota 10/15. Empate de PvE proposto 10/15 para ambos os lados jogáveis; PvP vitória/derrota baseline 60/35 e 15/15; empate PvP proposto 15/15 para ambos somente se elegíveis. Cancelamento antes de Ready não paga; saída no combate inicialmente cancela sem prêmio para evitar farm, comunicar regra. Concessão idempotente uma vez por match, protegida por F1.
- Feedback: vida/energia, ação, temporizador, ícone de recarga, resultado e relatório final; adequar touch e texto, efeitos só representativos do resultado calculado.

## #24 — Classes
| Classe | Papel | Técnica inicial proposta | Energia / recarga |
|---|---|---|---|
| Guerreiro | Ataque consistente | Corte giratório: 1,45× dano básico | 35 / 3 turnos |
| Ninja | Mobilidade | Passo das sombras: 1,1× dano, esquiva extra limitada no turno seguinte | 30 / 3 |
| Mago | Inteligência | Pulso arcano: 1,25× dano + 0,5×INT antes da mitigação | 40 / 3 |
| Tanque | Defesa | Muralha: reduz em 65% o dano recebido no turno (não acumula com defesa) | 30 / 3 |
| Cientista | Sustentação | Drone: cura até 12% do HP máximo, limitado ao máximo | 35 / 4 |

Multiplicadores atuais em Config são ponto inicial; integrar novas técnicas sem duplicar bônus antigos não planejados, em particular cura/esquiva. Usar um modelo de resolução determinístico com RNG injetável para simulações e regras de ordem simultânea documentadas. Protótipo com uma técnica por classe; outras duas por classe ficam após validar, se couber na versão de lançamento. Arte e animações próprias; sem cópia de personagens/som de jogos existentes. Respeitar acessibilidade, sem luzes necessárias para interpretar estado.

## Testes e aceite
| Caso | Esperado |
|---|---|
| F2-01 | 2 ações distintas em mesmo cenário mudam resultado; bot possui regras iguais, partida finaliza em 12 turnos no máximo |
| F2-02 | Deadline, replay, ação inválida, técnica sem energia/em recarga, jogador fora/desconecta: rejeitar ou cancelar; estado limpo |
| F2-03 | HP/energia limitados; empate simultâneo e por HP relativo reconhecido; log consistente após cura |
| F2-04 | Resultado + moedas/XP uma única vez; replay/saída nunca duplica prêmio; diário/missões continuam |
| F2-05 | 5 classes e técnica legíveis; simular pelo menos 100 partidas por par em atributos equivalentes com seeds e lados trocados; taxa de vitória alvo inicial 35–65% (empates reportados separadamente), revisar desequilíbrio |
| F2-06 | 2 clientes em arena sem estado cruzado; segurar PvP público se integridade ainda pendente; PC/touch, botões legíveis |

Gate #23: F2-01–04 + uma luta PvE concluída com decisões; #24: F2-05–06 e regressão. Não afirmar taxa de vitória sem amostra/resultado real. Próximo #25.
