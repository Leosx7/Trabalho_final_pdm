import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/controllers/rotina_controller.dart';
import 'package:treino_em_dia/models/exercicio.dart';
import 'package:treino_em_dia/models/ficha.dart';

void main() {
  test('Valida nome, repetições e carga', () {
    expect(RotinaController.texto(' '), isNotNull);
    expect(RotinaController.inteiro('0'), isNotNull);
    expect(RotinaController.inteiro('10'), isNull);
    expect(RotinaController.carga('NaN'), isNotNull);
    expect(RotinaController.carga('-5'), isNotNull);
    expect(RotinaController.numero('12,5'), 12.5);
  });
  test('Ficha preserva os dados dos exercícios', () {
    const e = Exercicio(id: 'e1', nome: 'Remada', series: 3, repeticoes: 12, carga: 30);
    const ficha = Ficha(id: 'f1', titulo: 'Treino B', grupo: 'Costas', diaSemana: 3, exercicios: [e]);
    final copia = Ficha.fromMap('f1', ficha.toMap());
    expect(copia.exercicios.single.nome, 'Remada');
    expect(copia.exercicios.single.carga, 30);
    expect(copia.diaSemana, 3);
  });
}
