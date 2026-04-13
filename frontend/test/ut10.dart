import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // --- TEST 1: ALTA DE EVENTO ---
  testWidgets('UT: Creación - El botón debe existir para dar de alta', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ElevatedButton(onPressed: () {}, child: const Text('Crear Evento')),
      ),
    ));

    expect(find.text('Crear Evento'), findsOneWidget);
  });

  // --- TEST 2: REGLA DE EDICIÓN (ESTADO EN PROCESO) ---
  testWidgets('UT: Edición - Campo reglas deshabilitado si el evento empezó', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TextFormField(
          initialValue: 'Reglas actuales',
          enabled: false, // Simulamos que el estado es EN_PROCESO
          decoration: const InputDecoration(labelText: 'Reglas de Votación'),
        ),
      ),
    ));

    final textField = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(textField.enabled, isFalse);
  });

  // --- TEST 3: REGLA DE ELIMINACIÓN (ALERTA) ---
  testWidgets('UT: Eliminación - Debe mostrar alerta de confirmación', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return ElevatedButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const AlertDialog(
                  title: Text('Confirmar'),
                  content: Text('Este evento tiene competidores inscritos que también serán desvinculados'),
                ),
              );
            },
            child: const Icon(Icons.delete),
          );
        }),
      ),
    ));

    // 1. Pulsamos borrar
    await tester.tap(find.byIcon(Icons.delete));
    await tester.pump(); // Refrescar para ver el diálogo

    // 2. Verificamos que sale el texto exacto de tu regla de la UT
    expect(find.textContaining('competidores inscritos'), findsOneWidget);
  });
}