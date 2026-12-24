# Ficha de execução e aprovação (modelo, ainda sem evidências)
Copiar para o PR de cada issue. Não preencher como concluído sem observação.

- Issue / fase / plano / commit / branch:
- Data e versão do Studio / modo teste (solitário, servidor local, dois clientes, emulador ou dispositivo real):
- Ambiente e namespace DEV (não divulgar segredos, IDs privados ou dados de jogadores):
- Pré-condições (saldo, nível, perfil de teste, classes, estado, dispositivos):
- Tipo de caso: feliz / limites / falha / concorrência / regressão.
- Passos reproduzíveis:
- Resultado esperado:
- Resultado observado: NÃO EXECUTADO até haver evidência; marcar PASSOU / FALHOU / BLOQUEADO / NÃO APLICÁVEL, justificar.
- Output (redigir dados pessoais/segredos), captura/vídeo privado ou link autorizado, tempo/FPS/memória se aplicável:
- Bugs abertos / riscos / rollback:
- Autor, revisor independente quando disponível, responsável pela integração:

## Classificação
P0 bloqueante: perda/duplicação de progresso ou compra, exposição de dados, exploração de moeda/vantagem, jogo inacessível ou travamento crítico. P1: quebra relevante de gameplay/UX; não fechar gate se impede requisito. P2: polimento que não impede requisito, registrar e reagendar.

## Checklist de aceite por fase
- [ ] Todos os casos mínimos obrigatórios da fase com resultado observado.
- [ ] Nenhuma falha P0 de execução; P1 reavaliado com responsável.
- [ ] Regresso do loop gratuito, perfil, consumo/recompensa e touch/PC conforme fase.
- [ ] PR revisto, decisão documentada e integridade do repositório confirmada.
- [ ] Nenhuma autorização de publicação/compras implícita.

Para F0, documentar limitações existentes do protótipo, sem usá-lo em produção. Para F6, aprovação documental e técnica não substitui autorização específica do responsável para lançar ou vender. Preservar evidências em repositório somente se não expuserem dados privados; caso contrário, registrar resumo e localização em canal privado acordado.
