import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/exercicio.dart';
import '../models/ficha.dart';
import '../models/refeicao.dart';
import '../models/sessao_exercicio.dart';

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
  CollectionReference<Map<String, dynamic>> get _sessoes =>
      db.collection('usuarios').doc(uid).collection('sessoesExercicio');
  String novoIdSessao() => _sessoes.doc().id;
  String novoIdExercicio() => _fichas.doc().id;

  Stream<List<Ficha>> observarFichas() => _fichas.orderBy('diaSemana').snapshots()
      .map((s) => s.docs.map((d) => Ficha.fromMap(d.id, d.data())).toList());
  Stream<Ficha?> observarFicha(String id) => _fichas.doc(id).snapshots()
      .map((d) => d.exists ? Ficha.fromMap(d.id, d.data()!) : null);

  Future<String> criarFicha(String titulo, String grupo, int dia, {String objetivo = '', int minutos = 0}) async {
    final doc = _fichas.doc();
    await doc.set(Ficha(id: doc.id, titulo: titulo, grupo: grupo, diaSemana: dia, objetivo: objetivo, minutos: minutos).toMap());
    return doc.id;
  }
  Future<void> editarFicha(String id, String titulo, String grupo, int dia, {String objetivo = '', int minutos = 0}) =>
      _fichas.doc(id).update({'titulo': titulo, 'grupo': grupo, 'diaSemana': dia, 'objetivo': objetivo, 'minutos': minutos});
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
        lista[i] = novo.comRegistro(lista[i]);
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

  Stream<List<SessaoExercicio>> observarHistorico(String fichaId, String exercicioId) =>
    _sessoes.where('exercicioId', isEqualTo: exercicioId).snapshots().map((s) {
      final lista = s.docs.map((d) => SessaoExercicio.fromMap(d.id, d.data()))
        .where((r) => r.fichaId == fichaId).toList();
      lista.sort((a,b) => b.dataMs.compareTo(a.dataMs));
      return lista;
    });

  Future<void> registrarSessao(SessaoExercicio sessao) async {
    final ref = _fichas.doc(sessao.fichaId);
    final registro = _sessoes.doc(sessao.id);
    await db.runTransaction((tx) async {
      final d = await tx.get(ref);
      final existente = await tx.get(registro);
      if (existente.exists) return;
      if (!d.exists) throw StateError('Ficha ausente');
      final lista = Ficha.fromMap(d.id, d.data()!).exercicios.toList();
      final i = lista.indexWhere((e) => e.id == sessao.exercicioId);
      if (i < 0) throw StateError('Exercício ausente');
      final e = lista[i];
      if (sessao.series.isEmpty || sessao.series.length > e.series ||
          sessao.series.map((s) => s.numero).toSet().length != sessao.series.length ||
          sessao.series.any((s) => s.numero < 1 || s.numero > e.series || s.repeticoes < 1 ||
            s.repeticoes > 1000 || !s.carga.isFinite || s.carga < 0 || s.carga > 2000) ||
          e.series != sessao.seriesMeta || e.repeticoes != sessao.repsMeta || e.carga != sessao.cargaMeta) {
        throw StateError('Plano alterado ou sessão inválida');
      }
      tx.set(registro, sessao.toMap());
      if (sessao.dataMs >= (e.ultimaSessaoMs ?? 0)) {
        final mapas = lista.map((e) => e.toMap()).toList();
        mapas[i].addAll({'ultimaCarga': sessao.menorCarga,
          'ultimaSessaoMs': sessao.dataMs, 'ultimoCompleto': sessao.completa});
        tx.update(ref, {'exercicios': mapas});
      }
    });
  }

  Future<void> aplicarProgressao(String fichaId, String exercicioId, String sessaoId) async {
    final ref = _fichas.doc(fichaId);
    await db.runTransaction((tx) async {
      final d = await tx.get(ref);
      final r = await tx.get(_sessoes.doc(sessaoId));
      if (!d.exists || !r.exists) throw StateError('Registro ausente');
      final lista = Ficha.fromMap(d.id, d.data()!).exercicios;
      final i = lista.indexWhere((e) => e.id == exercicioId);
      if (i < 0) throw StateError('Exercício ausente');
      final sessao = SessaoExercicio.fromMap(r.id, r.data()!);
      final e = lista[i];
      final meta = sessao.sugerir(e);
      if (sessao.fichaId != fichaId || sessao.exercicioId != exercicioId ||
        sessao.dataMs != e.ultimaSessaoMs || meta == null) throw StateError('Meta indisponível');
      final mapas = lista.map((e) => e.toMap()).toList();
      mapas[i]['carga'] = meta;
      tx.update(ref, {'exercicios': mapas});
    });
  }

  Future<void> marcarConsumida(String id, bool valor) =>
    _refeicoes.doc(id).update({'consumida': valor});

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
