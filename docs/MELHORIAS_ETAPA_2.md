# Melhorias aprovadas — Treino em Dia

Somente as áreas Treinos e Refeições foram ampliadas. Sem novas abas de navegação. A autenticação, a Home e o mapa permanecem como antes.

- Fichas: objetivo e duração estimada opcionais.
- Exercícios: descanso, observações e incremento configurável (zero desativa sugestões).
- Execução: marcar séries realizadas, registrar carga e repetições reais, temporizador e anotação. Sessões parciais também podem ser salvas. O temporizador depende da execução do app em primeiro plano.
- Histórico: registros independentes por exercício e UID, comparação da menor carga das sessões completas. A meta de progressão exige todas as séries e repetições na carga planejada, técnica confirmada e confirmação explícita para alterar o plano. Não é prescrição automática.
- Refeições: alimentos em linhas individuais, quantidade livre, água, calorias opcionais manuais, observações, planejada/consumida, resumo por dia. Totais incluem apenas refeições consumidas; calorias podem estar incompletas.
- Compatibilidade: os campos novos possuem valores padrão para registros antigos, sem migração destrutiva. Alimentos antigos em texto continuam visíveis. Histórico é mantido mesmo após remover a ficha/exercício; não há ainda uma tela de arquivo para consultá-lo após exclusão.
- Regras: isolamento por UID e limites dos campos principais; itens internos de listas ainda não são validados individualmente no servidor. Antes de publicar, confira se as regras em produção possuem alterações de outros integrantes e preserve-as.

## Validação local
1. git pull origin etapa-2-treinos
2. flutter pub get
3. flutter analyze
4. flutter test
5. firebase deploy --only firestore:rules --project treino-em-dia-cf8e0 (após revisão das regras da equipe)
6. flutter run -d chrome --web-port=9100

Teste fichas antigas, criação/edição/exclusão, descanso, sessão parcial, sessão completa, confirmação da progressão, recarregamento, mudança de data no diário, refeições planejadas e consumidas, isolamento entre contas. As alterações não foram compiladas neste ambiente.
