import 'package:cloud_firestore/cloud_firestore.dart';

class ItemAlimentar {
  final String nome, quantidade;
  const ItemAlimentar(this.nome, this.quantidade);
  factory ItemAlimentar.fromMap(Map<String,dynamic> d) =>
    ItemAlimentar(d['nome'] as String, d['quantidade'] as String? ?? '');
  Map<String,dynamic> toMap() => {'nome': nome, 'quantidade': quantidade};
  String get descricao => quantidade.isEmpty ? nome : '$nome ($quantidade)';
}

class Refeicao {
  final String id, tipo, alimentos, observacoes;
  final DateTime horario;
  final int aguaMl;
  final int? calorias;
  final bool consumida;
  final List<ItemAlimentar> itens;
  const Refeicao({required this.id, required this.tipo,
    required this.horario, required this.alimentos, this.observacoes = '',
    this.aguaMl = 0, this.calorias, this.consumida = true, this.itens = const []});

  factory Refeicao.fromMap(String id, Map<String, dynamic> dados) => Refeicao(
    id: id, tipo: dados['tipo'] as String,
    horario: (dados['horario'] as Timestamp).toDate(), alimentos: dados['alimentos'] as String,
    observacoes: dados['observacoes'] as String? ?? '',
    aguaMl: (dados['aguaMl'] as num?)?.toInt() ?? 0,
    calorias: (dados['calorias'] as num?)?.toInt(),
    consumida: dados['consumida'] as bool? ?? true,
    itens: (dados['itens'] as List? ?? []).map((e) => ItemAlimentar.fromMap(Map<String,dynamic>.from(e as Map))).toList(),
  );
  Map<String, dynamic> toMap() => {
    'tipo': tipo, 'horario': Timestamp.fromDate(horario), 'alimentos': alimentos,
    'observacoes': observacoes, 'aguaMl': aguaMl, 'calorias': calorias,
    'consumida': consumida, 'itens': itens.map((e) => e.toMap()).toList(),
  };
}
