# F4 · MVP 0.5 — Conteúdo e cooperação
Issues #27 e #28 (P2); dependem #25/#26. Podem avançar em paralelo quando contratos de perfil, ambiente/mundo e catálogo estiverem acordados. Sem troca entre jogadores, ranking global ou NPCs/biomas adicionais nesta etapa.

## #27 — Cidade Miniatura, corrida, chefe
Zona Cidade Miniatura de arte original: entrada no campus, área segura, circuito de obstáculos e pátio cooperativo. Desbloqueia ao possuir um Mini-Me N5, sem pagar. Layout modular; acesso conferido pelo servidor, sem teletransporte arbitrário. Manter campus disponível a N1. Iluminação/props próprios, rotas claras.
- Corrida: 1–4 jogadores, 60–90s, checkpoints em ordem, contagem simples, resultado por tempo validado, sem colisões que sabotem; atributo velocidade pode influenciar bônus limitado em modo treino, não vantagem paga. Proposta de recompensa: completar percurso válido 20 moedas/20 XP, bônus de primeiro lugar +10 moedas quando houver ≥2 participantes; cooldown de 60s por jogador; corrida solo permite treino sem concorrência falsa. Sem prêmio por entradas em paralelo ou repetição de evento.
- Chefe de brinquedo original (Guardião Engrenado, nome provisório): 2–4 jogadores em arena cooperativa, 3 padrões telegráficos, fase única inicial, duração máxima 3min. Ataque/defesa/apoio, chefe reage ao estado, não ao pagamento; entrada/saída limpa, proteção de espectador. Vida/tempo calibrados por quantidade de participantes na entrada. Vitória proposta 60 moedas/45 XP elegíveis; derrota válida 15/15, sem prêmio AFK/abandonar (contribuição de dano, defesa e suporte, medida no servidor). Cooldown 2min e um resultado por match. Recompensas são hipóteses, medir inflação e habilidade.
- Validar desbloqueio, entradas duplicadas, abandono, reconnect, cooperação (sem exigência de pagamento), nenhum dano a progresso. Limitar instâncias simultâneas e limpar timers/recursos.

## #28 — Dormitório e coleção
Quarto gratuito, 6 espaços decorativos (não 6 clones ativos); lógicas separadas de Slots máx 3. Pré-conjunto de 4 itens gratuitos e 6 itens por moeda de jogo, todos determinísticos. Catálogo proposto (custos iniciais a balancear):
| Item | Moedas | Tipo |
|---|---:|---|
| Tapete liso, luminária, banco, placa de boas-vindas com texto fixo | 0 (iniciais) | decoração |
| Vaso geométrico | 75 | decoração |
| Pôster Energia (arte própria) | 100 | decoração |
| Luminária prismática | 150 | decoração |
| Máscara de treino | 300 | cosmético de clone |
| Jaqueta de classe | 600 | cosmético de clone |
| Estante de troféus | 750 | decoração |

Catálogo com ID estável, preço calculado servidor, inventário por perfil e equip/unequip persistido (migração aditiva #21). Compra, equip e posicionamento autorizados somente ao dono; slots/limites. Não aceitar posição arbitrária do cliente; usar slots pré-definidos. Reembolso/duplicidade: segunda compra de item já possuído rejeitada sem custo; dono mantém item se desquipar. Visita por consentimento, padrão privado, visitante só observa; sem texto livre público não filtrado, sem importação de imagem/áudio alheio e sem venda de itens por dinheiro real. Limitar modelos, fallback visual, supervisão do responsável sobre futuras permissões.

## Testes e aceite
| Caso | Resultado esperado |
|---|---|
| F4-01 | N4 recusado, N5 libera cidade; volta ao campus; corrida solo e com 2–4 clientes verifica checkpoints, bônus e tempo |
| F4-02 | Atalho/teleporte, entrada duplicada, saída/replay/cooldown rejeitados; zero prêmio duplicado |
| F4-03 | Chefe com 2 e 4 usuários, papéis distintos; abandono/derrota/timeout/contribuição baixa têm resultado definido |
| F4-04 | Quarto grátis/6 slots, catálogo, saldo insuficiente, item repetido, equipar, reentrar e preservar |
| F4-05 | Visitante não edita, permissão padrão, avatar fallback; visual original; PC/mobile |
| F4-06 | Regressão de dados, economia, tempos, FPS e capacidade em 2–4 clientes |

#27 F4-01–03; #28 F4-04–05; ambos F4-06. A escala de 5 clones, troca e novas regiões além da cidade são backlog futuro, não promessas para lançamento.
