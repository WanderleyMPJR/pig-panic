# F5 · Beta 0.6 — Performance, telemetria e estabilidade
Issue #29 (P0), após #27/#28 e regressões F1–F3. Beta fechada DEV, sem compras reais e sem divulgação pública. Para convidar usuários ou publicar DEV privado, autorização separada.

## Trabalho planejado
- Perfil de desempenho em 1, 5 e 15 usuários/simulações, com 1 e 3 Mini-Mes por jogador; cenários de campus, treino, arena, corrida, dormitório. Dispositivos reais acordados (PC e celular de desempenho básico/mediano); emulador complementa, não substitui hardware. Medir FPS/frame time, memória, latência de ações, tempo de avatar e log/erros por sessão. Usar cache/template por jogador, pooling e distância/LOD para seguidores; se necessário, renderização visual no cliente sem authority de economia. Não aumentar máximo de clones antes de medir.
- Medidas de desenvolvimento propostas: mediana ≥30 FPS em celular básico no cenário acordado; p95 de feedback visual de ação ≤500ms em conexão estável (registrar rede/dispositivo); sem crescimento contínuo de memória pós-aquecimento em 30 min; sem crash/erro crítico; revisar limites com hardware real. São metas, não números medidos nem garantias.
- Teste de integridade: concorrência, save/restore, desconexões, queda/API indisponível, reentrada, spam e repetição; restaurar snapshot DEV e confirmar migração. Zero perda/duplicação nos casos reproduzíveis, P0 corrigido.
- Telemetria mínima, agregada, conforme políticas vigentes: eventos onboarding_clone, first_train_complete, first_arena_complete, second_mini_unlock, session_end, training_completed, match_completed, error_category. Medir tempo até primeiro treino e PvE/2º clone, conclusão, sessões e D1/D7 por coorte (não incluir nomes, chat, contatos, conteúdo de perfil ou ID de acesso em relatório público). Definir janelas consistentes: D1/D7 = fração de novos participantes que retornam no dia 1/7 após primeira sessão, reportar amostra e período; não estimar D7 antes de maturação.
- Rodadas propostas com 5–10 convidados primeiro e 10–20 depois se autorizadas, feedback curto voluntário: entendeu? parte favorita? frustração? bug? Não coletar informação pessoal de menores. Não usar ranking social ou manipulação para reter.
- Planejar rollback: backup DEV antes de mudanças, compatibilidade de esquema, regressão da versão estável, desligar funcionalidade problemática sem apagar dados, registrar versão, owner e critérios.

## Gate
| Caso | Evidência necessária |
|---|---|
| F5-01 | Medição 1/5/15 clientes; 30 min, tabela FPS/memória/latência e dispositivo; limitações se carga indisponível |
| F5-02 | Jogabilidade e HUD em pelo menos um PC e um celular real alvo; teste de touch e baixo desempenho |
| F5-03 | Regressão de F1: concorrência, leitura ruim, retries, migração, save e fila; nenhuma falha P0 conhecida |
| F5-04 | Todos os loops gratuitos completos, logs e bugs triados; sem bloqueio crítico; telemetria não coleta dados desnecessários |
| F5-05 | Piloto feedback medido e amostra declarada; métricas D1/D7 somente quando houver janela e coorte; plano de ação para retenção (sem meta de retorno inventada) |
| F5-06 | Backup/rollback DEV testado, lista de bugs pendentes com responsável, aprovação técnica do gate |

Manter fechado até P0 corrigidos, todos os testes mínimos e critérios essenciais aprovados; P1 que bloqueia fluxo deve corrigir. P2 registrar com prioridade. Publicação/custos e preços continuam não autorizados.
