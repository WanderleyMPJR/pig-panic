# Checklist de QA e publicação — Train Your Mini-Me

## Funcionamento básico no Roblox Studio

- [ ] Instalar usando `INSTALAR_NO_COMMAND_BAR.lua` em projeto Baseplate limpo no modo de EDIÇÃO.
- [ ] Verificar árvore: `ReplicatedStorage > MiniMeShared > Config`, `ServerScriptService > MiniMeServer`, `StarterPlayerScripts > MiniMeClient`.
- [ ] Clicar Play, observar o campus e cinco plataformas coloridas (quatro estações + lab) e duas arenas.
- [ ] Ver um Mini-Me com aparência do avatar ou visual padrão se API de avatar falhar.
- [ ] Testar estação de FORÇA: +1 atributo, +12 XP, +5 Coins, sem ganhar recursos repetindo antes de 3,5 s.
- [ ] Tentar clicar Treinar do outro lado do mapa: servidor rejeita, sem ganhar nada.
- [ ] Trocar para Ninja, Mago, Tanque e Cientista; mudar o nome na etiqueta do clone.
- [ ] Ganhar moedas e criar Mini-Me nº2 no laboratório: preço 250 e clone aparece; nº3 por 750.
- [ ] Selecionar Mini-Me 2, treinar e verificar atributos/XP independentes do Mini-Me 1.
- [ ] Desafiar robô PvE e verificar moedas/XP conforme vitória ou derrota.
- [ ] Testar PvP no servidor com 2 jogadores, níveis semelhantes; ambos ganham resultado coerente.
- [ ] Testar como o sistema se comporta ao sair no meio da fila PvP ou batalha.
- [ ] Testar UI no modo de emulação de tela de celular e rolagem até as últimas opções.
- [ ] Se DataStore inativo: observar alerta claro no HUD e **não confundir progresso de sessão com progresso salvo**.

## Persistência e segurança

- [ ] Publicar uma versão de TESTES e habilitar acesso aos serviços de API do Studio para teste.
- [ ] Confirmar que Coins, Wins, classes, Mini-Mes, níveis, XP e atributos continuam após sair e voltar.
- [ ] Simular erro de DataStore e verificar modo offline; confirmar que dados antigos não são substituídos por dados vazios.
- [ ] Testar valores indevidos em RemoteEvent: classe desconhecida, slot 99, treino de longe, spam de 100 chamadas por segundo.
- [ ] Antes de abrir para público: **adicionar autosave periódico e session locking** para impedir perda e conflito de saves entre servidores.
- [ ] Antes de aceitar qualquer Developer Product: implementar ProcessReceipt/BindReceiptHandler com idempotência e persistência de entrega, conforme guia atual do Roblox.
- [ ] Testar 3 Mini-Mes para 6–10 usuários simultâneos; otimizar se houver lag no celular.

## Loja

- [ ] Criar um Game Pass próprio de VIP no Creator Dashboard (Monetization > Passes).
- [ ] Configurar o preço no Roblox (não é definido pelo script); obter ID verdadeiro.
- [ ] Inserir em `Config.VIP_PASS_ID` e publicar/testar.
- [ ] Verificar que o servidor consulta `UserOwnsGamePassAsync` antes de conceder o brilho VIP.
- [ ] Testar compra cancelada: nenhuma recompensa concedida.
- [ ] Rever padrões de comunidade, questionário de conteúdo, restrições por idade/região e regras de aleatoriedade paga.

## Critérios de produção

Este pacote é um **MVP não testado no Studio pelo autor deste pacote**. Antes do lançamento público, realizar uma rodada de QA no dispositivo real, otimizar clones R15 e completar a infraestrutura de salvamento. Evitar vender itens ou prometer resultados até confirmar entregas seguras e dados persistentes.
