import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/exercicio.dart';
import '../models/ficha.dart';
import '../models/refeicao.dart';

// Os registros são separados pelo UID autenticado.
class RotinaService {
  final String uid;
  final FirebaseFirestore db;
  RotinaService(this.uid, {FirebaseFirestore? firestore})
      : db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _fichas =>
      db.collection('usuarios').doc(uid).collection('fichas');
  CollectionReference<Map<String, dynamic>> get _refeicoes =>
      db.collection('usuarios').doc(uid).collection('refeicoes');
  String novoIdExercicio() => _fichas.doc().id;

  Stream<List<Ficha>> observarFichas() => _fichas.orderBy('diaSemana').snapshots()
      .map((s) => s.docs.map((d) => Ficha.fromMap(d.id, d.data())).toList());
  Stream<Ficha?> observarFicha(String id) => _fichas.doc(id).snapshots()
      .map((d) => d.exists ? Ficha.fromMap(d.id, d.data()!) : null);

  Future<String> criarFicha(String titulo, String grupo, int dia) async {
    final doc = _fichas.doc();
    await doc.set(Ficha(id: doc.id, titulo: titulo, grupo: grupo, diaSemana: dia).toMap());
    return doc.id;
  }
  Future<void> editarFicha(String id, String titulo, String grupo, int dia) =>
      _fichas.doc(id).update({'titulo': titulo, 'grupo': grupo, 'diaSemana': dia});
  Future<void> excluirFicha(String id) => _fichas.doc(id).delete();

  Future<void> salvarExercicio(String fichaId, Exercicio novo, {required bool editar}) async {
    final ref = _fichas.doc(fichaId);
    await db.runTransaction((tx) async {
      final d = await tx.get(ref);
      if (!d.exists) throw StateError('Ficha ausente');
      final lista = Ficha.fromMap(d.id, d.data()!).exercicios.toList();
      final i = lista.indexWhere((e) => e.id == novo.id);
      if (editar) {
        if (i < 0) throw StateError('Exercício ausente');
        lista[i] = novo;
      } else {
        if (lista.length >= 60 || i >= 0) throw StateError('Limite ou ID duplicado');
        lista.add(novo);
      }
      tx.update(ref, {'exercicios': lista.map((e) => e.toMap()).toList()});
    });
  }
  Future<void> excluirExercicio(String fichaId, String id) async {
    final ref = _fichas.doc(fichaId);
    await db.runTransaction((tx) async {
      final d = await tx.get(ref);
      if (!d.exists) throw StateError('Ficha ausente');
      final lista = Ficha.fromMap(d.id, d.data()!).exercicios.where((e) => e.id != id);
      tx.update(ref, {'exercicios': lista.map((e) => e.toMap()).toList()});
    });
  }

  Stream<List<Refeicao>> observarRefeicoes(DateTime dia) {
    final inicio = DateTime(dia.year, dia.month, dia.day);
    final fim = DateTime(dia.year, dia.month, dia.day + 1);
    return _refeicoes.where('horario', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('horario', isLessThan: Timestamp.fromDate(fim)).orderBy('horario').snapshots()
        .map((s) => s.docs.map((d) => Refeicao.fromMap(d.id, d.data())).toList());
  }
  Future<void> salvarRefeicao(Refeicao refeicao) async {
    if (refeicao.id.isEmpty) {
      await _refeicoes.add(refeicao.toMap());
    } else {
      await _refeicoes.doc(refeicao.id).update(refeicao.toMap());
    }
  }
  Future<void> excluirRefeicao(String id) => _refeicoes.doc(id).delete();
}
