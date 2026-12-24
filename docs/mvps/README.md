# TRAIN YOUR MINI-ME — Planos de MVP | v1.0 do planejamento
Data: 24/12/2026. Escopo da Issue #33: documentos, não implementação. Fonte: roadmap vigente e código importado v0.2, auditoria e documentos originais em ../baseline-v02. A execução e a validação permanecem pendentes. Não se trata de lançamento v1.0 do jogo.

## Produto
Miniatura do avatar acompanha o jogador; treino de quatro atributos, cinco classes, PvE interativo, evolução, escolhas e convivência. O primeiro ciclo gratuito deve funcionar mesmo sem amigos ou Robux: criar → treinar → batalhar → evoluir → personalizar. O jogador nunca perde itens comprados por derrota. O núcleo é gratuito e os cosméticos não alteram vantagem competitiva.

## Sequência oficial de entrega
| Plano | Versão do jogo | Issues | Dependência para executar | Gate de execução |
|---|---|---|---|---|
| [F0](F0-MVP-02.md) | 0.2 baseline | #20 | #19 | Protótipo DEV reproduzível; inventário de falhas; dois clientes; evidência |
| [F1](F1-INFRA.md) | 0.2.1 infra | #21, #22 | #20; #22 após #21 | Perfil seguro, fila e ações validadas; sem P0 |
| [F2](F2-MVP-03.md) | 0.3 arena | #23, #24 | #21/#22; #24 após #23 | Uma luta comandada, cinco classes e resultados coerentes |
| [F3](F3-MVP-04.md) | 0.4 ciclo jogável | #25, #26 | #23/#24; #26 após #25 | Quatro treinos, tutorial + HUD mobile, MVP jogável gratuito |
| [F4](F4-MVP-05.md) | 0.5 social | #27, #28 | #25/#26; #27 e #28 em paralelo se interfaces acordadas | Corrida, cidade, cooperação e quarto |
| [F5](F5-BETA-06.md) | 0.6 beta | #29 | #27/#28 + regressões F1–F3 | Sem P0 em dados/segurança/estabilidade; testes de carga/mobile |
| [F6](F6-LANCAMENTO-10.md) | 1.0 | #30, #31 | #29; #31 após #30 validada | Aprovação específica dos responsáveis; lançamento autorizado |

Versão 0.2.1 é rótulo interno de infraestrutura proposto, não tag criada. F3 é o primeiro MVP completo de experiência; F4 é expansão e F5 beta. F6 não é um MVP mínimo, é lançamento condicionado. Nenhuma data ou gasto está comprometido.

## Roteiros de execução detalhados
- [F0 / MINI-002 — primeira sessão, mapa, regras, ledger, tarefas e matriz QA](F0-MVP-02-ROTEIRO.md) (#35). Só planejamento: nenhuma execução.

## Dois gates que nunca se confundem
**P — aprovação de planejamento**: escopo definido, contratualização dos sistemas, dependências coerentes, passos executáveis, testes observáveis, riscos, fora de escopo, revisão registrada no PR. Pode ser feito inteiramente sem Studio. Status inicial de todos os planos: revisão documental proposta para decisão em #33/PR correspondente.
**E — aprovação de execução**: branch da issue, testes materiais no Studio DEV, resultados e artefatos, evidência com commit, decisão de aceite e regressão; bloqueios críticos corrigidos. Não marcar E aprovado só porque P foi integrado. Ações de publicação, compras reais, permissões e divisão de receitas exigem autorização específica posterior.

Estados de issue: Plano disponível → Aguardando Studio/dependências → Em execução → Em teste → Revisão → Concluída. Havendo falhas, abrir issue de bug com reprodução; manter gate bloqueado se risco crítico. Gate F0 aceita diagnóstico de baseline com defeitos conhecidos isolados; F1 deve corrigir P0 antes de ampliar o gameplay.

## Como retomar com a equipe
1. Confirmar acesso ao Studio, conta de desenvolvimento, escopo da issue #20 e cópia privada/sandbox separada. Não publicar experiência nem alterar acesso sem aprovação.
2. Escolher um único integrador de código e fluxo (Rojo OU importação manual controlada). Backups/versões do mapa e código; não sobrescrever objetos dos colegas. Branch por tarefa: feat/mini-002-dev etc.; nunca editar main diretamente.
3. Papéis propostos: produto/integração/QA, gameplay/server, arte/UI/mapa. Os três integrantes combinam papéis e rotacionam revisão; todos testam. Não publicar nomes pessoais, atribuir contas ou mexer em permissões sem acordo.
4. Rodada sugerida: cada missão em unidades de 1–3h; no início combinar arquivos, interfaces e critérios; no final PR, checklist, demo e registro de impedimentos. Estimativas são esforço de referência, não prazos.
5. PR de código: issue, escopo, arquivos, risco, ambiente, commit, passos, esperado/observado, teste 1 e 2 clientes, celular quando aplicável e rollback. Usar a [ficha de evidência](EVIDENCIAS.md).
6. A execução real seguirá a ordem acima; sem liberar tarefa posterior por aprovação do plano. Robux: ID 0 e nenhuma compra real até autorização da F6.

## Decisões a validar
Economia de 0.2 é baseline; F2–F6 incluem hipóteses explícitas, ajustadas por testes. Nome técnico pig-panic mantido. Propriedade, licença, repartição, papéis e acertos financeiros não definidos neste plano. Não prometer retorno financeiro. O plano aprovado não implica aprovação do preço de Robux nem publicação. Referências técnicas de API em ../MINI_ME_AUDITORIA_V02.md devem ser verificadas novamente durante implementação.
