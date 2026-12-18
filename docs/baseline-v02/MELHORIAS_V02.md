# Expansao jogavel v0.2 - resumo tecnico

A versao v0.2 preserva a base v0.1 e adiciona no codigo: (1) quatro missoes de iniciante que concedem moedas uma unica vez, (2) um presente diario opcional de 30 moedas, sem streak, (3) um relatorio textual de ate 12 rodadas da arena, (4) autosave periodico a cada 180 segundos, (5) progresso de missoes serializado no perfil. O contrato de perfil passa a Version=2, mantendo o mesmo DataStore e migrando campos ausentes. O instalador substitui os tres scripts MiniMe por seus novos conteudos.

**Nao implementado:** duelos animados, controle manual do Mini-Me, pathfinding, habilidades ativas, novas zonas completas, combate por equipes, compras via Developer Products, recibos idempotentes, session locking. A expensao e prototipo, nao pronto para operacao comercial.

## Como instalar

1. Faca uma copia do seu projeto existente; idealmente teste a versao em um jogo separado.
2. Abra Roblox Studio e execute integralmente `INSTALAR_NO_COMMAND_BAR.lua` na Command Bar em **modo de edicao**.
3. Verifique os tres scripts criados: `ReplicatedStorage/MiniMeShared/Config`, `ServerScriptService/MiniMeServer` e `StarterPlayer/StarterPlayerScripts/MiniMeClient`.
4. Teste com 1 jogador: treino, quatro missoes, presente diario, batalha, relatorio; teste com 2 jogadores: fila PvP.
5. Teste persistencia com copia publicada e API Services adequados. Confira Output e nao use dados de producao sem backup.

## Riscos e cautelas

- O simulador de arena retorna um resultado rapido, sem avatar na arena e sem golpes animados. O relatorio e uma descricao do calculo, nao um replay visual.
- Autosave de 180 segundos reduz perda de progresso, mas ainda **nao impede conflito entre servidores**. Antes de vender Developer Products, implemente session locking e recibos idempotentes.
- Nao existem compras pagas aleatorias neste pacote.
- O progresso de missões e recompensas sera preservado quando o DataStore estiver acessivel.
- O projeto **nao foi testado no cliente Roblox Studio** neste ambiente; teste com jogadores reais e corrija possiveis falhas.
