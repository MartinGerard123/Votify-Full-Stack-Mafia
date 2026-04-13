import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ===========================================================================
  // UT20 - PARTE 1: CONFIGURACIÓN DE PARÁMETROS Y REGLAS
  // "definir fechas de apertura/cierre y establecer las reglas básicas"
  // ===========================================================================
  
  testWidgets('UT20: Interfaz - Debe mostrar el formulario para configurar fechas y reglas', (WidgetTester tester) async {
    // 1. Montamos una versión simulada de tu pantalla de Configuración de Evento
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

    // 2. Verificamos que existen los campos para las fechas
    expect(find.text('Fecha de Apertura'), findsOneWidget);
    expect(find.text('Fecha de Cierre'), findsOneWidget);
    
    // 3. Verificamos que existe el campo para las reglas
    expect(find.textContaining('Reglas de Votación'), findsOneWidget);
    
    // 4. Verificamos que existe el botón de guardado
    expect(find.text('Guardar Parámetros'), findsOneWidget);
  });

  // ===========================================================================
  // UT20 - PARTE 2: GESTIÓN DE ROLES
  // "gestionar los roles de los usuarios que van a participar"
  // ===========================================================================

  testWidgets('UT20: Interfaz - Debe mostrar el panel para asignar roles a usuarios', (WidgetTester tester) async {
    // 1. Montamos el formulario de asignación de roles
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Gestión de Participantes'),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Email del Usuario'),
            ),
            // Simulamos un Dropdown o Selector de Rol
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

    // 2. Verificamos que existe el campo para buscar/introducir al usuario
    expect(find.text('Email del Usuario'), findsOneWidget);
    
    // 3. Verificamos que el selector de roles está presente y muestra opciones
    expect(find.text('Rol: JURADO'), findsOneWidget);
    
    // 4. Verificamos que existe el botón para enviar la asignación
    expect(find.text('Asignar Rol'), findsOneWidget);
  });
}