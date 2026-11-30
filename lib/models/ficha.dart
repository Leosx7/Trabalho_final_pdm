import 'exercicio.dart';

class Ficha {
  final String id;
  final String titulo;
  final String grupo;
  final int diaSemana;
  final List<Exercicio> exercicios;

  const Ficha({
    required this.id,
    required this.titulo,
    required this.grupo,
    required this.diaSemana,
    this.exercicios = const [],
  });
}
