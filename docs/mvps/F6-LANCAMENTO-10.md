# F6 · v1.0 — Loja cosmética, preparação e lançamento condicionado
Issues #30 (P0) e #31 (P1); depende de F5 #29 aprovado. #31 depois de #30 tecnicamente aprovada. Plano não autoriza publicação, compra real, alteração de permissões, cadastro de produto ou gasto.

## #30 — Loja
Catálogo transparente, núcleo gratuito, preços de teste já propostos no roadmap:
| Produto | Robux hipotéticos | Efeito |
|---|---:|---|
| Emotes | 39 | animações sociais |
| Trilha de corrida | 59 | efeito visual, não altera velocidade |
| Skin de classe | 79 | vestuário cosmético |
| VIP visual | 99 | brilho/visual, sem stats |
| Tema do dormitório | 149 | decoração visual fixa |

Preferir passes/itens cosméticos permanentes de posse verificável onde plataforma permitir. Consumíveis e Developer Products fora do MVP comercial inicial salvo autorização específica e implementação de recibos segura. Não vender aumento de poder, moeda que compra vantagem, sorteios ou caixas pagas; sem falsa urgência, pop-ups após derrota ou acesso obrigatório. Nenhuma promessa de receita.
- UI: nome, imagem de asset próprio, efeito exato, moeda distinta, preço retornado pela plataforma (verificar documentação atual e regras regionais/etárias), posse, confirmação oficial, estados comprando/cancelado/falhou/possuído/equipado; fechar facilmente. Sem ID real ou venda na fase de plano.
- Servidor valida catálogo e posse pelo serviço oficial, idempotência de grant, não confia em evento de UI. Reconectar mantém benefício; não conceder em cancelamento; lidar com API indisponível e retry. Caso consumível seja aprovado futuramente, recibo persistido por identificador único, respeitar contrato atual da API, transação atômica e conciliação; não entregar por resultado do cliente. Testar em ambiente autorizado sem cobrar usuário; comprovante/ID de acesso não público.
- Manter Config.VIP_PASS_ID=0 até aprovação explícita. Política de privacidade, moderação e informação de compra coerentes; confirmar regras Roblox vigentes antes de publicar. Preços não finais.

## #31 — Lançamento e operação
1. Nome oficial/descrição PT e EN honesta com funções reais; ícone original que destaca clone e 3 miniaturas de gameplay real, sem marcas ou arte alheia. Sem prometer funcionalidades não concluídas; música só própria/legitimamente autorizada se disponível.
2. Conferir controles, acessibilidade, conteúdo e classificação etária, filtros quando houver texto, moderação/denúncia, segurança, documentação de dados e feedback, store compliance atual. Nenhum acesso admin novo nem exposição de informação pessoal.
3. Checklist de regressão: instalação, salvar, recarregar, economia gratuita, PvE/PvP, quatro treinos, cidade/chefe/quarto, compras cosméticas (ambiente autorizado), PC/mobile e carga. Nenhuma meta de visão 2.0 (5 clones, todos os biomas, 3 técnicas por classe, ranking) deve constar como funcional se não existir.
4. Planejar lançamento escalonado; DEV separado de produção e backup validado, rollback de versão/feature flag sem apagar compras ou progresso. Se falha P0, suspender atividade afetada, investigar, comunicar e retestar.
5. Responsável aprova publicação e habilitação de produtos em etapas separadas; revisar titularidade, licença, repartição e acesso com a equipe e responsáveis, sem alterações de conta nesta etapa. Definir operação e suporte, sem prometer ganhos.
6. Primeiras semanas: acompanhar feedback e dados agregados, erros, funil, D1/D7, tempos de sessão e economia; ajustar defeitos antes de ampliar catálogo. Marketing pago somente após autorização e dados reais de retenção; não orçar aqui.

## Gate
| Caso | Resultado esperado |
|---|---|
| F6-01 | Itens com descrição e preço corretos; cancelar/falhar não concede; posse válida concede uma vez e mantém ao reentrar |
| F6-02 | Compra duplicada, falha de serviço e reconciliação não geram perda/duplicação; teste de recibo se consumível autorizado |
| F6-03 | Jogador gratuito acessa todo loop e desempenho competitivo equivalente; nenhum item pago aleatório |
| F6-04 | Conteúdo/arte/texto original, descrição real, classificação/moderação e políticas conferidas na data de lançamento |
| F6-05 | Beta e regressões aprovadas, backup e rollback testados, atendimento e responsável definidos |
| F6-06 | Autorização explícita de publicação e de vendas reais, confirmação de ambiente/conta e decisão registrada; sem autorização não executar |

#30 somente fecha depois de validação técnica e autorização adequada conforme atividade. #31 não fecha pelo plano; publicar apenas com toda checklist e autorização específica; até então baseline dev continua sem venda. 
