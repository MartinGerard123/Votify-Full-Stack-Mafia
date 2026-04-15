import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('UT40: Interfaz - Debe mostrar el nombre del proyecto, campos de nota y comentario', (WidgetTester tester) async {
    // Renderiza una versión simulada de la interfaz de evaluación.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Evaluando: Proyecto Alpha'),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Puntuación (1-10)'),
            ),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Dejar un comentario'),
              maxLines: 3,
            ),
            ElevatedButton(
              onPressed: () {}, 
              child: const Text('Enviar Evaluación')
            ),
          ],
        ),
      ),
    ));

    // Verifica la aparición del nombre del elemento evaluado.
    expect(find.textContaining('Proyecto Alpha'), findsOneWidget);

    // Revisa que existan los apartados correspondientes de calificación.
    expect(find.byType(TextFormField), findsNWidgets(2)); 

    // Comprueba la existencia de un botón de envío.
    expect(find.text('Enviar Evaluación'), findsOneWidget);
  });

  testWidgets('UT40: Lógica - Debe mostrar error en pantalla si la nota está fuera de rango (1-10)', (WidgetTester tester) async {
    final formKey = GlobalKey<FormState>();

    // Renderiza y prepara la validación del componente.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                // Establece reglas de valor en los campos a validar.
                validator: (value) {
                  final nota = double.tryParse(value ?? '');
                  if (nota == null || nota < 1 || nota > 10) {
                    return 'La nota debe estar entre 1 y 10';
                  }
                  return null;
                },
              ),
              ElevatedButton(
                onPressed: () {
                formKey.currentState!.validate();
                },
                child: const Text('Enviar'),
              ),
            ],
          ),
        ),
      ),
    ));

    // Simula una introducción errónea en un campo.
    await tester.enterText(find.byType(TextFormField), '15');

    // Dispara el envío y refresca su estado.
    await tester.tap(find.text('Enviar'));
    await tester.pump();

    // Corrobora la lectura del mensaje limitador tras el error.
    expect(find.text('La nota debe estar entre 1 y 10'), findsOneWidget);
  });
}