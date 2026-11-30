import 'package:flutter/material.dart';
import '../controllers/treino_controller.dart';
import '../models/ficha.dart';
import '../utils/tema.dart';
import 'components/componentes.dart';

class TreinosView extends StatefulWidget {
  const TreinosView({super.key});

  @override
  State<TreinosView> createState() => _TreinosViewState();
}

class _TreinosViewState extends State<TreinosView> {
  final controller = TreinoController();

  Future<void> novaFicha() async {
    final chave = GlobalKey<FormState>();
    String titulo = '';
    String grupo = '';
    int dia = DateTime.now().weekday;

    final salvar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nova ficha'),
        scrollable: true,
        content: Form(
          key: chave,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: const InputDecoration(labelText: 'Título'),
                maxLength: 80,
                onSaved: (valor) => titulo = valor!.trim(),
                validator: (valor) => (valor ?? '').trim().isEmpty
                    ? 'Informe o título.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Grupo muscular'),
                maxLength: 80,
                onSaved: (valor) => grupo = valor!.trim(),
                validator: (valor) => (valor ?? '').trim().isEmpty
                    ? 'Informe o grupo muscular.' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: dia,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Dia da semana'),
                items: List.generate(7, (i) => DropdownMenuItem(
                  value: i + 1, child: Text(TreinoController.dias[i]),
                )),
                onChanged: (valor) { if (valor != null) dia = valor; },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              if (chave.currentState!.validate()) {
                chave.currentState!.save();
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (salvar == true && mounted) {
      setState(() => controller.criarFicha(titulo, grupo, dia));
    }
  }

  Future<void> excluirFicha(Ficha ficha) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir ficha?'),
        content: Text('Deseja excluir "${ficha.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      setState(() => controller.excluirFicha(ficha.id));
    }
  }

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
          if (controller.fichas.isEmpty)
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
          for (final ficha in controller.fichas)
            Card(
              child: ListTile(
                leading: const Icon(Icons.fitness_center, color: verdePrincipal),
                title: Text(ficha.titulo),
                subtitle: Text('${ficha.grupo}\n${TreinoController.dias[ficha.diaSemana - 1]} • ${ficha.exercicios.length} exercícios'),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'Excluir ficha',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => excluirFicha(ficha),
                ),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: novaFicha,
            icon: const Icon(Icons.add),
            label: const Text('Nova ficha'),
          ),
          const SizedBox(height: 12),
          const Text('Prévia: as fichas ficam salvas apenas durante esta sessão.',
              style: TextStyle(color: textoSecundario)),
        ],
      ),
    );
  }
}
