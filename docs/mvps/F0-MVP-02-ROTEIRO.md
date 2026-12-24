# MINI-002 — Roteiro operacional do primeiro MVP (F0 / v0.2)
**Revisão de planejamento:** 1.0 · 24/12/2026 · Issue #35 · relacionado a #20.  
**Estado:** documento de planejamento; nenhuma execução, teste, mudança funcional ou publicação. Complementa [F0](F0-MVP-02.md) e [auditoria](../MINI_ME_AUDITORIA_V02.md). Referência da baseline: commit 268904580b22e8fe1d294ce7f69b82eaf5c1f085 (scripts importados no #32), conferência estática de Config, Server, Client e default.project.json.

## 1. Objetivo do primeiro MVP e limites
Hipótese de produto: reconhecer uma miniatura do próprio avatar, perceber evolução no primeiro treino, escolher uma classe e alcançar uma meta clara (segundo Mini-Me). O objetivo F0 é confirmar que o protótipo existente funciona em DEV, não acrescentar o gameplay final. A experiência básica é gratuita. Derrota não apaga clones ou moedas; nesta baseline, ela inclusive dá recompensa menor. Nenhum Robux, jogo público, competição ranqueada, troca de itens, poderes ativos, minigames, dormitório, personalização avançada ou novos biomas. Combate **simulado**; tutorial é indicação de interface e placas, não sequência guiada implementada.
F3 é o primeiro MVP completo de experiência (treinos interativos e combate comandado). F0 só pode ser chamado de protótipo validado após testes materiais. F1 deve resolver os defeitos de concorrência, salvamento e ações antes de expansão.

## 2. Jornada de demonstração (alvo de sessão de 10 min, não medido)
| Momento | O que o jogador faz | Resultado observado que queremos |
|---|---|---|
| 0–1 min | Entrar, olhar o avatar miniatura e HUD | Clone reconhecível ou fallback, N1, 100 moedas, quatro atributos a 5 |
| 1–3 min | Seguir placas até estações, treinar pelo prompt ou HUD | Cada ação válida evolui atributo, XP e moedas; terceira sessão concede missão única |
| 3–4 min | Escolher uma classe e comparar informações | Mudança gratuita N1–4, rótulo do clone/HUD coerente |
| 4–7 min | Testar arena PvE e observar resultado | Relatório de rodadas, vitória/derrota com XP/moedas, sem perda de progresso |
| 7–10 min | Continuar treinos, abrir laboratório, criar segundo clone | Saldo suficiente, dois clones independentes, objetivo para continuar |

Os tempos são hipóteses para observar, não critérios rígidos do diagnóstico. Para QA numérico, executar o roteiro controlado abaixo (sem arena antes da compra), separado da demonstração livre. Presente é opcional e não é exigência de entrada. PvP precisa de outro cliente e não é necessário para o loop individual.

## 3. Campus inicial (o que o servidor cria ao rodar)
Coordenadas em studs X/Z, norte = Z positivo como convenção neste esquema (não afirma orientação da câmera). Piso de 215×160. Todos os centros de estação/lab/arena têm Y=2. Spawn Y=1. A arte abaixo é conceitual baseada no código, não imagem renderizada nem mapa a construir nesta sessão.

```
                 +Z (25)      estações 13x13
 X=-54            -24           +6          +36
 [FORÇA]         [VEL]         [INT]       [DEF]
 
                  praça (0,-11) / spawn (0,-10)
 
 -52,-44                               42,-44     68,-44
 [LAB 15x14]                            [PvE]      [PvP]
                                         18x16     18x16
                 -Z
```

Paleta baseline: piso azul escuro RGB(28,38,65), spawn azul (108,172,255), Força coral (255,112,82), Velocidade verde (65,225,160), Inteligência roxa (157,125,255), Defesa azul (75,181,255), laboratório amarelo (246,190,91), PvE rosa (255,119,130), PvP roxo (168,122,249). Placas com texto e cores. O prompt usa alcance 12 studs, hold 0,15 s. Servidor verifica 17 studs para treino e via remote do laboratório, 24 para arena; a via de prompt do lab não faz checagem explícita de distância no handler (A04, F1). Não confundir distância do prompt com raio de aceite do servidor. Evitar duplicar piso/spawn e scripts em base antiga; confirmar em DEV limpo, com autorização local.

## 4. Componentes e contrato da baseline (sem alteração)
| Componente | Responsabilidade |
|---|---|
| ReplicatedStorage/MiniMeShared/Config | Configuração compartilhada (tabelas de treino, classes, preços e XP) |
| ServerScriptService/MiniMeServer | Perfis, economia, níveis, missões, avatar, mundo, arena, cooldown, gravação |
| StarterPlayer/StarterPlayerScripts/MiniMeClient | HUD, botões, seleção, avisos, atualização de estado, relatório textual |
| MiniMeRemotes/Action e Update | Servidor recebe intenções do cliente e retorna estado/resultado; sem preço ou XP enviado pelo cliente |
| Workspace/MiniMeWorld e MiniMeFollowers; ServerStorage/MiniMeTemplates | Objetos gerados em Play pelo servidor; não versões definitivas de arte |

Ações existentes: RequestState, SelectMini (índice), ChangeClass (chave), UnlockSlot, DailyReward, PvE, PvP, Train (chave). Estado público inclui moedas, wins, slots, mini ativo, lista de stats, classe, nível/XP, estado de arena, missões, disponibilidade diária, SaveEnabled e VIP. Confirmar cliente A recebe seu perfil e B o próprio; não expor dados privados nos relatórios. Servidor não tem session lock no F0. Se dados indisponíveis, sessão temporária deve informar que não salva. Não usar dados reais.

### Classe e atributos
Cada novo clone nasce Guerreiro, N1, XP0, FOR/VEL/INT/DEF 5. Slots máximo 3, nível 50, atributo até 200; progressão por clone, moedas por jogador. Multiplicadores atuais (analisar, não reajustar nesta fase):
| Classe | Dano | Esquiva base | HP | Cura base |
|---|---:|---:|---:|---:|
| Guerreiro | 1,16× | 4% | 1,00× | 0 |
| Ninja | 1,07× | 19% | 0,93× | 0 |
| Mago | 1,05× | 3% | 0,92× | 0 |
| Tanque | 0,88× | 2% | 1,35× | 0 |
| Cientista | 1,07× | 7% | 1,00× | 0,11 (coeficiente em função do ataque, não 11% HP) |

Força influencia ataque, velocidade esquiva, inteligência ataque (coeficiente maior no Mago), defesa HP/mitigação. Troca gratuita até N4; N5+ 75 moedas, sem cobrança ao escolher a classe atual. Chave precisa existir; cooldown 1s. Na baseline a classe pode ser alterada pela HUD sem ir ao laboratório. O laboratório é necessário para criação pelo botão. Não prometer técnicas ativas.

### Economia existente e metas de QA
| Evento | Moedas | XP/efeito |
|---|---:|---|
| Entrada perfil novo | 100 | 1 clone gratuito |
| Treino válido | +5 | +12 XP, +1 atributo até cap |
| Missão Train3 | +30 | uma vez no terceiro treino |
| Missão Level3 | +50 | uma vez ao atingir N3 com qualquer clone |
| Missão PvEWin | +75 | uma vez na primeira vitória PvE |
| Missão Unlock2 | +100 | uma vez ao criar 2º clone |
| Presente diário | +30 | opcional, uma vez por dia UTC |
| PvE vitória/derrota | +35 / +10 | +35 / +15 XP |
| PvP vitória/derrota | +60 / +15 | +35 / +15 XP |
| Segundo clone | −250 | começa N1 com stats próprios; missão +100 na primeira compra |
| Terceiro clone | −750 | máximo 3, sem missão adicional |
| Troca de classe N5+ | −75 | só se diferente e saldo suficiente |

Treino global 3,5s; PvE 12s; fila PvP 2s; ação remota recebe throttle 0,12s (não é garantia de segurança). XP por nível: N1→N2 48, N2→N3 66, N3→N4 84, N4→N5 102. N50 não ganha XP adicional, mas protótipo ainda paga moedas por treino mesmo no cap de atributo (A07, corrigir em F3). Mensagem +1/+12 pode não refletir teto; registrar. VIP_PASS_ID=0. Nenhum preço em Robux ativo.

## 5. Roteiro numérico controlado (planejado, não executado)
Preparação: perfil novo isolado A; sem progressão prévia, sem ação concorrente, sem arena antes de desbloquear. Esperar ≥3,5s entre treinos válidos e >1s para ações da mesma categoria. Usar localização correta; conferir HUD e estado do servidor. Ações inválidas em casos separados. Todos os valores são esperados por cálculo estático, não resultados de execução.

| Passo | Ação aceita | Moedas | Nível / XP ativo | Stats FOR/VEL/INT/DEF |
|---|---|---:|---|---|
| 0 | Entrada inicial | 100 | 1 / 0 de 48 | 5/5/5/5 |
| 1 | FOR ×1 | 105 | 1 / 12 | 6/5/5/5 |
| 2 | FOR ×2 cumulativo | 110 | 1 / 24 | 7/5/5/5 |
| 3 | FOR ×3 cumulativo (+missão) | 145 | 1 / 36 | 8/5/5/5 |
| 4 | Presente diário uma única vez | 175 | 1 / 36 | 8/5/5/5 |
| 5 | VEL ×1 (treino 4) | 180 | 2 / 0 de 66 | 8/6/5/5 |
| 6 | VEL ×2 adicionais (treino 6) | 190 | 2 / 24 | 8/8/5/5 |
| 7 | INT ×2 (treino 8) | 200 | 2 / 48 | 8/8/7/5 |
| 8 | DEF ×2 (treino 10; missão N3) | 260 | 3 / 6 de 84 | 8/8/7/7 |
| 9 | Ir ao laboratório, criar clone 2 (−250, missão +100) | 110 | 3 / 6 (clone 1 continua ativo) | 8/8/7/7 |
| 10 | Selecionar clone 2 | 110 | 1 / 0 | 5/5/5/5 |
| 11 | Treinar DEF no clone 2 | 115 | 1 / 12 | 5/5/5/6 |
| 12 | Voltar ao clone 1 | 115 | 3 / 6 | 8/8/7/7 |

Conferência: 100 + 10×5 +30 (Train3) +50 (Level3) +30 (diário) = 260; 120 XP −48−66 = 6. Sem presente e sem arena, após 10 treinos o saldo é 230; 4 treinos adicionais bastam para 250. Após compra (primeira) o saldo recebe Unlock2 +100; nunca prometer segundo clone gratuito além da regra. A experiência deve continuar se o jogador não resgatar o diário.

Casos de arena independentes: com moeda prévia M, XP X, wins W; PvE vitória incidental +35 moedas/+35 XP e win +1 (+75 se missão PvEWin primeira); derrota +10/+15, W inalterado. PvP legítimo A/B: vencedor +60/+35 e +1 win, perdedor +15/+15. Calcular XP usando fórmula e adicionar missão Level3 se atravessar o limiar ainda não concedido. Não exigir vitória determinística: sorteio está na baseline. Sem apostar, perder recursos ou comprar poder. A02/A03/A05 impedem tratar PvP como comprovadamente robusto.

## 6. Ordem de trabalho e divisão de funções (propostas, sem atribuir contas)
| Pacote | Responsável sugerido | Duração de sessão de referência | Dependência / resultado |
|---|---|---:|---|
| T0.1 Preparação DEV | Integração | 30–60 min | Acesso, backup, branch, versão, fluxo único de importação |
| T0.2 Campus/HUD/avatar | Arte/UI + QA | 45–90 min | T0.1; árvore, captura, controles e fallback |
| T0.3 Regras e economia | Gameplay + QA | 60–90 min | T0.2; roteiro de 12 passos; testes de classe/slot/caps |
| T0.4 Arena e múltiplos clientes | Gameplay + integração + QA | 45–90 min | T0.3; dois clientes, saídas e isolamento |
| T0.5 Mobile e reentrada | Todos, QA consolida | 45–90 min | T0.2–4; emulador/real, persistência isolada autorizada ou bloqueio |
| T0.6 Revisão e bugs | Todos; integrador registra | 30–60 min | Relatório, gravação de evidências, revisão e gate |

Estimativas por pacote, não compromissos; dependem de disponibilidade e aprendizado. Recomendação: uma sessão conjunta de 60–90 min inicial, depois rodadas curtas, mantendo GitHub como fonte de verdade. Não publicar nomes pessoais nem mudar acesso no repositório aberto; definir atribuições entre os três no canal privado. O integrador valida integridade do código e evita importações simultâneas; UI/mapa avalia legibilidade, não redesenha agora; gameplay inspeciona regras, não corrige P0 no diagnóstico; todos fazem QA. Rotacionar revisor em PR futuro.

## 7. Matriz de testes materiais (todos NÃO EXECUTADOS)
Cada teste registra antes/depois, observado, evidência e falha. Usar [ficha de evidência](EVIDENCIAS.md). "Esperado" é requisito de QA; achado conhecido pode falhar na baseline, abrir bug e levar para a fase indicada. Evidência sem nomes, IDs ou dados pessoais públicos.
| ID | Cenário / procedimento | Resultado esperado / evidência |
|---|---|---|
| F0-01a | Baseplate descartável, ignorar outras experiências, importação escolhida única | 3 scripts nos paths corretos, nada legado; captura de Explorer e commit |
| F0-01b | Play, esperar mundo/HUD; Stop/Play novamente | Objetos runtime únicos, sem erro crítico; Output sanitizado |
| F0-02a | Entrar sem perfil; mover, girar e respawn | Miniatura/fallback, stats iniciais, segue sem bloquear; vídeo curto |
| F0-02b | Simular falha de avatar/saída durante carga somente em DEV | Registrar fallback ou falha A02/A09; sem órfão, sem claim de suporte |
| F0-03a | Roteiro controlado passos 0–8 | Ledger bate exato; HUD e estado; missão automática única |
| F0-03b | Tentativa fora de raio, tempo <3,5s, chave inválida | Zero ganho em ação inválida; sem mutações cruzadas |
| F0-04a | Roteiro passos 9–12; saldo insuficiente antes; compra terceira e limite via play/fixture DEV autorizado | Só compra quando saldo suficiente; 2º/3º custos, 4º rejeitado; stats independentes |
| F0-04b | Trocar para cada classe N1–4; teste N5+ com saldo e sem; repetir mesma classe | N1–4 zero; N5+ −75 se diferente; classe inválida rejeitada |
| F0-04c | Duas chamadas diário no mesmo dia e reentrada DEV quando autorizada | +30 uma vez, não torna obrigatório; preservar missões; não ajustar relógio/produção |
| F0-05a | PvE perto e longe, 12s, relatório, duas tentativas, saída | Recompensa única válida, registrar vitória e derrota quando ocorrer; sem ação distante; classificar A05 se empate |
| F0-05b | Dois clientes A/B próximos, níveis dentro e fora do limite de 8, duas solicitações | Match válido único e ganhos coerentes; desigualdade de nível não casa; ambos recebem estado próprio |
| F0-05c | Cliente sai da fila ou anda para longe; desconecta durante luta antes de resultado | Requisito: sem match indevido ou duplicação; possível falha A03, registrar, sem usar como aprovação PvP público |
| F0-06a | Mobile emulação e depois aparelho real; retrato/paisagem, rolagem, abrir/fechar HUD | Textos e botões legíveis, sem bloqueio de movimento; captura e dimensões; possível A08 |
| F0-07a | API indisponível em sessão local | Aviso de progresso temporário; não gravar defaults; evidência de Output sem dados privados |
| F0-07b | DEV isolado autorizado: carregar, salvar, 180s, sair, reentrar | Saldo/XP/classe/slots/missão/diário mantidos; sem autorização, BLOQUEADO. Não afirmar concorrência segura no F0 |
| F0-07c | Cenários de falha já auditados a encaminhar #21 (save concorrente, lock inexistente) | Não usar perfil real; registrar diagnóstico estático e testes futuros F1 |

## 8. Instalação futura, controle de versão e gate
- Quando Studio disponível, ler README e auditoria; em branch de #20 escolher Rojo OU Command Bar em Baseplate descartável. Não executar instalador em mapa existente. Confirmar conteúdo e revisão antes de importar; namespace DEV separado configurado antes de rodar testes de persistência; IDs de compras = 0. Não publicar nem alterar permissões para teste sem autorização.
- Se erro bloqueante impedir o fluxo, parar e registrar reprodução com commit, Output sanitizado, severidade e issue. Para riscos A01–A04 conhecidos, F0 registra e isola, F1 executa correção; não mascarar resultado. Evitar alterar scripts neste pacote documental.
- Gate de plano: objetivos, roteiro, casos numéricos, dependências, papéis e limites verificados documentalmente no PR. Gate material: pelo menos instalação reproduzível, loop com avatar/treino/arena simulada, dois clientes, registro de bugs e decisão de QA. Mobile/persistência bloqueados devem permanecer pendências, com justificativa; riscos P0 de dados e integridade bloqueiam F1→F2. #20 não se encerra pelo plano.
- Evidências futuras: uma demonstração curta do loop, checklist por caso com passou/falhou/bloqueado, tabela de saldo/XP, resultados de 2 clientes, capturas/Output redigidos e decisão de aceite. Não anexar informação pessoal pública. Aprovação por revisor da equipe quando disponível, sem merge de código sem autorização.
- Próximo planejamento a detalhar: F1 / #21 e #22 — persistência e validação de ações. Ainda não executar nenhuma dessas missões.

## 9. Decisões para o time
Confirmar papéis e ordem de integração antes de tocar Studio; escolher fluxo único de instalação; autorizar DEV isolado e eventualmente API de dados privada separadamente. Aprovam-se aqui os requisitos de diagnóstico; o balanceamento, estilo definitivo, preços futuros, propriedade e receitas não foram definidos. 
