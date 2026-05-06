import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class Criterio {
  final String nombre;
  final int valorMinimo;
  final int valorMaximo;

  Criterio({
    required this.nombre,
    required this.valorMinimo,
    required this.valorMaximo,
  });
}

class FormularioCriterioWidget extends StatefulWidget {
  final bool esAdministrador;

  const FormularioCriterioWidget({super.key, required this.esAdministrador});

  @override
  State<FormularioCriterioWidget> createState() => _FormularioCriterioWidgetState();
}

class _FormularioCriterioWidgetState extends State<FormularioCriterioWidget> {
  final nombreCtrl = TextEditingController();
  final minCtrl = TextEditingController(text: '0');
  final maxCtrl = TextEditingController(text: '10');
  final List<Criterio> criterios = [];
  String? criterioSeleccionado;

  @override
  void dispose() {
    nombreCtrl.dispose();
    minCtrl.dispose();
    maxCtrl.dispose();
    super.dispose();
  }

  void _guardarCriterio() {
    if (!widget.esAdministrador) return;
    final nombre = nombreCtrl.text.trim();
    final valorMin = int.tryParse(minCtrl.text) ?? 0;
    final valorMax = int.tryParse(maxCtrl.text) ?? 0;
    if (nombre.isEmpty || valorMin > valorMax) return;
    setState(() {
      criterios.add(Criterio(nombre: nombre, valorMinimo: valorMin, valorMaximo: valorMax));
      nombreCtrl.clear();
      minCtrl.text = '0';
      maxCtrl.text = '10';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Definición de criterio')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('campo_nombre_criterio'),
              controller: nombreCtrl,
              decoration: const InputDecoration(labelText: 'Nombre del criterio'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('campo_valor_minimo'),
                    controller: minCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Valor mínimo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: const Key('campo_valor_maximo'),
                    controller: maxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Valor máximo'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              key: const Key('boton_guardar_criterio'),
              onPressed: _guardarCriterio,
              child: const Text('Guardar'),
            ),
            const SizedBox(height: 24),
            const Text('Criterios disponibles en baremos', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: const Key('dropdown_baremos'),
              value: criterioSeleccionado,
              hint: const Text('Seleccionar criterio'),
              items: criterios
                  .map((c) => DropdownMenuItem<String>(
                        value: c.nombre,
                        child: Text('${c.nombre} (${c.valorMinimo} a ${c.valorMaximo})'),
                      ))
                  .toList(),
              onChanged: (val) => setState(() => criterioSeleccionado = val),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  testWidgets(
    'AT-DEF-1: Interfaz – El formulario de definición de criterios muestra nombre, mínimo, máximo y botón Guardar',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: FormularioCriterioWidget(esAdministrador: true)));

      expect(find.byKey(const Key('campo_nombre_criterio')), findsOneWidget);
      expect(find.byKey(const Key('campo_valor_minimo')), findsOneWidget);
      expect(find.byKey(const Key('campo_valor_maximo')), findsOneWidget);
      expect(find.byKey(const Key('boton_guardar_criterio')), findsOneWidget);
      expect(find.byKey(const Key('dropdown_baremos')), findsOneWidget);
    },
  );

  testWidgets(
    'AT-DEF-2: Flujo completo – Al guardar un criterio, queda disponible para selección en baremos',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: FormularioCriterioWidget(esAdministrador: true)));

      await tester.enterText(find.byKey(const Key('campo_nombre_criterio')), 'Originalidad');
      await tester.enterText(find.byKey(const Key('campo_valor_minimo')), '0');
      await tester.enterText(find.byKey(const Key('campo_valor_maximo')), '10');
      await tester.tap(find.byKey(const Key('boton_guardar_criterio')));
      await tester.pumpAndSettle();

      // Verifica que el criterio se guardó y aparece en el dropdown de baremos
      await tester.tap(find.byKey(const Key('dropdown_baremos')));
      await tester.pumpAndSettle();
      expect(find.text('Originalidad (0 a 10)'), findsOneWidget);

      // Selección disponible
      await tester.tap(find.text('Originalidad (0 a 10)').last);
      await tester.pumpAndSettle();
      expect(find.text('Originalidad (0 a 10)'), findsOneWidget);
    },
  );
}
