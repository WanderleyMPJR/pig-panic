# F1 · MVP 0.2.1 — Fundação de dados e segurança
Issues #21 (P0) e #22 (P0), depois de #20. #22 executa após interface de perfil da #21 validada. Escopo: robustez, não arte ou loja. Valores e APIs devem ser conferidos na implementação.

## MINI-003 / #21 — Persistência
### Proposta de contrato
Perfil versionado preserva Coins, Wins, Slots, Active, Minis (classe/XP/nível/quatro atributos), Trains, PvEWins, QuestClaimed e DailyClaimedDay. Adicionar revisão monotônica e metadados de sessão fora do estado público; nenhum ID de acesso em log. Futuros cosméticos usam migração aditiva. Separar namespace DEV e produção, backups e estratégia de migração v1→v2→nova versão, sem resetar conquistas. Usar identificador estável de jogador internamente; não expor no HUD.
- Estados: Loading → Ready → Closing → Closed, Failed/Conflict não podem conceder recursos persistentes nem gravar. Não exibir perfil temporário como salvo. Retry controlado ou mensagem de indisponibilidade.
- Lock/lease com token de sessão, expiração e verificação atômica de ownership a cada gravação e renovação. Nunca substituir sessão válida ou gravar após perder lock. Renovação periódica e release condicional; configurar intervalos com orçamento real e teste.
- Uma fila de save serial por perfil, snapshot revisado, coalescer autosave/requisições, evitar yield dentro de callback atômico, retentativas limitadas/backoff, respectivo estado/marca dirty. Em desconexão/cancelamento, limpar loaders e avatar tardio, tentar save final dentro do orçamento; não prometer perda zero fora de condições testadas.
- Serviço ProfileStore/Data (nome de módulo proposto) concentra carregamento, transação de economia, persistência, migração e fechamento; demais serviços usam interface, não escrevem diretamente no DataStore. Não ativar vendas.

## MINI-004 / #22 — Ações e fila
- Roteador de ação única para RemoteEvent e ProximityPrompt. Validar tipos, whitelist/IDs, valor finito, sessão Ready, personagem vivo, distância calculada no servidor, limite de taxa por ação e jogador, estado/ocupação. Nunca aceitar preço, XP, moedas, posição ou resultado do cliente.
- Transações sem yield na região crítica, check saldo/slots, uma recompensa por token autorizado; replays não geram ganhos. Enviar snapshot público limitado ao próprio jogador; mensagens claras; liberar estado em timeout/saída.
- Fila PvP: Idle → Queued → Matched → Fighting → Finished/Cancelled → Idle. Cancelamento voluntário, sair da zona/desconectar/morrer; expiração proposta 30s, revalidação nos dois lados antes de emparelhar. Um jogador/clone por fila, snapshot de nível/atributos no match, não trocar classe/slot no combate.
- Match inicial diferença de nível até 8 (baseline); exigir poder comparável; tolerância inicial ±20% do índice derivado de status, calibrar em QA. Sem recompensa por cancelamento antes de iniciar, nem partidas repetidas para farm. Proposta: máximo 2 partidas recompensadas com mesmo par em janela móvel de 30 minutos; restantes amistosas sem recompensa e sinalizadas antes da partida. Reentrada não deve permitir contornar limite no escopo testado; risco multi-servidor tratado antes de PvP público; desabilitar premiação PvP se não houver integridade. Não publicar.

## Casos e gates
| ID | Resultado requerido |
|---|---|
| F1-01 | Migrar perfil v1/v2 mantendo saldo, XP, slots, missão e diário; versão desconhecida/futura não sobrescrita |
| F1-02 | Duas sessões disputam mesmo perfil: só owner pode gravar; expirado recuperável sem save antigo sobrescrever |
| F1-03 | Autosave, saída e shutdown concorrentes: revisão não retrocede; erro e retry não duplicam |
| F1-04 | Falha na leitura/API, saída durante load/avatar, perda do lock: sem gravar defaults nem perfil órfão |
| F1-05 | Reentrar depois de save OK mantém valores; conferir backup e namespace |
| F1-06 | Payload inválido/NaN/spam/fora de distância/sem Ready/slot 99: zero mutações, saída limpa |
| F1-07 | Compra de slot simultânea, presente duplicado, repetição de reward: saldo consistente e concessão única |
| F1-08 | PvP válido, cancelamento, timeout, saída, morte, nível fora da tolerância, rematch limite/reentrada: fila liberada, prêmio correto |

#21 gate F1-01–05; #22 gate F1-06–08 + regressão dos anteriores. Evidência de 2 clientes, testes de falha e concorrência em namespace DEV; P0 de dados e fraude deve ser corrigido. Testes ainda pendentes. Propostas de 30s, ±20%, 2/30min são ajustes iniciais, não código ou valores finais.
