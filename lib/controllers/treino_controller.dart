import '../models/ficha.dart';

class TreinoController {
  final List<Ficha> fichas = [];
  int _proximoId = 1;

  static const dias = [
    'Segunda-feira', 'Terça-feira', 'Quarta-feira',
    'Quinta-feira', 'Sexta-feira', 'Sábado', 'Domingo',
  ];

  void criarFicha(String titulo, String grupo, int diaSemana) {
    final nome = titulo.trim();
    final muscular = grupo.trim();
    if (nome.isEmpty || muscular.isEmpty || diaSemana < 1 || diaSemana > 7) {
      throw ArgumentError('Dados da ficha inválidos.');
    }
    fichas.add(Ficha(
      id: (_proximoId++).toString(),
      titulo: nome,
      grupo: muscular,
      diaSemana: diaSemana,
    ));
  }

  void excluirFicha(String id) {
    fichas.removeWhere((ficha) => ficha.id == id);
  }
}
