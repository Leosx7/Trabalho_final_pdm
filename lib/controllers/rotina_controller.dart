class RotinaController {
  static const dias = ['Segunda-feira', 'Terça-feira', 'Quarta-feira',
    'Quinta-feira', 'Sexta-feira', 'Sábado', 'Domingo'];
  static const tipos = ['Café da manhã', 'Almoço', 'Lanche', 'Jantar', 'Outra'];

  static String? texto(String? valor, {int max = 80}) {
    final v = valor?.trim() ?? '';
    if (v.isEmpty) return 'Preencha este campo.';
    if (v.length > max) return 'Use no máximo $max caracteres.';
    return null;
  }
  static String? inteiro(String? valor) {
    final n = int.tryParse(valor?.trim() ?? '');
    if (n == null || n < 1 || n > 1000) return 'Informe um inteiro entre 1 e 1000.';
    return null;
  }
  static double? numero(String? valor) => double.tryParse((valor ?? '').trim().replaceAll(',', '.'));
  static String? carga(String? valor) {
    final n = numero(valor);
    if (n == null || !n.isFinite || n < 0 || n > 2000) return 'Informe uma carga de 0 a 2000 kg.';
    return null;
  }
}
