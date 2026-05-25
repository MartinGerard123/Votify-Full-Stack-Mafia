import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// PA: Gestión de archivos multimedia y documentos en proyectos
//
// 1. Visualización de la interfaz
// CONDICIONES: Usuario accede a la vista de detalle de un proyecto.
// PASOS: Localizar la sección de "Documentación y galería".
// RESULTADO: Se muestran las miniaturas de las imágenes y los iconos de los archivos adjuntos.
// OBSERVACIONES: La disposición debe ser limpia para no entorpecer la lectura.
//
// 2. Valores obligatorios y/o valores por defecto
// CONDICIONES: El participante intenta subir un archivo.
// PASOS: Intentar subir un archivo que exceda el tamaño máximo (ej. 10MB) o un formato no permitido (ej. .exe).
// RESULTADO: El sistema bloquea la subida, muestra un mensaje de error con las restricciones y mantiene el estado anterior.
// OBSERVACIONES: Validación esencial para la seguridad del servidor.

// --- WIDGETS AUXILIARES PARA EL TEST ---

// Widget que simula el visor de archivos adjuntos del proyecto
Widget _buildVisorArchivos(List<Map<String, String>> archivos) {
  return MaterialApp(
    home: Scaffold(
      body: Column(
        children: [
          const Text('Documentación y galería'),
          Expanded(
            child: ListView.builder(
              itemCount: archivos.length,
              itemBuilder: (context, index) {
                final archivo = archivos[index];
                final url = archivo['url'] ?? '';
                final ext = url.split('.').last.toLowerCase();
                
                IconData icono = Icons.insert_drive_file_rounded;
                if (ext == 'pdf') icono = Icons.picture_as_pdf_rounded;
                if (['jpg', 'png', 'jpeg'].contains(ext)) icono = Icons.image_rounded;

                return ListTile(
                  leading: Icon(icono),
                  title: Text(archivo['nombre'] ?? 'Archivo sin nombre'),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

// Widget que simula el formulario de subida de archivos
class FormularioSubidaArchivo extends StatefulWidget {
  final int limiteMegas;
  const FormularioSubidaArchivo({super.key, this.limiteMegas = 10});

  @override
  State<FormularioSubidaArchivo> createState() => _FormularioSubidaArchivoState();
}

class _FormularioSubidaArchivoState extends State<FormularioSubidaArchivo> {
  final List<String> _archivosValidos = [];
  final List<String> _extensionesPermitidas = ['jpg', 'png', 'pdf'];
  
  void _simularSeleccionArchivo(String nombre, int sizeBytes) {
    final maxBytes = widget.limiteMegas * 1024 * 1024;
    final ext = nombre.split('.').last.toLowerCase();

    if (sizeBytes > maxBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('El archivo excede el tamaño máximo permitido de ${widget.limiteMegas}MB.')),
      );
      return;
    }

    if (!_extensionesPermitidas.contains(ext)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Formato de archivo no permitido.')),
      );
      return;
    }

    setState(() {
      _archivosValidos.add(nombre);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          ElevatedButton(
            key: const Key('btn_subir_pesado'),
            onPressed: () => _simularSeleccionArchivo('video_pesado.mp4', 15 * 1024 * 1024), // 15MB
            child: const Text('Subir Archivo Muy Pesado'),
          ),
          ElevatedButton(
            key: const Key('btn_subir_exe'),
            onPressed: () => _simularSeleccionArchivo('virus.exe', 1 * 1024 * 1024), // 1MB
            child: const Text('Subir Archivo .exe'),
          ),
          ElevatedButton(
            key: const Key('btn_subir_ok'),
            onPressed: () => _simularSeleccionArchivo('documento.pdf', 2 * 1024 * 1024), // 2MB
            child: const Text('Subir Archivo Correcto'),
          ),
          const Divider(),
          const Text('Archivos adjuntos:'),
          ..._archivosValidos.map((a) => Text('✔️ $a')),
        ],
      ),
    );
  }
}

void main() {
  group('PA: Gestión de archivos multimedia y documentos en proyectos', () {
    
    testWidgets('🟢 PA - Visualización de la interfaz: Iconos correctos para imágenes y PDF', (WidgetTester tester) async {
      final archivosMock = [
        {'nombre': 'Plano_Arquitectonico.pdf', 'url': 'http://demo.com/plano.pdf'},
        {'nombre': 'Foto_Prototipo.png', 'url': 'http://demo.com/foto.png'},
        {'nombre': 'Datos.csv', 'url': 'http://demo.com/datos.csv'}, // formato sin icono específico
      ];

      await tester.pumpWidget(_buildVisorArchivos(archivosMock));

      expect(find.text('Documentación y galería'), findsOneWidget);
      expect(find.text('Plano_Arquitectonico.pdf'), findsOneWidget);
      expect(find.text('Foto_Prototipo.png'), findsOneWidget);

      // Verificamos la renderización de los iconos esperados
      expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
      expect(find.byIcon(Icons.image_rounded), findsOneWidget);
      // El .csv cae en el icono por defecto
      expect(find.byIcon(Icons.insert_drive_file_rounded), findsOneWidget);
    });

    testWidgets('🟢 PA - Restricciones al subir archivos: Tamaño y formato no permitido', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: FormularioSubidaArchivo(limiteMegas: 10)));

      // Estado inicial, no hay archivos
      expect(find.text('✔️ documento.pdf'), findsNothing);

      // 1. Intentamos subir archivo demasiado pesado (15MB)
      await tester.tap(find.byKey(const Key('btn_subir_pesado')));
      await tester.pump(); // trigger frame
      await tester.pump(const Duration(milliseconds: 100)); // animation starts
      
      expect(find.text('El archivo excede el tamaño máximo permitido de 10MB.'), findsOneWidget);
      // Ocultar snackbar activo para no ensuciar la cola
      tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).hideCurrentSnackBar();
      await tester.pumpAndSettle(); 

      // 2. Intentamos subir un formato no permitido (.exe)
      await tester.tap(find.byKey(const Key('btn_subir_exe')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      
      expect(find.text('Formato de archivo no permitido.'), findsOneWidget);
      tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // 3. Subimos archivo correcto (.pdf 2MB)
      await tester.tap(find.byKey(const Key('btn_subir_ok')));
      await tester.pumpAndSettle();
      
      // Verificamos que el archivo correcto se ha añadido al estado
      expect(find.text('✔️ documento.pdf'), findsOneWidget);
      
      // Asegurar que solo hay un archivo y el estado previo (vacío de inválidos) se mantuvo limpio
      expect(find.textContaining('✔️'), findsOneWidget); 
    });
  });
}
