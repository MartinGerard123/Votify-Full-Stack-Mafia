import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Plantillas predefinidas que el sistema ofrece como sugerencias
const List<Map<String, dynamic>> _plantillasPredefinidas = [
  {'id': 1, 'nombre': 'Originalidad', 'valorMin': 0.0, 'valorMax': 10.0},
  {'id': 2, 'nombre': 'Técnica',      'valorMin': 0.0, 'valorMax': 10.0},
  {'id': 3, 'nombre': 'Creatividad',  'valorMin': 0.0, 'valorMax': 10.0},
  {'id': 4, 'nombre': 'Presentación', 'valorMin': 0.0, 'valorMax': 10.0},
  {'id': 5, 'nombre': 'Innovación',   'valorMin': 0.0, 'valorMax': 10.0},
];

// Aplica la plantilla seleccionada a los controladores dado su nombre
void _aplicarPlantilla(
  String nombre,
  TextEditingController nombreCtrl,
  TextEditingController valorMinCtrl,
  TextEditingController valorMaxCtrl,
) {
  final plantilla = _plantillasPredefinidas.firstWhere(
    (p) => p['nombre'] == nombre,
    orElse: () => {},
  );
  if (plantilla.isEmpty) return;
  nombreCtrl.text   = plantilla['nombre'] as String;
  valorMinCtrl.text = (plantilla['valorMin'] as double).toStringAsFixed(0);
  valorMaxCtrl.text = (plantilla['valorMax'] as double).toStringAsFixed(0);
}

void main() {
  // ── Pruebas de aceptación: Sugerencias de categorías al crear votaciones ──
  //
  // Condición: Usuario administrador en la vista de creación de votaciones.
  // Historia:  Al crear una votación multicriterio, el sistema ofrece plantillas
  //            predefinidas (Originalidad, Técnica…). Al seleccionar una, los
  //            campos se autocompletan de inmediato y siguen siendo editables.

  testWidgets(
    'AT-SUG-1: Interfaz – El panel muestra la lista de plantillas predefinidas disponibles',
    (WidgetTester tester) async {
      String? plantillaActual;
      final nombreCtrl   = TextEditingController();
      final valorMinCtrl = TextEditingController();
      final valorMaxCtrl = TextEditingController();

      await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                const Text('Añadir nueva categoría'),
                DropdownButtonFormField<String>(
                  key: const Key('dropdown_plantillas'),
                  value: plantillaActual,
                  hint: const Text('Seleccionar plantilla'),
                  items: _plantillasPredefinidas
                      .map((p) => DropdownMenuItem<String>(
                            value: p['nombre'] as String,
                            child: Text(p['nombre'] as String),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() {
                    plantillaActual = val;
                    if (val != null) _aplicarPlantilla(val, nombreCtrl, valorMinCtrl, valorMaxCtrl);
                  }),
                ),
              ],
            ),
          ),
        ),
      ));

      // Abre el desplegable de plantillas
      await tester.tap(find.byKey(const Key('dropdown_plantillas')));
      await tester.pumpAndSettle();

      // Las plantillas predefinidas deben aparecer en la lista
      expect(find.text('Originalidad'), findsWidgets);
      expect(find.text('Técnica'),      findsWidgets);
      expect(find.text('Creatividad'),  findsWidgets);
      expect(find.text('Presentación'), findsWidgets);
      expect(find.text('Innovación'),   findsWidgets);

      nombreCtrl.dispose();
      valorMinCtrl.dispose();
      valorMaxCtrl.dispose();
    },
  );

  testWidgets(
    'AT-SUG-2: Interfaz – Los campos de nombre, valor mínimo y valor máximo están visibles al iniciar',
    (WidgetTester tester) async {
      final nombreCtrl   = TextEditingController();
      final valorMinCtrl = TextEditingController();
      final valorMaxCtrl = TextEditingController();

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const Text('Añadir nueva categoría'),
              DropdownButtonFormField<String>(
                key: const Key('dropdown_plantillas'),
                hint: const Text('Seleccionar plantilla'),
                items: _plantillasPredefinidas
                    .map((p) => DropdownMenuItem<String>(
                          value: p['nombre'] as String,
                          child: Text(p['nombre'] as String),
                        ))
                    .toList(),
                onChanged: (_) {},
              ),
              TextField(
                key: const Key('campo_nombre'),
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre del criterio'),
              ),
              TextField(
                key: const Key('campo_valor_min'),
                controller: valorMinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Valor mínimo'),
              ),
              TextField(
                key: const Key('campo_valor_max'),
                controller: valorMaxCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Valor máximo'),
              ),
            ],
          ),
        ),
      ));

      // Los campos del criterio deben estar presentes antes de seleccionar plantilla
      expect(find.byKey(const Key('campo_nombre')),    findsOneWidget);
      expect(find.byKey(const Key('campo_valor_min')), findsOneWidget);
      expect(find.byKey(const Key('campo_valor_max')), findsOneWidget);
      expect(find.text('Seleccionar plantilla'),        findsOneWidget);

      nombreCtrl.dispose();
      valorMinCtrl.dispose();
      valorMaxCtrl.dispose();
    },
  );

  testWidgets(
    'AT-SUG-3: Lógica – Al seleccionar "Originalidad", los campos se autocompletan inmediatamente',
    (WidgetTester tester) async {
      String? plantillaActual;
      final nombreCtrl   = TextEditingController();
      final valorMinCtrl = TextEditingController();
      final valorMaxCtrl = TextEditingController();

      await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    key: const Key('dropdown_plantillas'),
                    value: plantillaActual,
                    hint: const Text('Seleccionar plantilla'),
                    items: _plantillasPredefinidas
                        .map((p) => DropdownMenuItem<String>(
                              value: p['nombre'] as String,
                              child: Text(p['nombre'] as String),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() {
                      plantillaActual = val;
                      if (val != null) _aplicarPlantilla(val, nombreCtrl, valorMinCtrl, valorMaxCtrl);
                    }),
                  ),
                  TextField(
                    key: const Key('campo_nombre'),
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre del criterio'),
                  ),
                  TextField(
                    key: const Key('campo_valor_min'),
                    controller: valorMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Valor mínimo'),
                  ),
                  TextField(
                    key: const Key('campo_valor_max'),
                    controller: valorMaxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Valor máximo'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ));

      // Campos vacíos antes de seleccionar la plantilla
      expect(nombreCtrl.text,   isEmpty);
      expect(valorMinCtrl.text, isEmpty);
      expect(valorMaxCtrl.text, isEmpty);

      // Selecciona la plantilla "Originalidad"
      await tester.tap(find.byKey(const Key('dropdown_plantillas')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Originalidad').last);
      await tester.pumpAndSettle();

      // Los campos deben haberse autocompletado de inmediato con los datos de la plantilla
      expect(nombreCtrl.text,   'Originalidad');
      expect(valorMinCtrl.text, '0');
      expect(valorMaxCtrl.text, '10');

      nombreCtrl.dispose();
      valorMinCtrl.dispose();
      valorMaxCtrl.dispose();
    },
  );

  testWidgets(
    'AT-SUG-4: Lógica – Al seleccionar "Técnica", los campos se autocompletan con sus valores',
    (WidgetTester tester) async {
      String? plantillaActual;
      final nombreCtrl   = TextEditingController();
      final valorMinCtrl = TextEditingController();
      final valorMaxCtrl = TextEditingController();

      await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    key: const Key('dropdown_plantillas'),
                    value: plantillaActual,
                    hint: const Text('Seleccionar plantilla'),
                    items: _plantillasPredefinidas
                        .map((p) => DropdownMenuItem<String>(
                              value: p['nombre'] as String,
                              child: Text(p['nombre'] as String),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() {
                      plantillaActual = val;
                      if (val != null) _aplicarPlantilla(val, nombreCtrl, valorMinCtrl, valorMaxCtrl);
                    }),
                  ),
                  TextField(
                    key: const Key('campo_nombre'),
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre del criterio'),
                  ),
                  TextField(
                    key: const Key('campo_valor_min'),
                    controller: valorMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Valor mínimo'),
                  ),
                  TextField(
                    key: const Key('campo_valor_max'),
                    controller: valorMaxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Valor máximo'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ));

      // Selecciona la plantilla "Técnica"
      await tester.tap(find.byKey(const Key('dropdown_plantillas')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Técnica').last);
      await tester.pumpAndSettle();

      // Verifica que los campos se autocompletaron con los datos de "Técnica"
      expect(nombreCtrl.text,   'Técnica');
      expect(valorMinCtrl.text, '0');
      expect(valorMaxCtrl.text, '10');

      nombreCtrl.dispose();
      valorMinCtrl.dispose();
      valorMaxCtrl.dispose();
    },
  );

  testWidgets(
    'AT-SUG-5: Lógica – Los campos permiten edición manual posterior a aplicar la plantilla',
    (WidgetTester tester) async {
      String? plantillaActual;
      final nombreCtrl   = TextEditingController();
      final valorMinCtrl = TextEditingController();
      final valorMaxCtrl = TextEditingController();

      await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    key: const Key('dropdown_plantillas'),
                    value: plantillaActual,
                    hint: const Text('Seleccionar plantilla'),
                    items: _plantillasPredefinidas
                        .map((p) => DropdownMenuItem<String>(
                              value: p['nombre'] as String,
                              child: Text(p['nombre'] as String),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() {
                      plantillaActual = val;
                      if (val != null) _aplicarPlantilla(val, nombreCtrl, valorMinCtrl, valorMaxCtrl);
                    }),
                  ),
                  // enabled: true explícito garantiza que el campo acepta edición manual
                  TextField(
                    key: const Key('campo_nombre'),
                    controller: nombreCtrl,
                    enabled: true,
                    decoration: const InputDecoration(labelText: 'Nombre del criterio'),
                  ),
                  TextField(
                    key: const Key('campo_valor_max'),
                    controller: valorMaxCtrl,
                    enabled: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Valor máximo'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ));

      // Paso 1: Selecciona la plantilla "Originalidad"
      await tester.tap(find.byKey(const Key('dropdown_plantillas')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Originalidad').last);
      await tester.pumpAndSettle();

      // Confirma que el autocompletado se aplicó
      expect(nombreCtrl.text,   'Originalidad');
      expect(valorMaxCtrl.text, '10');

      // Paso 2: Edita manualmente el nombre del criterio tras aplicar la plantilla
      await tester.enterText(find.byKey(const Key('campo_nombre')), 'Originalidad Personalizada');
      await tester.pump();

      expect(find.text('Originalidad Personalizada'), findsOneWidget);

      // Paso 3: Edita manualmente el valor máximo
      await tester.enterText(find.byKey(const Key('campo_valor_max')), '20');
      await tester.pump();

      expect(valorMaxCtrl.text, '20');

      nombreCtrl.dispose();
      valorMinCtrl.dispose();
      valorMaxCtrl.dispose();
    },
  );

  testWidgets(
    'AT-SUG-6: Lógica – Cambiar de plantilla actualiza los campos con los nuevos datos',
    (WidgetTester tester) async {
      String? plantillaActual;
      final nombreCtrl   = TextEditingController();
      final valorMinCtrl = TextEditingController();
      final valorMaxCtrl = TextEditingController();

      await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    key: const Key('dropdown_plantillas'),
                    value: plantillaActual,
                    hint: const Text('Seleccionar plantilla'),
                    items: _plantillasPredefinidas
                        .map((p) => DropdownMenuItem<String>(
                              value: p['nombre'] as String,
                              child: Text(p['nombre'] as String),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() {
                      plantillaActual = val;
                      if (val != null) _aplicarPlantilla(val, nombreCtrl, valorMinCtrl, valorMaxCtrl);
                    }),
                  ),
                  TextField(
                    key: const Key('campo_nombre'),
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre del criterio'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ));

      // Selecciona "Originalidad"
      await tester.tap(find.byKey(const Key('dropdown_plantillas')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Originalidad').last);
      await tester.pumpAndSettle();
      expect(nombreCtrl.text, 'Originalidad');

      // Cambia a "Técnica": el campo debe actualizarse con los nuevos datos
      await tester.tap(find.byKey(const Key('dropdown_plantillas')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Técnica').last);
      await tester.pumpAndSettle();
      expect(nombreCtrl.text, 'Técnica');

      nombreCtrl.dispose();
      valorMinCtrl.dispose();
      valorMaxCtrl.dispose();
    },
  );
}
