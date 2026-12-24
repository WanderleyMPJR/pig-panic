# TRAIN YOUR MINI-ME — Plano oficial e roadmap
Data da mudança: 17/12/2026. Responsável confirmou nome e reutilização do repositório. Equipe de três integrantes; atribuições serão acordadas. Documentação anterior PIG permanece como histórico, sem execução.

## Conceito
Treine uma miniatura do seu próprio avatar Roblox. Ela acompanha o jogador, participa de desafios e evolui por força, velocidade, inteligência e defesa. Cinco classes (Guerreiro, Ninja, Mago, Tanque, Cientista), batalhas com decisões, missões, cooperação e personalização. A diversão básica não depende de Robux.

Loop: criar → treinar → batalhar → desbloquear → personalizar.

## Versão atual e metas
- Base fornecida v0.2: 3 miniaturas no máximo, nível 50, 4 estações com botão, 5 classes, PvE/PvP simulados, 4 missões únicas, presente diário fixo, autosave. Não há evidência de execução no Studio.
- MVP jogável: Campus Mini, primeiro clone gratuito, uma luta PvE comandada, 4 treinos ativos, tutorial, loja de moedas, salvamento seguro, 2–3 clones, teste mobile e PvP casual após validação. Não chamar as funções da visão 2.0 de implementadas.
- Visão 2.0: classes com três técnicas, Cidade Miniatura, Oficina de Brinquedos, Bosque Gigante e Observatório Orbital, chefes, corridas, quarto e cosméticos. Limite de 5 clones só depois dos testes de performance. PvP ranqueado, eventos e mundo avançado ficam para futuras versões.

## Economia inicial (baseline v0.2)
100 moedas de entrada; primeiro clone grátis; segundo 250, terceiro 750; trocar classe grátis até N4 e 75 moedas a partir de N5. Treino botão hoje: +1 atributo, +12 XP, +5 moedas, cooldown 3,5 s. XP para próximo nível = 30 + 18 × nível (N50 máximo). PvE vitória 35 moedas/35 XP, derrota 10/15; PvP vitória 60/35, derrota 15/15; presente 30 moedas uma vez/dia UTC; missões 30/50/75/100. Valores a balancear no piloto. Treino futuro: 20–40 s, pontuação e recompensa determinadas pelo servidor. Não vender sorteios, poder em PvP ou moeda de progressão.

Propostas de Robux (não configuradas): VIP visual 99, emotes 39, skin de classe 79, trilha 59, tema quarto 149. Nenhum preço é final; manter VIP_PASS_ID = 0 até aprovação e testes. Cosméticos conhecidos e opcionais. Não publicar nem habilitar compras reais até fase 6.

## Planejamento sem Studio
Em 24/12/2026 o responsável definiu a etapa exclusivamente documental (#33). Consulte o [índice dos planos de cada MVP](mvps/README.md), com sequência de execução, dependências, regras iniciais, casos de teste e gate documental separado do gate de execução. A aprovação dos planos não significa implementação, validação no jogo ou autorização de lançamento. #19 concluída; #20–#31 pendentes.

## Fases e dependências
| Fase | Meta | Gate |
|---|---|---|
| F0 / 0.2 | Reorganizar, importar, testar o DEV | Revisão e PR, prova de funcionamento com 2 clientes, logs |
| F1 / Infra | Proteção de dados e ações | Sem perda/duplicação, lock de sessão, fila PvP e teste adversarial |
| F2 / 0.3 | Arena PvE com comandos, classes e animações | Jogador decide ataque/defesa; servidor valida estado, recarga e prêmio |
| F3 / 0.4 | Quatro treinos e UX mobile | Jogadores entendem tutorial e completam treino/primeira luta |
| F4 / 0.5 | Corrida, zona, chefe e dormitório | Conteúdo variado; cooperação estável |
| F5 / 0.6 | Beta privada, telemetria e performance | Zero falha crítica, teste de carga e dados |
| F6 / 1.0 | Loja cosmética, polimento, lançamento | Aprovação dos responsáveis; compras validadas, rollback e classificação |

A antecipação de persistência e validações de F1 é decisão técnica para evitar perda de progresso e multiplicação de problemas.

## Backlog ativo
- MINI-001 — Reboot e importação (#19).
- MINI-002 — Configurar DEV e validar o protótipo v0.2 (#20) · Fase 0 / 0.2 · P0.
- MINI-003 — Persistência segura, migração e session lock (#21) · Fase 1 / Infra · P0.
- MINI-004 — Validação de ações e integridade da arena (#22) · Fase 1 / Infra · P0.
- MINI-005 — Combate 1v1 controlado pelo jogador (#23) · Fase 2 / 0.3 · P0.
- MINI-006 — Classes, habilidades e feedback de batalha (#24) · Fase 2 / 0.3 · P1.
- MINI-007 — Treino de Força, Velocidade, Inteligência e Defesa (#25) · Fase 3 / 0.4 · P1.
- MINI-008 — Tutorial, HUD mobile e campus (#26) · Fase 3 / 0.4 · P1.
- MINI-009 — Cidade Miniatura, corrida e chefe cooperativo (#27) · Fase 4 / 0.5 · P2.
- MINI-010 — Dormitório, personalização e coleção (#28) · Fase 4 / 0.5 · P2.
- MINI-011 — Performance, telemetria e beta fechada (#29) · Fase 5 / 0.6 · P0.
- MINI-012 — Loja Robux cosmética e segurança de compra (#30) · Fase 6 / 1.0 · P0.
- MINI-013 — Preparar lançamento e operação (#31) · Fase 6 / 1.0 · P1.

## Equipe e fluxo
Três papéis propostos: produto/QA/integração, gameplay/server, arte/UI/mapa. Não atribuímos membros individuais sem acordo; todos testam. Branch por tarefa, PR, revisão e evidência. Repositório público permanece sem dados pessoais, segredos ou licença definida. Usar Studio DEV privado; coordenar arte e scripts, versionar por Rojo ou importar manualmente de forma coordenada (não sincronizar dois fluxos ao mesmo tempo). Não modificar main nem permissões sem aprovação. 
