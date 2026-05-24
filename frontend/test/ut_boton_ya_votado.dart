import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// UT: Deshabilitar visualmente el botón de voto si el usuario ya ha participado en ese proyecto
//
// Condiciones:   Usuario autenticado. El usuario ya ha emitido un voto válido
//                para un proyecto específico en la categoría actual.
// Pasos:         Acceder a la vista de votación de ese proyecto.
// Resultado:     El botón aparece visualmente deshabilitado y muestra el texto "Ya ha votado".
// Observaciones: Mejora de UX para evitar el doble clic accidental.

// Widget auxiliar que modela el botón de voto según el estado yaVotado.
Widget _buildBotonVoto({required bool yaVotado, bool bloqueadoPorAutovoto = false}) {
  final bool botonDeshabilitado = bloqueadoPorAutovoto || yaVotado;

  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: Tooltip(
          message: yaVotado
              ? 'Ya has emitido tu voto'
              : (bloqueadoPorAutovoto ? 'No puedes votar tu propio proyecto' : ''),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  yaVotado ? Colors.green : (bloqueadoPorAutovoto ? Colors.grey : Colors.blue),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: botonDeshabilitado ? null : () {},
            icon: Icon(
              yaVotado
                  ? Icons.check_circle
                  : (bloqueadoPorAutovoto ? Icons.lock : Icons.how_to_vote),
              size: 18,
            ),
            label: Text(
              yaVotado ? 'Ya ha votado' : (bloqueadoPorAutovoto ? 'Bloqueado' : 'Votar'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  // ── UT: Deshabilitar visualmente el botón de voto si el usuario ya ha participado ──

  testWidgets(
    'UT: Interfaz - El botón muestra "Ya ha votado" cuando el usuario ya emitió su voto',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildBotonVoto(yaVotado: true));

      // El texto del botón debe reflejar el estado de voto emitido.
      expect(find.text('Ya ha votado'), findsOneWidget);
    },
  );

  testWidgets(
    'UT: Interfaz - El botón está deshabilitado (no interactivo) cuando el usuario ya votó',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildBotonVoto(yaVotado: true));

      // onPressed == null desactiva el botón en Flutter.
      final boton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(boton.onPressed, isNull);
    },
  );

  testWidgets(
    'UT: Interfaz - El botón tiene fondo verde cuando el usuario ya votó',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildBotonVoto(yaVotado: true));

      final boton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      final style = boton.style!;
      final color = style.backgroundColor?.resolve({});
      expect(color, equals(Colors.green));
    },
  );

  testWidgets(
    'UT: Interfaz - El botón muestra el icono de verificación (check_circle) cuando el usuario ya votó',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildBotonVoto(yaVotado: true));

      // El icono check_circle indica visualmente que la acción ya se completó.
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    },
  );

  testWidgets(
    'UT: Interfaz - El tooltip informa al usuario que ya ha emitido su voto',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildBotonVoto(yaVotado: true));

      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.message, equals('Ya has emitido tu voto'));
    },
  );

  testWidgets(
    'UT: Contraste - El botón aparece habilitado con texto "Votar" cuando el usuario NO ha votado',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildBotonVoto(yaVotado: false));

      // El botón debe estar activo y con el texto de acción por defecto.
      expect(find.text('Votar'), findsOneWidget);

      final boton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(boton.onPressed, isNotNull);
    },
  );

  testWidgets(
    'UT: Contraste - El botón tiene fondo azul cuando el usuario aún no ha votado',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildBotonVoto(yaVotado: false));

      final boton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      final color = boton.style!.backgroundColor?.resolve({});
      expect(color, equals(Colors.blue));
    },
  );

  testWidgets(
    'UT: Lógica - El botón permanece deshabilitado aunque el bloqueo de autovoto no aplique',
    (WidgetTester tester) async {
      // yaVotado tiene prioridad sobre cualquier otra condición de bloqueo.
      await tester.pumpWidget(_buildBotonVoto(yaVotado: true, bloqueadoPorAutovoto: false));

      final boton = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(boton.onPressed, isNull);
      expect(find.text('Ya ha votado'), findsOneWidget);
    },
  );
}
