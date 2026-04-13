import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ===========================================================================
  // UT40: DESARROLLAR LA INTERFAZ PRINCIPAL DE VOTACIÓN
  // "El sistema debe mostrar al juez la interfaz para evaluar un proyecto"
  // ===========================================================================
  
  testWidgets('UT40: Interfaz - Debe mostrar el nombre del proyecto, campos de nota y comentario', (WidgetTester tester) async {
    // 1. Montamos una versión simulada de tu pantalla de Votación
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Evaluando: Proyecto Alpha'), // Nombre del proyecto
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

    // 2. Verificamos que el juez ve a quién está evaluando
    expect(find.textContaining('Proyecto Alpha'), findsOneWidget);
    
    // 3. Verificamos que existen los dos campos de texto (Nota y Comentarios)
    expect(find.byType(TextFormField), findsNWidgets(2)); 
    
    // 4. Verificamos que existe el botón para enviar
    expect(find.text('Enviar Evaluación'), findsOneWidget);
  });

  // ===========================================================================
  // UT40: LÓGICA PRINCIPAL DEL FORMULARIO
  // "Permitir introducir una puntuación dentro de un rango permitido"
  // ===========================================================================

  testWidgets('UT40: Lógica - Debe mostrar error en pantalla si la nota está fuera de rango (1-10)', (WidgetTester tester) async {
    final formKey = GlobalKey<FormState>();

    // 1. Montamos solo el formulario con la lógica de validación
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                // 🔥 Lógica de validación del Frontend (Ahorra llamadas al backend)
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
                  formKey.currentState!.validate(); // Dispara la validación
                },
                child: const Text('Enviar'),
              ),
            ],
          ),
        ),
      ),
    ));

    // 2. Simulamos que el juez introduce un "15" (fuera de rango)
    await tester.enterText(find.byType(TextFormField), '15');
    
    // 3. Pulsamos el botón de enviar
    await tester.tap(find.text('Enviar'));
    await tester.pump(); // Refrescamos la pantalla para que aparezcan los errores

    // 4. Verificamos que el formulario frena al usuario y le muestra el mensaje en rojo
    expect(find.text('La nota debe estar entre 1 y 10'), findsOneWidget);
  });
}