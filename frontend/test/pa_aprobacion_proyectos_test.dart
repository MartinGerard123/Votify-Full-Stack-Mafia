import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// PA: Flujo de aprobación de proyectos por el organizador
//
// 1. Restricción de visibilidad de proyectos no validados
// CONDICIONES: Un proyecto está en estado "Pendiente".
// PASOS: Acceder al dashboard del evento con una cuenta de usuario público.
// RESULTADO: El proyecto pendiente no aparece en la lista de candidatos ni es posible buscarlo.
// OBSERVACIONES: El nodo "Participantes" debe filtrar por estado de aprobación.
//
// 2. Visualización de la interfaz
// CONDICIONES: El organizador entra en el panel de gestión de participantes.
// PASOS: Revisar la lista de proyectos y localizar el indicador de estado (Pendiente/Aceptado).
// RESULTADO: Se visualizan claramente los proyectos que requieren acción y los botones de aprobar/rechazar.
// OBSERVACIONES: Interfaz crítica para la moderación del evento.

// Widget auxiliar que modela el listado de proyectos y la lógica de filtrado según el rol
Widget _buildPantallaProyectos({
  required String rolUsuario,
  required List<Map<String, dynamic>> proyectos,
}) {
  final esOrganizador = rolUsuario == 'ORGANIZADOR';
  final esParticipante = rolUsuario == 'PARTICIPANTE';
  
  final aprobados = proyectos.where((p) => p['aprobado'] == true).toList();
  final pendientes = proyectos.where((p) => p['aprobado'] != true).toList();
  
  final mostrarPendientes = (esOrganizador || esParticipante) && pendientes.isNotEmpty;

  return MaterialApp(
    home: Scaffold(
      body: ListView(
        children: [
          if (aprobados.isNotEmpty) ...[
            const Text('Proyectos Aprobados'),
            ...aprobados.map((p) => ListTile(
              title: Text(p['nombre']),
              subtitle: const Text('Aprobado'),
            )),
          ],
          if (mostrarPendientes) ...[
            const Text('Proyectos Pendientes'),
            ...pendientes.map((p) => ListTile(
              title: Text(p['nombre']),
              subtitle: const Text('Pendiente'),
              trailing: esOrganizador 
                ? ElevatedButton(
                    onPressed: () {}, 
                    child: const Text('Aprobar'),
                  )
                : null,
            )),
          ],
          if (!mostrarPendientes && aprobados.isEmpty)
            const Text('No hay proyectos visibles'),
        ],
      ),
    ),
  );
}

void main() {
  group('PA: Flujo de aprobación de proyectos por el organizador', () {
    
    final proyectosPrueba = [
      {'id': 1, 'nombre': 'Proyecto Aprobado Alpha', 'aprobado': true},
      {'id': 2, 'nombre': 'Proyecto Pendiente Beta', 'aprobado': false}, 
    ];

    testWidgets(
      '🟢 PA - Restricción de visibilidad: Usuario PÚBLICO solo ve proyectos aprobados',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildPantallaProyectos(
          rolUsuario: 'PUBLICO',
          proyectos: proyectosPrueba,
        ));

        // Debe verse el proyecto aprobado
        expect(find.text('Proyecto Aprobado Alpha'), findsOneWidget);
        expect(find.text('Aprobado'), findsOneWidget);

        // NO debe verse el proyecto pendiente
        expect(find.text('Proyecto Pendiente Beta'), findsNothing);
        expect(find.text('Pendiente'), findsNothing);
        
        // Tampoco debe estar la sección de pendientes visible
        expect(find.text('Proyectos Pendientes'), findsNothing);
      },
    );

    testWidgets(
      '🟢 PA - Visualización de la interfaz: ORGANIZADOR ve pendientes y aprobados, con botón de Aprobar',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildPantallaProyectos(
          rolUsuario: 'ORGANIZADOR',
          proyectos: proyectosPrueba,
        ));

        // Debe verse el proyecto aprobado
        expect(find.text('Proyecto Aprobado Alpha'), findsOneWidget);
        expect(find.text('Aprobado'), findsOneWidget);

        // Debe verse el proyecto pendiente
        expect(find.text('Proyecto Pendiente Beta'), findsOneWidget);
        expect(find.text('Pendiente'), findsOneWidget);
        expect(find.text('Proyectos Pendientes'), findsOneWidget);

        // Debe estar el botón de Aprobar (específico para el organizador)
        expect(find.text('Aprobar'), findsOneWidget);
        expect(find.byType(ElevatedButton), findsOneWidget);
      },
    );
  });
}
