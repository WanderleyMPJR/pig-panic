# Auditoria estática — expansão v0.2
Data: 17/12/2026. Fonte: pacote ZIP entregue dentro do PDF Train_Your_Mini_Me_COMPLETO_PDF_COM_SCRIPTS.pdf. Sem execução em Roblox Studio ou analisador Luau neste ambiente.

## Evidências verificadas
- ZIP: 10 arquivos, teste CRC íntegro. SHA-256: 8bd29c94b569c100caff2452adb94c8224c569f9a07f136337e6535c316fe405.
- Instalador: contém 3 blocos de código que coincidem com os arquivos de src, descontados espaços/quebras externas.
- Config 44 linhas; servidor 644; cliente 262. default.project.json associa os três scripts às áreas do Studio.
- Revisão manual estática: nenhuma confirmação de build, execução, gameplay, desempenho ou salvamento real. Código importado sem correção funcional.
- O instalador substitui objetos com nomes conhecidos; executar somente em cópia privada de teste após revisão.

## Achados e prioridades
| ID | Severidade | Evidência de código | Correção / teste |
|---|---|---|---|
| A01 | P0 | src/Server.server.luau:526–534, 566–587 e 630–638: grava snapshot com UpdateAsync ignorando o valor anterior; autosave, saída e shutdown podem se sobrepor. | Lock/lease de sessão, serialização por perfil, revisões monotônicas e release condicional; teste de duas sessões e gravação concorrente. MINI-003. |
| A02 | P0 | 552–563: leitura e criação de avatar assíncronas; desconexão pode ocorrer enquanto esperam. canSave=false protege contra salvar defaults em falha de leitura, mas faltam cancelamento/retries. | Verificar sessão/jogador após operações que cedem; liberar template tardio e evitar perfil órfão; regressão de falha de load, saída durante load e avatar. MINI-003. |
| A03 | P0 | 439–483: fila PvP não cancela nem revalida presença do adversário na arena ao casar; só compara níveis, não atributos; repetição pode concentrar moedas. | Fila explícita com saída, expiração, revalidação, snapshot imutável, limites de recompensa contra adversários repetidos; testar saída, distância e replay. MINI-004. |
| A04 | P1 | 320–332 e 516–518: desbloqueio pelo ProximityPrompt não repete a verificação explícita de distância no próprio handler; remote faz a verificação em 620–622. | Mesma autorização em vias cliente/servidor; estado vivo, distância, cooldown, saldo, capacidade e bloqueio de sessão. MINI-004. |
| A05 | P1 | 365–392: empate exato devolve false, favorecendo arbitrariamente o lado direito; relatório de HP é registrado antes da cura (389–390). | Resultado separado de empate/vitória/derrota, HP consistente e regra explícita; RNG controlável em testes. MINI-005. |
| A06 | P0 produto | 418–483: luta resolve após 2–3 s automaticamente, sem ataque/defesa escolhidos. | Preservar baseline e criar engine de combate com estados, ações válidas, tempo, energia, resultado/recompensa únicos. MINI-005. |
| A07 | P1 | 305–318: treino recompensa botão repetido a cada 3,5 segundos, sem minijogo; atributos param em 200 mas pagamento continua. | Minijogos server-authoritative; decidir política ao atingir teto, balancear ganho/tempo e evitar automatização. MINI-007. |
| A08 | P1 | src/Client.client.luau:19–35, 115–125: painel fixo 370×650 com escala mínima 0,52 pode não caber em paisagens baixas e botões pequenos. | Testar mobile/PC, layout adaptado e controles touch; suporte a safe area e navegação. MINI-008. |
| A09 | P1 | Servidor 268–295 e 588–613: até 3 modelos R15 por usuário, PivotTo no servidor a ~8 Hz, replicação e colisões a medir; geração assíncrona com fallback ainda depende de API. | Simplificação por distância, atualizar visual no cliente quando viável e testar 1/5/15 jogadores; fallback verdadeiramente local se API falhar. MINI-011. |
| A10 | P0 lançamento | Config VIP_PASS_ID=0, cliente oculta botão quando 0; nenhum ProcessReceipt de produto consumível, lock e recibos ainda ausentes. | Não habilitar compras até processamento idempotente quando houver produto consumível, verificação de posse e falhas de dados; MINI-012. |

Itens positivos: config independente, economia e XP calculadas no servidor, sanitarização numérica, restrições de proximidade/cooldown em treino, estado ocupado, prêmio diário sem streak, fallback de aparência e proteção contra salvar defaults após erro de leitura. Isso não substitui teste.

## Roteiro de teste da primeira missão (MINI-002)
1. Criar experiência DEV privada nova, não usar uma de produção; tirar backup e revisar instalador. Verificar que não exista código legado conflitante.
2. No Studio modo edição, importar scripts com um único fluxo: Command Bar em cópia descartável ou Rojo conforme definição da equipe. Confirmar paths de Config/Server/Client.
3. Play: clone acompanha avatar, mapa e HUD aparecem; Output sem erro crítico. Verificar 4 estações e afastamento, evolução, moedas, missão de treino após 3 sessões.
4. Criar 2º clone ao atingir moedas; conferir custo e saldo; trocar classe e nivelar; verificar 4 missões e presente único por dia UTC.
5. Teste Server & Clients em duas sessões: ambos entram no PvP, recompensa coerente, saída cancela e não duplica.
6. Dev publicado privado com configuração de dados de teste e namespace isolado: reentrada, erro de leitura, reinício, autosave. Não testar dados reais.
7. Emulador e aparelho real: touch, HUD, sobreposição, FPS e memória. Registrar vídeos, Output, dispositivo e versão/commit.
8. Se algum teste falhar, abrir bug específico. Não marcar teste executado sem evidência do Studio.

## Referências oficiais
- https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing (lock de sessão e dados)
- https://create.roblox.com/docs/scripting/security/client-server-boundary (validar ações e ProximityPrompt)
- https://create.roblox.com/docs/studio/testing-modes (modos de teste de Studio)

**Resultado:** base promissora para protótipo, ainda não apta a produção monetizada. Nenhuma correção de código realizada nesta importação.