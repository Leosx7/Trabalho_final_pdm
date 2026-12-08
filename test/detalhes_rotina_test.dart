import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/models/exercicio.dart';
import 'package:treino_em_dia/models/sessao_exercicio.dart';
import 'package:treino_em_dia/models/refeicao.dart';
import 'package:treino_em_dia/models/ficha.dart';
import 'package:treino_em_dia/controllers/detalhes_rotina_controller.dart';

void main() {
  const plano = Exercicio(id:'e',nome:'Supino',series:2,repeticoes:10,carga:40,incremento:2);
  SessaoExercicio sessao(List<SerieRealizada> series,{bool tecnica = true}) =>
    SessaoExercicio(id:'s',fichaId:'f',exercicioId:'e',nome:'Supino',dataMs:1,
      seriesMeta:2,repsMeta:10,cargaMeta:40,series:series,tecnicaOk:tecnica);
  test('Progressão depende das séries reais e da técnica',() {
    final completa = sessao([const SerieRealizada(1,10,40),const SerieRealizada(2,10,40)]);
    expect(completa.sugerir(plano),42);
    expect(sessao([const SerieRealizada(1,10,40)]).sugerir(plano),isNull);
    expect(sessao([const SerieRealizada(1,10,40),const SerieRealizada(2,9,40)]).sugerir(plano),isNull);
    expect(sessao(completa.series,tecnica:false).sugerir(plano),isNull);
    expect(SessaoExercicio.fromMap('s',completa.toMap()).sugerir(plano),42);
  });
  test('Dados antigos permanecem legíveis',() {
    final e = Exercicio.fromMap({'id':'e','nome':'Remada','series':3,'repeticoes':12,'carga':20});
    expect(e.descanso,60); expect(e.incremento,0); expect(e.ultimaCarga,isNull);
    final f = Ficha.fromMap('f',{'titulo':'A','grupo':'Costas','diaSemana':1,'exercicios':[e.toMap()]});
    expect(f.objetivo,''); expect(f.exercicios.single.nome,'Remada');
    final r = Refeicao(id:'r',tipo:'Almoço',horario:DateTime(2026,12,2),alimentos:'Arroz');
    final antigo = r.toMap()..remove('itens')..remove('aguaMl')..remove('consumida');
    expect(Refeicao.fromMap('r',antigo).consumida,isTrue);
    expect(Refeicao.fromMap('r',antigo).alimentos,'Arroz');
  });
  test('Validação dos novos campos',() {
    expect(DetalhesRotinaController.incremento('-1'),isNotNull);
    expect(DetalhesRotinaController.inteiro('0',min:0,max:10000),isNull);
    expect(DetalhesRotinaController.inteiro('10001',min:0,max:10000),isNotNull);
  });
}
