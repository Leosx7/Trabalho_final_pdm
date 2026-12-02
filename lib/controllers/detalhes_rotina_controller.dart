import '../models/refeicao.dart';
import 'rotina_controller.dart';

class DetalhesRotinaController {
  static String? inteiro(String? valor, {required int min, required int max, bool opcional = false}) {
    final v = valor?.trim() ?? '';
    if (opcional && v.isEmpty) return null;
    final n = int.tryParse(v);
    return n == null || n < min || n > max ? 'Informe um inteiro entre $min e $max.' : null;
  }
  static String? textoOpcional(String? valor, {int max = 500}) =>
    (valor?.trim().length ?? 0) > max ? 'Use até $max caracteres.' : null;
  static String? incremento(String? valor) {
    final n = RotinaController.numero(valor);
    return n == null || !n.isFinite || n < 0 || n > 100 ? 'Informe um valor entre 0 e 100 kg.' : null;
  }
  // Uma linha por alimento; quantidade livre após | (g, ml, unidade etc.).
  static List<ItemAlimentar> itens(String texto) => texto.split('\n')
    .where((linha) => linha.trim().isNotEmpty).map((linha) {
      final p = linha.split('|');
      return ItemAlimentar(p.first.trim(), p.skip(1).join('|').trim());
    }).toList();
  static String? validarItens(String? texto) {
    final lista = itens(texto ?? '');
    if (lista.isEmpty || lista.length > 30 || lista.any((i) => i.nome.isEmpty ||
      i.nome.length > 1000 || i.quantidade.length > 80)) return 'Informe de 1 a 30 alimentos válidos.';
    if (lista.map((i) => i.descricao).join(', ').length > 1000) return 'Use até 1000 caracteres no total.';
    return null;
  }
}
