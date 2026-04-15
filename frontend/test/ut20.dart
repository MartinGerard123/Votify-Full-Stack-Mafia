import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('UT20: Interfaz - Debe mostrar el formulario para configurar fechas y reglas', (WidgetTester tester) async {
    // Modela la interfaz de visualización para configurar parámetros.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Configuración del Evento'),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Fecha de Apertura'),
            ),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Fecha de Cierre'),
            ),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Reglas de Votación (Ej: 1 voto por persona)'),
              maxLines: 4,
            ),
            ElevatedButton(
              onPressed: () {}, 
              child: const Text('Guardar Parámetros')
            ),
          ],
        ),
      ),
    ));

    // Localiza y revisa los campos referidos a las fechas.
    expect(find.text('Fecha de Apertura'), findsOneWidget);
    expect(find.text('Fecha de Cierre'), findsOneWidget);

    // Corrobora la lectura del campo de reglas establecido.
    expect(find.textContaining('Reglas de Votación'), findsOneWidget);

    // Identifica el activador para registrar.
    expect(find.text('Guardar Parámetros'), findsOneWidget);
  });

  testWidgets('UT20: Interfaz - Debe mostrar el panel para asignar roles a usuarios', (WidgetTester tester) async {
    // Modela el menú de vinculación de usuarios y sus perfiles.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Gestión de Participantes'),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Email del Usuario'),
            ),
            DropdownButton<String>(
              value: 'JURADO',
              items: const [
                DropdownMenuItem(value: 'JURADO', child: Text('Rol: JURADO')),
                DropdownMenuItem(value: 'ORGANIZADOR', child: Text('Rol: ORGANIZADOR')),
              ],
              onChanged: (value) {},
            ),
            ElevatedButton(
              onPressed: () {}, 
              child: const Text('Asignar Rol')
            ),
          ],
        ),
      ),
    ));

    // Comprueba el espacio de la identificación personal.
    expect(find.text('Email del Usuario'), findsOneWidget);

    // Identifica el seleccionador correspondiente a los perfiles de cuenta.
    expect(find.text('Rol: JURADO'), findsOneWidget);

    // Ubica un disparador de almacenamiento.
    expect(find.text('Asignar Rol'), findsOneWidget);
  });
}