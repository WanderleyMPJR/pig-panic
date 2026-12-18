> **HISTÓRICO — DESCONTINUADO EM 17/12/2026.** O projeto ativo é TRAIN YOUR MINI-ME. Consulte [MINI_ME_ROADMAP.md](MINI_ME_ROADMAP.md). Não executar as missões PIG.

# Murilo Studio — ROUBE UM PIG!
## Plano de produto, colaboração, desenvolvimento e monetização
**Versão:** 0.1 | **Data:** 15/12/2026 | **Status:** planejamento; repositório público criado, jogo ainda não implementado.

## 1. Decisões iniciais e posicionamento
- Nome de trabalho: **ROUBE UM PIG!**. Alternativas para votação: **PIG PANIC!**, **PIG RUN: Fuga do Chiqueiro**, **MONSTER PIG: A GRANDE FUGA**. Validar nomes no Roblox, GitHub e pesquisa de marcas antes de publicar; não há garantia de disponibilidade. Testar apelo BR e internacional, pronúncia, ícone e miniatura. Nome técnico sugerido do repositório: `pig-panic` (provisório).
- Proposta: simulator 3D colorido multiplayer com porcos monstruosos originais, resgate arriscado, perseguições de guardiões, treino de velocidade e coleção viva em bases. A mecânica-chave será **fugir com o espólio e usar habilidades complementares**, não reproduzir mapas, personagens, arte, nomes ou interface de outros jogos.
- Público inicial: jogadores de simulator e coleção; classificação e configurações de publicação adequadas conforme conteúdo real do jogo. Violência cartunesca sem sangue.
- Princípio de produto: divertido sem pagar, primeiros 60–120 segundos com ação, evolução compreensível, recompensas transparentes, monetização somente opcional.

## 2. Pesquisa e hipóteses de mercado
A retrospectiva oficial do Roblox de 2026 (15/12/2026) coloca Brookhaven RP, Steal An Egg, 99 Nights in the Forest, Blox Fruits e Adopt Me! como top cinco por horas jogadas. Steal An Egg chegou a mais de 14 milhões de simultâneos; títulos de velocidade e fuga também atingiram picos expressivos. A palavra shawarma obteve mais de 56 milhões de buscas; isso comprova força de tendências, não que o termo seja adequado para este jogo. Não há dados públicos confiáveis de receita líquida individual.
No recorte de Top Earning dos últimos sete dias consultado em 15/12/2026 (Trendwatch), RIVALS, Blox Fruits, Anime Adventures, Anime Pixel Legends, Adopt Me!, Pet Simulator 99!, Fisch, Snipe For Animals, Dandy's World e Steal An Egg lideravam. Rankings mudam; não representam faturamento publicado.

| Aprendizado | Aplicação original |
|---|---|
| Coleção de criaturas e progressão | Catálogo de porcos, bases vivas e descobertas de habilidades |
| Jogos de velocidade/fuga | Guardiões com comportamento previsível mas variado; rotas alternativas |
| Co-op e sobrevivência | Um jogador distrai o guardião, outro carrega o resgate; ambos recebem recompensa justa |
| RPG e evolução | Equipamentos desbloqueáveis com moeda interna e desafios de habilidade |
| Personalização social | Base, roupas, efeitos de corrida e emotes próprios |
| Busca e descoberta | Nome compreensível, miniaturas de situações reais, descrições PT/EN; testar sem usar marcas alheias ou palavras irrelevantes |

## 3. Loop principal (MVP)
1. Spawn na base segura: velocidade inicial 10, moeda interna zero, 3 espaços de exposição.
2. Treinar na esteira ou por desafios curtos para aumentar velocidade (progressão limitada por balanceamento; sem crescimento infinito descontrolado).
3. Entrar em área de risco; selecionar ovo ou porco disponível no ambiente NPC, não de outro jogador no MVP.
4. Interagir com ProximityPrompt validado no servidor; alerta inicia a perseguição. O item carregado reduz levemente mobilidade. Guardião usa PathfindingService + estados patrulha, alerta, perseguição, busca, retorno. Obstáculos, caminhos e esconderijos originais.
5. Se capturado: devolução do item à origem, retorno à base, sem perda de porcos já adquiridos, sem oferta paga de resgate.
6. Se escapar: depositar o item, chocar ovo gratuitamente ou alojar porco resgatado; aumentar renda por segundo somente enquanto o jogo estiver ativo inicialmente.
7. Usar moedas para melhorar esteiras, expandir base, abrir áreas, adquirir cosméticos gratuitos; repetir com novos desafios.
8. Co-op beta: compartilhar recompensa por participação real, sem duplicar itens; missões em dupla e placas de recordes justas. PvP e roubo entre jogadores fora do MVP; só avaliar modo opt-in com regras antiabuso e proteção de compras.

### Regiões
| Região | Versão | Ameaça/obstáculo original | Visual |
|---|---|---|---|
| Fazenda | MVP | Guardião aríete; porteiras, palheiros | Verde, madeira, amanhecer |
| Deserto | MVP | Escavador; areia móvel e passagens | Ocre, ruínas, cactos |
| Gelo | v0.2 | Predador de gelo; piso escorregadio | Azul, cristais, neve |
| Vulcão | v0.3 | Sentinela de lava; passarelas em movimento | Laranja, rochas negras |
| Dimensão Cósmica | v0.4 | Vigia cósmico; gravidade e portais | Roxo, estrelas, neon |

### Catálogo inicial e economia (hipóteses a testar)
6 raridades: Comum, Raro, Épico, Lendário, Mítico, Secreto. Cada área terá ao menos 6 criaturas originais, uma por raridade no MVP de cada bioma. Exemplo Fazenda:
| Nome | Raridade | Chance do ovo gratuito | Moedas/s iniciais | Visual/habilidade |
|---|---|---:|---:|---|
| Pipo de Palha | Comum | 55% | 1 | Porquinho de feno, orelhas enormes |
| Trovão do Milho | Raro | 25% | 3 | Chifres de milho, rastro amarelo |
| Tratorino | Épico | 12% | 7 | Corpo mecânico e rodas decorativas |
| Javali Solar | Lendário | 6% | 15 | Armadura de cobre e sol na testa |
| Cogumelo Titã | Mítico | 1,8% | 32 | Plantas luminosas, patas gigantes |
| Espantalho Cósmico | Secreto | 0,2% | 70 | Sombra estelar, capa de palha |

Os percentuais somam 100%; valores são apenas ponto de partida. Deserto: Escaravelhinho, Areião, Cacturso, Escorpig, Esfingão, Miragem Viva (arte e nomes originais sujeitos à revisão). Não vender ovos aleatórios ou boosts de sorte por Robux. Moeda da progressão não poderá ser adquirida com Robux na primeira versão. Repetidos podem ficar na coleção ou ser convertidos por valor fixo em moeda interna; nunca apagar item comprado. Sem negociações de dinheiro real entre jogadores.

### Progressão de teste
Velocidade 10 inicial; esteira básica +0,2 por segundo de treino ativo com limite por nível; esteira melhorada +0,4 e avançada +0,6. Exemplo: nível 1 grátis, nível 2 por 150 moedas, nível 3 por 500. Fazenda aberta; Deserto por 1.000 moedas e 3 resgates. Valores não definitivos: medir tempo até a primeira recompensa e ajustar. Rebirth (v0.2): reinicia velocidade/upgrade e parte da moeda mediante confirmação; preserva criaturas já coletadas, cosméticos e compras; concede título cosmético + bônus pequeno definido no servidor. Nunca resetar dados pagos sem consentimento.

## 4. LOJA — escopo detalhado
### A. Loja de moedas do jogo (gratuita)
| Item | Preço inicial (moedas) | Benefício | Versão |
|---|---:|---|---|
| Esteira nível 2 | 150 | +0,4/s treino limitado por nível | MVP |
| Esteira nível 3 | 500 | +0,6/s treino limitado por nível | MVP |
| Espaço extra de exposição | 300 | 1 espaço; máximo gratuito 8 | MVP |
| Portão Deserto | 1.000 + 3 resgates | Abre área permanente | MVP |
| Pintura madeira verde | 80 | Aparência da base | MVP |
| Trilha de poeira | 200 | Efeito visual sem vantagem | v0.2 |
| Mochila esportiva | 250 | Cosmético visível | v0.2 |
| Treino especial | 100 | Desafio curto com recompensa fixa; não reduz habilidade alheia | v0.2 |

### B. Loja de Robux (opcional; implantação após teste do MVP)
| Produto | Preço indicativo (Robux) | Tipo | Benefício |
|---|---:|---|---|
| Skin Pig Neon | 49 | Game Pass | Aparência específica, conhecida antes da compra |
| Efeito de corrida Arco-íris | 79 | Game Pass | Efeito visual permanente |
| Tema Base Galáctica | 149 | Game Pass | Decoração da base |
| Passe VIP Estilo | 299 | Game Pass | Placa VIP, decoração, emote e cor exclusivos, sem vantagem de fuga |
| Vitrine extra cosmética | 99 | Game Pass | Mais exposição visual; não aumenta renda/slots produtivos |
| Comemoração de confete | 19 | Developer Product | Efeito audiovisual de duração explícita, repetível e não obrigatório |
| Servidor privado | 99/mês | Private Server | Sessão particular para amigos, se elegível |

Preços são hipóteses, não compromisso comercial. Respeitar preços regionais da plataforma; exibir preço retornado pela API, não valor fixo enganoso. Não usar pop-ups invasivos, pressão após derrota, caixas aleatórias pagas, countdown falso, pay-to-win nem perda de compras. Não vender moeda usada em ovos. Nunca prometer renda.

### Interface da loja
- Botão Loja na HUD, três abas: Treino & Base (moeda), Cosméticos (moeda/Robux identificados), Servidor/VIP (Robux). Filtro por item disponível/possuído. Visual próprio, legível no mobile.
- Cada card mostra imagem original, nome, moeda, preço real, efeito, duração (se houver) e botão Comprar/Equipar. Confirmações claras; estados Comprando, Compra cancelada, Compra concluída, Saldo insuficiente, Já possuído.
- Não bloquear a tela, fechar facilmente, não abrir oferta automaticamente quando o jogador perde. Benefícios explicados de forma direta.
- Garantir que compras e concessões sejam validadas no servidor. MarketplaceService: PromptGamePassPurchase, UserOwnsGamePassAsync e ProcessReceipt para Developer Products (idempotente, PurchaseId persistido; não entregar pelo cliente ou por evento de encerramento da janela). Testes em ambiente separado. IDs são placeholders até configurar no Creator Hub. Não ativar venda real antes de revisar a política e testar com IDs de teste.

## 5. Fases de implementação e critérios de aprovação
Estimativa inicial: 6–8 semanas para equipe iniciante em dedicação parcial; depende de aprendizagem e escopo. Cada fase termina em versão jogável demonstrável. Sem pressa para publicar.

| Fase | Entrega | Aceite |
|---|---|---|
| F0 — identidade e organização | Votação de nome; proposta; funções; grupo Roblox; repositório público e documentação | Nome de trabalho definido, acessos mínimos, todos sabem sua função; direitos e receitas combinados com responsáveis |
| F1 — fundação | Luau, projeto Studio, módulo de configuração, mapa cinza, HUD, servidor autoritativo | 2 jogadores entram; HUD mostra números corretos; reset/spawn funcional; controles PC/mobile |
| F2 — primeiro ciclo | Fazenda, treino, coleta, guardião, retorno, hatch gratuito, renda | Um jogador completa o ciclo sem ajuda em até 2 min; perder item não duplica, nem apaga itens anteriores; guardião para na zona segura |
| F3 — catálogo/base | 6 pigs Fazenda (+6 no Deserto), base 3 slots, inventário, desbloqueio segunda área, loja gratuita | Saldo não fica negativo; animais e raridades consistentes; duas áreas jogáveis; item duplicado não aparece |
| F4 — persistência e segurança | DataStoreService com esquema versionado, UpdateAsync, retries, autosave, BindToClose; validação/rate limit de RemoteEvents | Reconectar conserva saldo/pigs; falha de load não sobrescreve progresso; duas sessões concorrentes não perdem dados; testes anti-exploit |
| F5 — polimento e co-op alfa | Animação, áudio licenciado, UI mobile, rota em dupla, 20–30 minutos de conteúdo | 2–6 amigos concluem partidas sem travamento; tutorial curto; registrar feedback e falhas |
| F6 — beta fechado | Testes em dispositivos diferentes; métricas de onboarding, D1/D7, duração, conclusão, co-play | 20–50 testadores por rodada (alvo, não condição rígida); sem bug crítico; repetir testes; avaliar retorno real sem pressão |
| F7 — monetização | Produtos cosméticos conhecidos, loja opcional, recibos e posse | Compras canceladas não concedem; recibo repetido não duplica; não pagantes têm todo loop; revisão parental e regras Roblox |
| F8 — lançamento | Ícone, 3 miniaturas reais, descrição PT/EN, trailer de gameplay; ambiente de produção separado | Checklist de segurança/performance, classificação correta, backups, aprovação dos responsáveis |
| F9 — operação e expansão | Gelo, Vulcão, Cósmica, rebirth, eventos cooperativos, melhoria de economia | Uma região de cada vez, com teste de impacto/retorno; só investir em tráfego quando houver retenção orgânica comprovada |

### Meta técnica de MVP
- Roblox Studio, Luau, arquitetura modular; PC/mobile primeiro; servidor controla economia, posse, velocidade, estoque, premiação e compras.
- Estrutura sugerida (adotar Rojo somente quando o grupo dominar Git; não sobrescrever mapa editado por Team Create):
```
README.md
AGENTS.md
docs/01-game-design.md
docs/02-roadmap.md
docs/03-monetization.md
docs/04-team-workflow.md
docs/05-tests.md
src/shared/Config.luau
src/shared/Types.luau
src/server/Services/{PlayerData,Training,Heist,Guard,Inventory,Economy,Zone,Shop,Purchase,Analytics}.luau
src/client/Controllers/{HUD,Inventory,Training,Shop,Effects}.luau
assets/README.md
.gitignore
```
- Studio: ReplicatedStorage/Shared e Remotes; ServerScriptService/Services; ServerStorage/PigTemplates; Workspace/Zones e Bases; StarterGui/HUD; StarterPlayerScripts/Controllers. APIs adaptadas à implementação real. Usar Attributes/CollectionService para marcar esteiras, áreas e pontos.
- Fluxo de roubo: `AVAILABLE -> RESERVED -> CARRIED -> DEPOSITED` ou `RETURNED`; exclusão mútua com id de item; distância e região checadas no servidor; limpeza em saída, morte, timeout e falha de caminho; sem confiar em posição enviada pelo cliente.
- Persistência com versão de esquema, migração, player UserId, tabela de itens com IDs únicos, economia limitada, lock de sessão/controle concorrente; evitar salvar a cada frame; falha não deve substituir progresso por defaults. Não registrar dados pessoais.
- Testes manuais e automatizados quando práticos: dois clientes; sinais repetidos; dinheiro/velocidade negativos; jogador desconecta carregando ovo; guardião preso; compra repetida; reentrada; usuário sem Robux; UI celular; latência; sessão salva; sem dados reais na beta.

## 6. Equipe: como desenvolver junto com os amigos
Não precisa baixar GitHub (o site é suficiente para tarefas e revisão). Cada pessoa usa a própria conta Roblox/GitHub quando elegível; não compartilhar senhas. Roblox Studio deve ser instalado por quem mexe no jogo. GitHub Desktop ou Git CLI são opcionais no início, úteis para quem editar scripts locais.

| Papel sugerido | Responsabilidade | Primeira tarefa |
|---|---|---|
| Líder de produto | Facilitar decisões, backlog, testar o jogo | Definir nome de trabalho e loop principal |
| Programador de gameplay | Treino, roubo, IA, interação | Script e teste primeira esteira |
| Artista/mapa | Biomas, porcos, guardiões, animações | Fazenda e modelo original do primeiro porco |
| UI/UX e economia | HUD, loja, catálogo, equilíbrio | Protótipo da HUD e loja gratuita |
| QA e comunidade | Testes, bugs, miniaturas e feedback | Plano de teste com 2 clientes e checklist de mobile |

Papéis podem ser acumulados ou rotativos. Todos devem experimentar scripting, arte e teste, sem ficar subordinados rigidamente a um só papel.

### Configurar Team Create
1. Criar grupo/comunidade própria no Roblox quando acordarem propriedade e permissões; usar ambiente de desenvolvimento privado. Alternativa inicial: experiência pessoal do líder e amizades do Roblox com permissão Editar.
2. Publicar a experiência de desenvolvimento de forma privada; abrir Studio > Colaborar, e adicionar amigos no projeto pessoal (Editar). Em jogo de grupo, administrar papéis de edição no Creator Hub; dar Jogar aos testadores que não editam. Não liberar administração financeira à equipe toda.
3. Verificar os requisitos atuais de idade e colaboração do Roblox e usar apenas os caminhos oficiais de autorização, incluindo permissões dos responsáveis quando aplicável.
4. Reservar áreas: um artista edita Fazenda, outro bioma; programador edita módulos próprios; ninguém mexe no mesmo script ao mesmo tempo sem combinar. Salvar checkpoints/versões do Studio. No fim de cada sessão, testar juntos com Test > Start Server/Players.
5. GitHub = registro de decisões, issues, scripts e versões; Studio = mapa/objetos 3D colaborativos. No MVP, designar um integrador que mantém scripts versionados e importa somente revisões aceitas, evitando que sincronização sobrescreva o mundo. Adotar Rojo depois, com ownership claro de scripts vs modelos editados no Studio.

### GitHub (repositório público criado)
- Repositório: `WanderleyMPJR/pig-panic` (nome provisório). Visibilidade pública, README inicial, sem informações pessoais, senhas, cookies, tokens, dados de jogadores, IDs de acesso ou dados financeiros. Público não significa automaticamente open source: selecionar licença só depois de decisão explícita dos criadores e responsáveis. Não publicar assets de terceiros nem ativos comerciais sem licença.
- Convidar apenas contas GitHub dos amigos para contribuir. A equipe fornece os usuários corretos diretamente ao responsável pelo repositório. Manter `main` protegida se possível, revisão por colega, branches `feat/treino`, `feat/guardiao`, `feat/loja`, `art/fazenda`, `fix/...`. Uma issue por tarefa com critério de aceitação, PR, teste e pequena demo. Usar issues/milestones e opcionalmente Project board: Backlog, Ready, Em andamento, Revisão, Teste, Concluído.
- Rotina sugerida: 2 encontros curtos por semana, 1 sessão de teste e retrospectiva; tarefa pequena (1–3h) por pessoa. Check-in: fiz / vou fazer / preciso de ajuda. Responsáveis decidem titularidade, repartição de ganhos, despesas, uso das contas e supervisão, com acordo claro antes de receita. Não usar dinheiro/cadastro dos pais sem autorização. Quem sair da equipe deve ter acesso revogado e contribuições tratadas conforme o acordo.

### Backlog inicial pronto para GitHub Issues
| ID | Título | Fase | Aceite |
|---|---|---|---|
| PIG-001 | Decidir nome e identidade visual | F0 | Votação + busca + nome de trabalho e tagline |
| PIG-002 | Configurar GitHub e Team Create | F0 | Cada membro acessa a área necessária; sem full admin |
| PIG-003 | Estruturar mapa Fazenda e spawn | F1 | Área segura, rota de risco, objetos marcados |
| PIG-004 | Implementar PlayerData e HUD | F1 | Velocidade inicial 10; saldo/inventário consistentes |
| PIG-005 | Treino com validação | F2 | Aumento controlado e sem cliente alterar velocidade |
| PIG-006 | Reserva e transporte de ovo | F2 | Um item, um portador, limpeza de estado |
| PIG-007 | IA do guardião | F2 | Persegue, captura, retorna e não invade base |
| PIG-008 | Hatch gratuito e coleção | F2 | Chances configuradas somam 100%; prêmio único no servidor |
| PIG-009 | Construir 6 pigs Fazenda | F3 | Modelos/animações/raridades originais |
| PIG-010 | Bases e renda | F3 | 3 espaços, renda fixada no servidor, capacidade respeitada |
| PIG-011 | Loja de moeda e Deserto | F3 | Compra legítima, sem saldo negativo, segunda região |
| PIG-012 | DataStore e testes de falhas | F4 | Preservação, retries, anti-dupe, recuperação |
| PIG-013 | Multiplayer/co-op e mobile | F5 | Teste de 2–6 usuários, sem vantagem paga |
| PIG-014 | Analytics e testadores | F6 | Funil registrado, bugs e reteste |
| PIG-015 | Loja de Robux e recibos | F7 | Posse/ProcessReceipt verificados e cancelamento correto |
| PIG-016 | Preparar lançamento | F8 | Ícone, screenshots, descrição e aprovação de responsáveis |

## 7. Crescimento e modelo econômico
Por retenção, verificar B0 (entrada), tutorial, primeiro treino, primeiro resgate, primeiro ovo, primeiro upgrade e abertura do Deserto. Registrar tempo até o primeiro resgate, abandono nos primeiros 60/180 s, retorno D1 e D7, sessão média, dias de jogo com amigos, uso da loja, conversão, receita por usuário ativo e por comprador. Metas próprias preliminares: 70% dos participantes de teste conseguem resgatar em até 2 min; zero duplicações/bugs críticos; medir D1/D7 por coorte, comparar com benchmarks do Creator Analytics quando disponíveis. Não extrapolar retorno de amigos para mercado. Publicidade só após sinais positivos.

Modelo padrão DevEx: US$0,0038 por Robux ganho; taxa especial de US$0,0054 para compras elegíveis de adultos verificados nos EUA em jogos elegíveis, não assumir no orçamento. Robux comprados não são automaticamente sacáveis; exige 30.000 Earned Robux, idade mínima 13 e demais condições. Considerar 70% de repasse como hipótese para vendas próprias de passes/produtos no jogo e dólar de referência ~R$5,79 no dia 15/12/2026. Antes de despesas, câmbio bancário, tributos e divisão:
| Vendas brutas em Robux/mês | Robux ganhos estimados | R$ aproximados |
|---:|---:|---:|
| 20.000 | 14.000 | 308 (sem atingir mínimo sozinho) |
| 100.000 | 70.000 | 1.540 |
| 500.000 | 350.000 | 7.701 |
| 1.000.000 | 700.000 | 15.401 |
Não são previsões; receita depende de audiência, compras, elegibilidade, política e câmbio. Rever preços e conversão antes de gastar.

## 8. Prompt mestre pronto para Codex/assistente Roblox Studio
Copiar o texto a seguir no assistente com acesso ao projeto. Executar somente uma fase por vez. Não exigir que o assistente faça alterações no Studio se não houver conexão; nesse caso, escrever arquivos e instruções sem fingir execução.

> Você é um engenheiro de jogos Roblox/Luau colaborando com uma equipe iniciante. Crie um jogo ORIGINAL 3D multiplayer em estilo simulator, nome de trabalho ROUBE UM PIG!, com arte própria. Leia README, AGENTS.md e documentos do projeto antes de alterar arquivos. Não reproduza jogos existentes, personagens, interfaces, mapas, ativos, marcas ou texto. A primeira entrega é F1–F2: mundo Fazenda, base segura, velocidade inicial 10, HUD responsiva, esteira de treino, ovo coletável gratuito, IA guardião via PathfindingService, retorno à base e coleção. Estruture sistemas modulares com fonte de verdade no servidor e comunicação por RemoteEvents validados. Implemente a máquina de estados do objeto; um item não pode ser carregado/concedido duas vezes, nem furtos entre jogadores no MVP. Captura devolve o item e retorna o jogador sem perder a coleção. O jogador deposita ovos, choca gratuitamente e posiciona porcos para produzir dinheiro/s. Configurar 6 raridades (55%, 25%, 12%, 6%, 1,8%, 0,2% como baseline), modelos/protótipos 3D originais, renda por raridade configurável, 3 slots iniciais. Depois implementar Deserto, loja gratuita, inventário, dados persistentes e testes (F3–F4), co-op, polimento e beta. Somente após F6, implementar oferta opcional de cosméticos Robux: skin 49, efeito 79, tema 149, VIP estético 299, vitrine cosmética 99, confete fixo 19, servidor privado indicativo 99/mês; valores de teste, obter IDs/preços reais da configuração do Creator Hub. Separar moeda interna não comprável de Robux; nenhum loot aleatório pago, pop-up após derrota ou pay-to-win. Use MarketplaceService e ProcessReceipt idempotente, validação de posse, tratamento de cancelamentos e erros. DataStoreService: testes separados de produção, esquema versionado, UpdateAsync, autosave, retry, concorrência, não sobrescrever dados em falha. Proteja RemoteEvents por permissões, cooldown, tipo, distância e estado. Interface acessível, PC/mobile, mapa colorido original. Deixe as demais regiões (Gelo, Vulcão, Dimensão Cósmica) e rebirth para depois do MVP. Não faça publicação pública do jogo, aquisição paga, criação real de produtos, deploy ou mudanças de permissões sem aprovação dos responsáveis. Para cada issue: resumo, arquivos, critérios, testes, resultado e riscos. Crie branch por tarefa; não misture alterações de outros membros. Ao encerrar, mostre o que implementou, o que testou, o que ainda falta e próximos passos. Não declare sucesso sem execução validada. Se não tiver acesso ao Roblox Studio, entregue os scripts e instruções de entrada no Studio, sem inventar implementação.

### Prompt da primeira missão (para um amigo programador)
> Execute apenas PIG-005 (esteira): crie TrainingService em Luau com configuração de velocidade inicial 10; detectar jogador usando uma esteira marcada, recompensar treino somente no servidor com limite de velocidade por nível, atualizar HUD por replicação segura, parar em saída/morte/desconexão. Teste com 2 jogadores, troca de esteira e chamadas inválidas. Não mexa em loja, base, catálogo ou mapa fora da interface combinada. Abra PR e reporte evidência, impedimentos e aceites.

### Prompt da missão da loja
> Execute PIG-011: implemente somente loja de moeda interna; catálogo configurável, upgrades de esteira, espaços gratuitos de produção, desbloqueio Deserto e cosméticos. Servidor valida saldo, quantidade, pré-requisitos, preço cadastrado e repetição; nunca aceite saldo/preço vindo do cliente. HUD responsivo com abas, estados de compra e feedback. Compra falha não perde moeda; operação concorrente não duplica nem deixa saldo negativo. Prepare interface de extensão para PIG-015, mas não implemente Robux nem produtos reais nesta fase. Teste compra válida/inválida/saldo insuficiente, jogador desconectado, dispositivo móvel e 2 jogadores.

## 9. Fontes consultadas em 15/12/2026
- Roblox Replay 2026: https://about.roblox.com/pt-br/newsroom/2026/12/the-2026-roblox-replay-what-players-searched-wore-and-watched-and-what-comes-next
- Trendwatch Top Earning: https://explorer.beyondaverage.io/chart/top-earning
- Colaboração e requisitos de idade: https://create.roblox.com/docs/pt-br/projects/collaboration
- Sinais de descoberta: https://create.roblox.com/docs/discovery
- Retenção: https://create.roblox.com/docs/pt-br/production/analytics/retention
- Monetização: https://create.roblox.com/docs/monetize-experiences
- Passes: https://create.roblox.com/docs/production/monetization/passes
- Developer Products: https://create.roblox.com/docs/production/monetization/developer-products
- Regras de itens aleatórios: https://create.roblox.com/docs/production/monetization/paid-random-items
- DevEx: https://create.roblox.com/docs/pt-br/production/monetization/developer-exchange
- Cotação de referência: https://fincast.info/pt-br/pairs/usd-brl/archive

**Pendências externas:** aprovar nome e identidade, confirmar membros e acordo, configurar Roblox Studio e Team Create, implementar e testar. Este plano não representa código ou jogo já publicado.
