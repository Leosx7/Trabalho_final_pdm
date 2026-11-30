import 'package:flutter/material.dart';
import '../models/ficha.dart';
import '../utils/tema.dart';
import 'components/componentes.dart';

class TreinosView extends StatefulWidget {
  const TreinosView({super.key});

  @override
  State<TreinosView> createState() => _TreinosViewState();
}

class _TreinosViewState extends State<TreinosView> {
  final List<Ficha> fichas = [];
  static const dias = [
    'Segunda-feira', 'Terça-feira', 'Quarta-feira',
    'Quinta-feira', 'Sexta-feira', 'Sábado', 'Domingo',
  ];

  @override
  Widget build(BuildContext context) {
    return ConteudoPagina(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Meus treinos',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
          const Text('Suas fichas da semana',
              style: TextStyle(color: textoSecundario)),
          const SizedBox(height: 20),
          if (fichas.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.fitness_center, size: 44, color: verdePrincipal),
                    SizedBox(height: 12),
                    Text('Nenhuma ficha cadastrada.'),
                  ],
                ),
              ),
            ),
          for (final ficha in fichas)
            Card(
              child: ListTile(
                leading: const Icon(Icons.fitness_center, color: verdePrincipal),
                title: Text(ficha.titulo),
                subtitle: Text('${ficha.grupo}\n${dias[ficha.diaSemana - 1]} • ${ficha.exercicios.length} exercícios'),
                isThreeLine: true,
              ),
            ),
        ],
      ),
    );
  }
}
