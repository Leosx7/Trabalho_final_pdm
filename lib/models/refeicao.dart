import 'package:cloud_firestore/cloud_firestore.dart';

class Refeicao {
  final String id, tipo, alimentos;
  final DateTime horario;
  const Refeicao({required this.id, required this.tipo,
    required this.horario, required this.alimentos});

  factory Refeicao.fromMap(String id, Map<String, dynamic> dados) => Refeicao(
    id: id, tipo: dados['tipo'] as String,
    horario: (dados['horario'] as Timestamp).toDate(), alimentos: dados['alimentos'] as String,
  );
  Map<String, dynamic> toMap() => {
    'tipo': tipo, 'horario': Timestamp.fromDate(horario), 'alimentos': alimentos,
  };
}
