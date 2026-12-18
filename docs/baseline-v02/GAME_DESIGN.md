# Game Design Document — TRAIN YOUR MINI-ME
**Versão de conceito:** 1.0 | **Protótipo implementado:** 0.1 | **Público:** jogadores Roblox, em especial quem gosta de personalização, treino e arena.

## 1. Pitch

**Treine uma versão minúscula do seu próprio avatar.** Cada Mini-Me tem sua própria classe, quatro atributos, nível, XP e história de conquistas. Explore um campus de treino, desbloqueie outros clones, forme um esquadrão, desafie robôs e entre em partidas curtas contra outros treinadores. A personalização e a sensação de reconhecer o próprio avatar em miniatura são os diferenciais.

**O que o jogo NÃO deve ser:** um sistema de cliques sem objetivo, uma cópia de jogo famoso, um local onde quem paga vence automaticamente, um cassino de ovos pagos ou um simulador que exige AFK por muitas horas.

## 2. Pilares

1. **Avatar espelhado** — cada clone se parece com o próprio jogador.
2. **Progresso justo** — treinar e jogar melhora seus Mini-Mes, sem compras obrigatórias.
3. **Diversão social** — lutas, corridas, desafios e casas compartilhadas.
4. **Surpresa através das conquistas** — novas classes, aparências, animações e movimentos desbloqueados por metas claras.
5. **Sessões rápidas** — um desafio ou treino interessante em menos de 3 minutos.

## 3. Primeiro contato: experiência dos 10 minutos

| Momento | Evento | Objetivo de design |
|---|---|---|
| 0:00–0:25 | Jogador aparece no campus, Mini-Me é criado automaticamente. | Efeito “sou eu, só que pequeno”. |
| 0:25–1:15 | Tutorial aponta a primeira estação; +FOR, +12 XP e +5 moedas. | Compreender a evolução. |
| 1:15–2:30 | Teste inicial no laboratório e troca de classe gratuita. | Descobrir escolhas. |
| 2:30–4:00 | Primeiro duelo contra robô. | Experimentar risco e vitória. |
| 4:00–7:00 | Diferentes treinos; conquista de níveis e moedas. | Ver progresso tangível. |
| 7:00–10:00 | Juntar moedas para o segundo Mini-Me, testar outra classe e arena. | Dar um objetivo claro para retorno. |

**Nota:** o tutorial guiado e cenas de animação são alvos da versão 0.2; a v0.1 apresenta avisos no HUD e estações visuais.

## 4. Loop principal

`Aparecer → selecionar Mini-Me → treinar uma habilidade → receber XP/moedas → aprimorar classe → participar da arena → desbloquear outro Mini-Me → repetir com novos objetivos.`

### 4.1 Clone/avatar

- Cada Mini-Me usa o visual do avatar Roblox do dono, quando permitido/tecnicamente disponível. Fallback para visual neutro se a API de avatar falhar.
- Escala de exibição: aproximadamente **52%** da escala do modelo gerado.
- Os Mini-Mes seguem o jogador em formação sem colisão. Na v0.1, são visuais e não um sistema de pathfinding/IA de movimento ativo.
- Limite técnico do MVP: **3 Mini-Mes por jogador**.
- Visão futura: poses, idle animado, esportes, Mini-Me controlável, esquadrões 3v3/5v5, temperamentos cosméticos e casas.

### 4.2 Atributos

| Atributo | Treinamento | Efeito na arena (MVP) | Futuro |
|---|---|---|---|
| Força | Academia | Mais dano básico | Levantamento, golpes especiais |
| Velocidade | Pista | Chance de esquiva | Corridas e deslocamento |
| Inteligência | Laboratório | Dano adicional (maior para Mago) | Desafios, poderes e engenharia |
| Defesa | Dojo defensivo | Mais PV e redução de dano | Bloqueios, escudos, guardas |

Inicial: 5 em cada atributo. Treinamento bem-sucedido: **+1 no atributo +12 XP +5 moedas**, cooldown global de **3,5 s**. Atributo limitado a 200 para proteção de dados do MVP. O treino exige proximidade física de uma estação e validação no servidor.

### 4.3 Progressão

- Níveis: 1–50. XP necessário para passar do nível `L` para `L+1`: **30 + 18×L**.
- Sem perda de níveis nem penalidades permanentes por derrota.
- As classes não são escolhidas de forma aleatória; a mudança é grátis até o nível 4, depois custa 75 moedas do jogo.
- Ganho na arena: vitória dá **35 XP**, derrota dá **15 XP**.
- Nível aumenta potência na arena, independentemente do atributo treinado.
- Recomenda-se desbloquear movimentos no nível 3, 7, 12, 20 e 35 em atualizações (ainda não implementado).

### 4.4 Classes

| Classe | Papel | Bônus atuais da v0.1 | Habilidade futura |
|---|---|---|---|
| **Guerreiro** | Dano consistente | ×1,16 no ataque, 4% de esquiva base | Corte giratório |
| **Ninja** | Mobilidade/esquiva | ×1,07 no ataque, 19% esquiva base, -7% HP | Passo das sombras |
| **Mago** | Explosão mágica | ×1,05 no ataque, +dano a partir da INT, -8% HP | Bola arcana |
| **Tanque** | Resistência | ×1,35 HP, ×0,88 ataque | Provocação + muralha |
| **Cientista** | Sustentação | ×1,07 no ataque, cura pequena por rodada, 7% esquiva base | Drone de cura para aliados |

**Balanceamento:** manter taxa de vitórias próxima de 50% entre classes em duelos com níveis/atributos iguais. Fazer simulações estatísticas de centenas de duelos e ajustar multiplicadores; os números acima são pontos iniciais, não balanceamento final.

## 5. Arenas

### Arena PvE — Laboratório de Combate

- Entrar pela plataforma vermelha no mapa; um robô de treino usa uma classe aleatória e estatísticas próximas às do Mini-Me ativo.
- Duelo resolvido **pelo servidor** em até 12 trocas de ataque. Chance de esquiva, mitigação, HP e cura influenciam o vencedor. Dura 2 s de apresentação na versão 0.1.
- Recompensas: vitória **+35 moedas +35 XP**; derrota **+10 moedas +15 XP**.
- Cooldown de entrada PvE: 12 s (anti-spam). A v0.1 não tem IA animada de combate, sistema de rounds visuais ou árvore de habilidades.

### Arena PvP — Duelo de Treinadores

- Fila no mesmo servidor, plataforma roxa; jogadores com diferença de nível **até 8** podem se enfrentar.
- Uma vitória rende **+60 moedas +35 XP** e +1 vitória; derrota **+15 moedas +15 XP**.
- Partida atualmente é uma **simulação automática**, não um combate de ação. No projeto final, jogador controla movimentos e escolhe habilidades.
- Desconexão cancela a partida; a v0.1 não concede vitória por ausência do oponente nem proteção contra conluio/farm organizado.
- **Próxima versão:** matchmaking justo, arena visível, 3 habilidades ativas por classe, comando de defesa/esquiva e torcida.

### Especificação para combate ativo 1v1 (versão 0.3)

- Cada rodada: 8 segundos para escolher ataque, técnica ou defesa.
- PV derivado de defesa, nível e multiplicador de classe; energia 100 que regenera 15/turno.
- Habilidades com cooldown de 2–4 turnos; escudos, controles e cura limitados para evitar partidas infinitas.
- Server valida ação, cooldown, energia e turnos; client somente mostra efeitos.
- Replay simples do último golpe e tela de resultados em 5 segundos.
- PvP competitivo sem multiplicadores por Game Pass.

## 6. Economia

### Moedas do jogo (única moeda funcional na v0.1)

| Fonte | Ganho |
|---|---:|
| Saldo inicial | 100 |
| Treino | +5 por sessão |
| PvE vitória/derrota | +35 / +10 |
| PvP vitória/derrota | +60 / +15 |

| Gasto | Custo |
|---|---:|
| Segundo Mini-Me | 250 moedas |
| Terceiro Mini-Me | 750 moedas |
| Trocar classe no N5+ | 75 moedas |

Economia inicial: faltarão 150 moedas para comprar o segundo Mini-Me (30 treinos ou mistura de treinos + arenas). O terceiro é uma meta de médio prazo, não um requisito para acessar as arenas. Evitar inflação removendo moedas do sistema através de cosméticos opcionais comprados com moeda de jogo.

### Economia futura (proposta)

- 12–20 skins de roupas/máscaras entre 100 e 1.500 moedas.
- Decorações da casa Mini-Me entre 75 e 2.500 moedas.
- 5 conquistas com recompensas fixas (não aleatórias), por exemplo vencer 3 NPCs.
- Season Pass gratuito com missões; opcional premium *somente cosmético*.
- Vendedores cosméticos semanais, **sem falsa escassez**.

## 7. Monetização com Robux

Não há botões funcionais de Developer Products no MVP. Apenas o suporte opcional ao **Game Pass VIP cosmético** está preparado, e depende de você criar o passe e colocar um ID real no arquivo Config. Nada é automaticamente colocado à venda.

| Produto sugerido | Preço de teste | Valor entregue |
|---|---:|---|
| Mini-Me VIP cosmético | 99 Robux | Brilho dourado na versão atual |
| Pacote de emotes | 39 Robux | Animações sociais (futuro) |
| Conjunto de roupas | 79 Robux | Roupas exclusivas (futuro) |
| Decoração de dormitório | 149 Robux | Tema visual para casa (futuro) |
| Trilha de corrida | 59 Robux | Efeito visual ao correr (futuro) |

Os preços acima são **hipóteses para testes**, não os valores configurados automaticamente na plataforma. Preços finais e disponibilidade devem ser tratados pelo sistema do Roblox. Evite caixas pagas e itens de poder; se implementar aleatoriedade paga, será preciso cumprir **regras de probabilidade e restrições regionais/etárias**. Revise as políticas antes de ativar monetização.

## 8. Mapa para o MVP

- Campus central: spawn e letreiro de boas-vindas.
- Quatro estações alinhadas ao norte: Força (-54,25), Velocidade (-24,25), Inteligência (6,25), Defesa (36,25), aproximadamente no plano XZ.
- Laboratório a sudoeste, em (-52,-44), permite criar Mini-Mes.
- Arena PvE em (42,-44); arena PvP em (68,-44).
- Chão 215 × 160 studs. Elementos são blocos estilizados e sinalização básica; arte, música, iluminação e animações finais não estão no protótipo.

### Direção visual futura

- Identidade: azul-noturno, coral, verde-lima e roxo-neon, personagem Mini-Me grande na miniatura, textos curtos.
- UI: botões com ícones, barra de XP, feedback de ganho e animações de treino.
- Mobile: HUD colapsável, tamanho responsivo, ações por proximidade e controle de toque.
- Clones: apelidos moderados; não permitir upload de texto/imagens não filtrados diretamente aos outros jogadores.

## 9. Arquitectura técnica

```
ReplicatedStorage/
  MiniMeShared/Config (ModuleScript)
  MiniMeRemotes/Action (RemoteEvent, criado pelo servidor)
  MiniMeRemotes/Update (RemoteEvent, criado pelo servidor)
ServerScriptService/
  MiniMeServer (Script)
StarterPlayer/
  StarterPlayerScripts/MiniMeClient (LocalScript)
ServerStorage/
  MiniMeTemplates (criado pelo servidor)
Workspace/
  MiniMeWorld (criado pelo servidor)
  MiniMeFollowers (criado pelo servidor)
```

**Servidor**: carrega/sanitiza perfil, calcula XP e combate, aplica moedas, valida distância, ações e cooldowns, carrega avatar e cria clones, salva perfil. **Cliente**: solicita ações permitidas e renderiza HUD a partir de estado recebido. **Nunca confiar** em XP/moedas/resultado informados pelo cliente.

### Exemplo de perfil persistido

```json
{
  "Version": 1,
  "Coins": 185,
  "Wins": 2,
  "Slots": 1,
  "Active": 1,
  "Minis": [
    {"Class":"Ninja","Level":3,"XP":12,"Strength":11,"Speed":16,"Intelligence":5,"Defense":7}
  ]
}
```

A v0.1 usa `DataStoreService:GetAsync` para leitura e `UpdateAsync` para persistir o snapshot nas saídas/fechamento. Não há session locking, autosave periódico, deduplicação de recibos nem rollback avançado. **Antes de publicar monetização**, implementar sessão única por perfil, versionamento, retentativas com backoff, backups, logs operacionais e testes de concorrência. Uma falha ao carregar o perfil desliga a gravação naquela sessão para evitar sobrescrever dados existentes com o perfil padrão.

## 10. Roadmap de produção

| Etapa | Escopo | Definição de pronto |
|---|---|---|
| **v0.1 — MVP base** | Clones 3D, HUD, treino, classes, moedas, PvE/PvP simulado e salvamento | Jogável no Studio, 2 jogadores testam PvP; nenhum ganho de XP sem proximidade. |
| **v0.2 — Diversão real** | Tutorial guiado, animações e VFX, missões de treino, lobby redesenhado, personalização | 80% dos testadores conseguem completar primeira missão sem ajuda. |
| **v0.3 — Arena ativa** | Sistema de turno/ação, 3 técnicas por classe, bots com IA, arena visível, progressão de habilidades | Jogadores relatam decisões interessantes em cada luta; sem falhas de equilíbrio graves. |
| **v0.4 — Retenção social** | Casas, minijogos com clones, desafios cooperativos, cosméticos, coleção | Jogadores têm atividades além do treino solo. |
| **v0.5 — Produção** | Session locking, autosave, testes de carga, telemetria, configuração de passes e conformidade | Persistência resiliente, testes mobile e segurança aprovados. |
| **v1.0 — Lançamento** | 2 biomas, 5 classes com habilidades únicas, 20 desafios, 10 cosméticos gratuitos | Métricas e feedback sustentam o lançamento público. |

## 11. Métricas para medir depois de publicar

- **Onboarding:** % que vê seu clone em 30 s; % que conclui o primeiro treino em 2 min; % que testa uma arena em 10 min.
- **Retenção:** D1, D7 e D30 por grupo de novos usuários; evitar otimizar apenas o número de cliques.
- **Engajamento:** medianas de treinos, classes testadas, Mini-Mes criados e partidas por sessão.
- **Performance:** FPS/latência no celular com 3, 6 e 10 usuários; tempo para carregar aparência dos clones.
- **Economia:** moedas geradas/gastas por hora, tempo mediano para 2º Mini-Me, equilíbrio de vitórias PvP por classe.
- **Monetização:** conversão voluntária e satisfação com cosméticos, sem pressão e sem falsas ofertas.

## 12. Riscos e mitigação

- **Cópias de avatares lentas em mobile:** cache de templates por jogador; limite de clones; reduzir atualização da formação.
- **Arenas serem superficiais:** priorizar combate interativo na v0.3.
- **Progressão monótona:** substituir parte do treino por minijogos, circuitos e tarefas sociais.
- **Exploração de remotes:** regras de distância, cooldown e validação de moedas no servidor.
- **Falhas de salvamento:** não monetizar antes de implementar robustez e telemetria.
- **Desequilíbrio de classes:** simular duelos e aplicar ajustes por dados reais.
- **Público jovem:** comunicação clara, compras sem pressão, conteúdo apropriado e boas ferramentas de denúncia/moderação.
