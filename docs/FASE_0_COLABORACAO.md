# Fase 0 — Guia de organização da equipe e preparação técnica

**Missão:** PIG-002 (#2) · **Estado:** equipe de três confirmada, acessos ainda não configurados · **Data:** 15/12/2026.

## 1. O que já existe
- Repositório público [WanderleyMPJR/pig-panic](https://github.com/WanderleyMPJR/pig-panic).
- Branch principal `main`, guia AGENTS.md, plano de produto com 16 Issues.
- Código/experiência Roblox ainda não criado. Não há confirmação de acesso ao Studio neste ambiente.

## 2. Equipe de três integrantes e papéis propostos
| Frente | Responsabilidade | Primeira missão |
|---|---|---|
| Produto e integração | Coordenar decisões, revisar e integrar scripts, demonstrar protótipo | PIG-001 / PIG-002 |
| Arte e mapa | Construir Fazenda, base, obstáculos e modelos autorais | PIG-003 |
| Programação gameplay | Dados, treino, coleta e IA do guardião | PIG-004 / PIG-005 |
| UI e economia | HUD, clareza de controles e balanceamento | PIG-004 e PIG-011 |
| QA e comunidade | Testes, reproduzir bugs, feedback sem coletar dados pessoais | PIG-003 / PIG-004 e PIG-014 |

A equipe inicial de três integrantes foi confirmada em 15/12/2026. Proposta: combinar Produto+QA, Programação, Arte+UI. A atribuição individual será acordada conforme interesse e disponibilidade. Rodízio é incentivado. Não atribuir cargos definitivos sem a concordância de cada participante. Manter identificadores das contas e acordos financeiros fora do repositório público.

A reunião inicial deve decidir: responsáveis de cada frente, disponibilidade, titularidade do jogo, titularidade do código/arte, despesas autorizadas e eventual repartição de resultado. Não escolher automaticamente licença ou divisão de receita.

## 3. GitHub: preparar e testar
1. Cada colaborador usa sua própria conta GitHub elegível, sem compartilhar credenciais.
2. O proprietário abre o repositório > Settings > Collaborators > Add people. Convida as contas confirmadas pela equipe, uma por vez; cada membro aceita o convite.
3. Quem participa apenas de testes não precisa de permissão de escrita no GitHub. Repositório público permite leitura; não expor dados pessoais, segredos ou material que não deva ser divulgado.
4. Configurar, se disponível no plano do GitHub, regra para `main`: revisão de PR, proibir force push e exclusão. Verificar que a regra está ativa; se indisponível, equipe combina não dar push direto.
5. Cada colaborador abre a Issue combinada, cria branch da main com nome `feat/pig-003-fazenda`, `art/pig-009-pigs` ou semelhante, cria mudanças pequenas e abre PR.
6. O integrador verifica critérios de aceite e aplica no Studio apenas conteúdo revisado. A equipe testa antes de merge. Nenhuma alteração de jogo em produção é autorizada nesta fase.

Teste de acesso inicial: cada participante autorizado consegue abrir o repo, ler o plano, localizar Issue, criar uma branch e abrir PR de teste para sua tarefa. Confirmar que testadores sem escrita não receberam privilégios extras. Não compartilhar credenciais nem exigir instalação de CLI; GitHub Desktop/CLI podem ser adicionados conforme aprendizado.

## 4. Roblox Studio: organizar ambiente privado
- Definir proprietário/uma comunidade Roblox com os responsáveis e verificar regras de colaboração do Roblox. Não criar grupo pago ou publicar jogo de produção nesta fase sem aprovação.
- No Studio, criar experiência nova de desenvolvimento usando Baseplate, nome provisório `ROUBE UM PIG! - DEV`; salvar/publicar como experiência privada (não aberta ao público).
- Em experiência pessoal, usar colaboração no Studio para convidar contas confirmadas como Edit ou Play de acordo com sua função. Para jogo de comunidade, gerir edição por papéis autorizados no Creator Hub.
- A colaboração Team Create usa verificação de idade e regras de compatibilidade entre faixas. Efetuar somente os procedimentos oficiais; quando necessário, responsáveis avaliam as autorizações apropriadas. Não burlar verificações. O proprietário precisa seguir as regras da plataforma também.
- Conceder Edit apenas a quem desenvolve e Play aos testadores quando aplicável. Não conceder Owner nem acesso financeiro à equipe toda.
- Verificar com as contas reais: abrir o DEV, entrar em sessão colaborativa, adicionar um objeto de teste em área reservada, salvar, testar com dois clientes e confirmar que usuário apenas Play não consegue editar.
- Manter backup/checkpoints; reservar áreas ou módulos por integrante. Não criar produtos de Robux reais nem compartilhar IDs/tokens de acesso.

**Fontes oficiais:** [Colaboração Roblox](https://create.roblox.com/docs/projects/collaboration), [Convidar colaboradores GitHub](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository). Consultar regras atuais na hora de configurar.

## 5. Modelo técnico escolhido para a primeira fase (proposta)
Evitar complexidade inicial: Roblox Studio para mundo, objetos e Team Create; GitHub para código Luau, documentação, Issues e revisão. Rojo/sincronização automática fica para depois, quando a equipe dominar Git e definir dono de cada artefato.

Mapa/árvore esperada para PIG-003/PIG-004 (proposta; ainda não implementada):
```
Workspace
  Zones/Farm
  Bases
  SpawnLocations
ReplicatedStorage
  Shared/Config
  Remotes
ServerScriptService
  Services/PlayerData
  Bootstrap
ServerStorage
  PigTemplates
StarterGui
  HUD
StarterPlayer
  StarterPlayerScripts/Controllers
```

GitHub: módulos em `src/shared`, `src/server`, `src/client`, manual de integração em `docs/`. Um integrador define a correspondência dos scripts entre GitHub e Studio e evita sobrescrever o mundo do Team Create. Nenhum script de compra real até beta.

Primeiras dependências: PIG-003 (Fazenda e spawn) e PIG-004 (PlayerData/HUD) são F1. PIG-005 a PIG-008 só depois da fundação aceita. Seguir o roadmap canônico F0–F9 em docs/PLANO_E_PROMPTS.md; o protótipo interno será a Fazenda, e o MVP inclui o Deserto.

## 6. Rotina de trabalho
- Uma tarefa pequena por pessoa e vez; discussão de 15 min para decidir o que será feito no próximo encontro.
- PR: objetivo, alterações, passos de teste, resultado, limitações e pequeno vídeo/captura quando possível.
- No final de cada encontro: demonstrar a versão jogável, registrar bug com passos de reprodução e decidir a tarefa seguinte.
- Nunca considerar teste de Studio executado só porque o código está no GitHub.

## 7. Gate de Fase 0 / PIG-002
- [x] Repositório, documentação e backlog existentes.
- [x] Fluxo de papéis, branches, revisão e teste descrito.
- [x] Guias de preparação do Studio e integração definidos.
- [x] Confirmar equipe de três integrantes (nomes e perfis não divulgados neste repositório público).
- [ ] Confirmar papéis e responsáveis.
- [ ] Definir titularidade da experiência e autorização dos responsáveis.
- [ ] Convidar contas GitHub confirmadas e testar acesso.
- [ ] Criar experiência privada de DEV no Studio e testar Team Create.
- [ ] Aprovar a revisão e integrar documentos.

**Não confundir o guia com execução.** Não foram enviados convites, criados grupos Roblox, alteradas permissões, publicado jogo ou executado teste do Studio nesta missão.