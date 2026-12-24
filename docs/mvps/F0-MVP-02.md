# F0 · MVP 0.2 — Reproduzir o protótipo
Issue #20 (P0), depende de #19 concluída. Planejamento apenas, execução não iniciada.

**Roteiro operacional da primeira sessão:** [MVP 0.2 — jornada, mapa, ledger de economia, tarefas e testes reproduzíveis](F0-MVP-02-ROTEIRO.md). Complemento documental #35.

## Entrega
Ambiente DEV descartável e isolado; demonstrar baseline importada e identificar falhas reais. Não consertar a arquitetura no mesmo escopo: abrir bug/tarefas F1; nenhuma publicação pública, dinheiro real ou uso de dados de produção.

### Pré-condições
Roblox Studio disponível; responsável permite criar cópia local de DEV; backup; branch. Ler auditoria, README original e Config. Conferir que arquivos/instalador correspondem ao commit. Escolher importação manual Command Bar em Baseplate limpa OU Rojo, não ambos. Se o teste de persistência exigir experiência DEV publicada, solicitar autorização específica para publicação privada e habilitar acesso de teste isolado; até lá, testar sessão local sem alegar persistência. Usar namespace DEV distinto, não TYMM_PlayerData_v1 de produção. VIP_PASS_ID=0.

### Plano de execução quando disponível
1. Criar Baseplate limpo e cópia; abrir em edição; revisar efeitos do instalador; importar somente no DEV. Verificar ReplicatedStorage/MiniMeShared/Config, ServerScriptService/MiniMeServer, StarterPlayer/StarterPlayerScripts/MiniMeClient. Validar remotes e mundo quando rodar.
2. Play local: campus, HUD, Mini-Me visual com avatar/fallback e seguir/respawn. Estado inicial nível 1, 5 em FOR/VEL/INT/DEF, 100 moedas, 1 clone gratuito.
3. Treinar nas quatro estações. Default +1 atributo até 200, +12 XP, +5 moedas, intervalo mínimo 3,5s; XP para próximo nível 30+18×L, N50 máximo. Contabilizar bônus de missão separadamente, conferir saldo.
4. Testar seleção, classes (5), mudança gratuita N1–4 e 75 moedas N5+, segundo e terceiro Mini-Me 250 e 750 (3 máximo), atributos independentes. Missões Train3, Level3, PvEWin, Unlock2 (30/50/75/100); presente 30 uma vez ao dia UTC.
5. Arena PvE simulada (35/35 vitória, 10/15 derrota em moedas/XP); PvP simulado com dois clientes (60/35 e 15/15), fila, cancelamento, distância e saída. Conhecer limitações A03/A05; não chamar combate de ativo.
6. QA: mobile, reentrada, erros de avatar e carga; registrar falhas de save/concorrência e HUD em issues existentes. Persistência apenas em ambiente DEV autorizado/isolado. Não tocar em outros projetos.

## Casos e aceite
| ID | Caso / esperado | Evidência |
|---|---|---|
| F0-01 | Instalação limpa sem erro crítico, 3 paths/objetos presentes | Árvore e Output |
| F0-02 | Avatar ou fallback aparece, segue e não impede movimento; respawn estável | Captura e observações |
| F0-03 | 4 treinos pontuam conforme valores e respectivo atributo; longe/spam rejeitado | Saldo/XP antes/depois, 2 clientes |
| F0-04 | Nível, classes, slots e missões; saldo insuficiente ou 4º clone rejeitado; diário repetido não paga | Checklist e contas |
| F0-05 | PvE/PvP legítimos; registrar comportamento ao sair da fila e empate | 2 clientes, Output |
| F0-06 | HUD tocável/recolhível onde possível; sem acesso fora da área | Emulador + real quando disponível |
| F0-07 | Salvar/reentrar em DEV isolado; falha nunca grava defaults; se bloqueado, registrar | Evidência de sessão ou bloqueio formal |

Gate: instalação reproduzível e loop básico avaliado, problemas documentados sem mascarar. Se persistência não puder ser testada, marcar bloqueada e manter pendência para F1; sem acesso a 2 jogadores, gate permanece pendente. Nenhum teste realizado neste planejamento. Próxima etapa #21 após decisão do gate.
