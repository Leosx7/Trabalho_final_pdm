import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/controllers/treino_controller.dart';

void main() {
  test('Cria e exclui fichas locais', () {
    final controller = TreinoController();
    controller.criarFicha('Treino A', 'Peito', 1);
    controller.criarFicha('Treino B', 'Costas', 2);
    expect(controller.fichas.length, 2);
    expect(controller.fichas.first.exercicios, isEmpty);
    controller.excluirFicha(controller.fichas.first.id);
    expect(controller.fichas.single.titulo, 'Treino B');
  });

  test('Rejeita ficha inválida', () {
    final controller = TreinoController();
    expect(() => controller.criarFicha(' ', 'Peito', 1), throwsArgumentError);
    expect(() => controller.criarFicha('Treino A', 'Peito', 8), throwsArgumentError);
    expect(controller.fichas, isEmpty);
  });
}
