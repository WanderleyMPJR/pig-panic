# TRAIN YOUR MINI-ME — Murilo Studio

Jogo original Roblox: treine versões em miniatura do seu avatar, evolua classes e atributos, dispute desafios com amigos e personalize suas miniaturas.

**Nome técnico do repositório (legado):** pig-panic. **Projeto vigente:** TRAIN YOUR MINI-ME, escolhido em 17/12/2026. O histórico ROUBE UM PIG! foi preservado, mas suas tarefas não são o plano ativo.

## Estado
Baseline de código v0.2 importada do projeto fornecido; revisão estática feita, ainda sem execução verificada em Roblox Studio. Não publicar em produção nem habilitar Robux.

## Leia primeiro
- [Roadmap e especificação atual](docs/MINI_ME_ROADMAP.md)
- [Planos detalhados dos MVPs e gates de aprovação](docs/mvps/README.md)
- [Ficha de evidência futura de testes](docs/mvps/EVIDENCIAS.md)
- [Auditoria técnica e checklist de teste](docs/MINI_ME_AUDITORIA_V02.md)
- [AGENTS.md](AGENTS.md)
- [Backlog MINI](https://github.com/WanderleyMPJR/pig-panic/issues?q=is%3Aissue+MINI-)
- [Instruções originais do pacote v0.2](docs/baseline-v02/README.md)

## Estrutura
- src/Config.luau: ajustes de gameplay.
- src/Server.server.luau: lógica de servidor.
- src/Client.client.luau: HUD.
- default.project.json: configuração Rojo.
- INSTALAR_NO_COMMAND_BAR.lua: instalador do pacote; substitui scripts, só ambiente DEV descartável.
- docs/baseline-v02/: documentos originais do pacote.

## Primeira missão
Migração #19 integrada no PR #32. Em 24/12/2026 o responsável definiu planejamento sem Studio: preparar e revisar os planos dos MVPs (#33), sem alterar o código ou simular testes. Depois, com Studio disponível, iniciar #20 (baseline DEV com dois clientes). As issues #20–#31 permanecem abertas até implementação e evidência. Sem publicação, compras ou permissões sem autorização específica.
