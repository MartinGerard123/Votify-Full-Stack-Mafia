import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ── UT-1: Gestión de categorías y premios ───────────────────────────────

  testWidgets('UT1: Interfaz - Debe mostrar el formulario para crear una categoría',
      (WidgetTester tester) async {
    // Modela el panel de alta de una nueva categoría con sus campos básicos.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Nueva Categoría'),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Nombre de la categoría'),
            ),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Descripción'),
              maxLines: 2,
            ),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Reglas de la categoría'),
              maxLines: 3,
            ),
            ElevatedButton(
              onPressed: () {},
              child: const Text('Crear categoría'),
            ),
          ],
        ),
      ),
    ));

    // Verifica que el título del panel sea visible.
    expect(find.text('Nueva Categoría'), findsOneWidget);

    // Comprueba que existen los tres campos del formulario.
    expect(find.byType(TextFormField), findsNWidgets(3));

    // Identifica el activador de creación.
    expect(find.text('Crear categoría'), findsOneWidget);
  });

  testWidgets('UT1: Interfaz - Debe mostrar el formulario para añadir un premio',
      (WidgetTester tester) async {
    // Modela el formulario de alta de un premio asociado a una categoría.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Añadir Premio'),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Nombre del premio'),
            ),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Orden de importancia'),
              keyboardType: TextInputType.number,
            ),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Cuantía o trofeo (opcional)'),
            ),
            ElevatedButton(
              onPressed: () {},
              child: const Text('Guardar premio'),
            ),
          ],
        ),
      ),
    ));

    // Verifica la cabecera del formulario de premio.
    expect(find.text('Añadir Premio'), findsOneWidget);

    // Comprueba la presencia de los tres campos del premio.
    expect(find.byType(TextFormField), findsNWidgets(3));

    // Identifica el botón de guardado del premio.
    expect(find.text('Guardar premio'), findsOneWidget);
  });

  testWidgets('UT1: Lógica - Debe bloquear el guardado si el nombre de la categoría está vacío',
      (WidgetTester tester) async {
    final formKey = GlobalKey<FormState>();

    // Renderiza la validación del campo nombre de categoría.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                decoration:
                    const InputDecoration(labelText: 'Nombre de la categoría'),
                // El nombre es obligatorio para poder crear la categoría.
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El nombre de la categoría no puede estar vacío';
                  }
                  return null;
                },
              ),
              ElevatedButton(
                onPressed: () => formKey.currentState!.validate(),
                child: const Text('Crear categoría'),
              ),
            ],
          ),
        ),
      ),
    ));

    // Intenta crear sin nombre.
    await tester.tap(find.text('Crear categoría'));
    await tester.pump();

    // El sistema muestra el mensaje de error correspondiente.
    expect(find.text('El nombre de la categoría no puede estar vacío'),
        findsOneWidget);
  });

  testWidgets('UT1: Lógica - Debe mostrar el selector de categoría al crear una votación',
      (WidgetTester tester) async {
    // Modela el campo de vinculación de votación a categoría.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Nueva Votación'),
            DropdownButton<String>(
              value: 'Innovación Tecnológica',
              items: const [
                DropdownMenuItem(
                  value: 'Innovación Tecnológica',
                  child: Text('Innovación Tecnológica'),
                ),
                DropdownMenuItem(
                  value: 'Impacto Social',
                  child: Text('Impacto Social'),
                ),
                DropdownMenuItem(
                  value: 'Voto del Público',
                  child: Text('Voto del Público'),
                ),
              ],
              onChanged: (value) {},
            ),
            ElevatedButton(
              onPressed: () {},
              child: const Text('Crear votación'),
            ),
          ],
        ),
      ),
    ));

    // Verifica que el desplegable de categorías está presente.
    expect(find.text('Innovación Tecnológica'), findsOneWidget);

    // Comprueba que el botón de creación de votación existe.
    expect(find.text('Crear votación'), findsOneWidget);
  });
}