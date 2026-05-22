import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../services/session_manager.dart';
import '../services/evento_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';


class RegistrarProyectoScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;

  const RegistrarProyectoScreen({
    super.key,
    required this.idEvento,
    required this.nombreEvento,
  });

  @override
  State<RegistrarProyectoScreen> createState() =>
      _RegistrarProyectoScreenState();
}

class _RegistrarProyectoScreenState extends State<RegistrarProyectoScreen> {
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _eventoService = EventoService();

  bool _enviando = false;
  bool _subiendo = false;

  List<PlatformFile> _archivosSeleccionados = [];

  Future<File?> descargarArchivo(String url, String name) async{
    final appStorage = await getApplicationDocumentsDirectory();
    final file = File('${appStorage.path}/$name');

  

  }
  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }


  void _registrarProyecto() async {
    if (_tituloController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El título no puede estar vacío')),
      );
      return;
    }

    setState(() => _enviando = true);

    try {
      final url = Uri.parse('http://localhost:8080/api/proyectos');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (SessionManager.token != null) 'Authorization': 'Bearer ${SessionManager.token}',
        },
        body: json.encode({
          'titulo': _tituloController.text.trim(),
          'descripcion': _descripcionController.text.trim(),
          'idEvento': widget.idEvento,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Transformar al usuario en PARTICIPANTE del evento automáticamente
        final idUsuario = SessionManager.idUsuario;
        bool rolAsignado = false;
        if (idUsuario != null) {
          try {
            await _eventoService.asignarRolAUsuario(widget.idEvento, idUsuario, 'PARTICIPANTE');
            rolAsignado = true;
          } catch (e) {
            debugPrint('Aviso al asignar rol: $e');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Proyecto creado, pero falló al asignar rol: $e'), backgroundColor: Colors.orange)
              );
            }
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(rolAsignado ? '¡Proyecto registrado y ahora eres Participante!' : '¡Proyecto registrado con éxito!'),
              backgroundColor: Colors.green,
            ),
          );
          _tituloController.clear();
          _descripcionController.clear();
          
          // IMPORTANTE: Volver a la pantalla anterior automáticamente para que se recargue la tabla
          Navigator.pop(context); 
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al registrar el proyecto'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al registrar el proyecto'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Registrar Proyecto',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: Colors.white.withOpacity(0.5),
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.transparent),
          ),
        ),
      ),
      body: Stack(
        children: [
          _buildBackgroundDecor(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  _buildGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Información del proyecto',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _tituloController,
                          decoration: _inputDecoration('Título', Icons.title),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _descripcionController,
                          decoration: _inputDecoration('Descripción', Icons.description),
                          maxLines: 4,
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _subiendo ? null : () async {
                              setState(() => _subiendo = true);
                              try {
                                FilePickerResult? result = await FilePicker.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: ['pdf', 'docx', 'pptx', 'zip', 'rar', 'txt', 'png', 'jpg', 'jpeg'],
                                  allowMultiple: true,
                                );
                                if (result != null) {
                                  if(result.files.length == 1) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Archivo "${result.files.first.name}" seleccionado')),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('${result.files.length} archivos seleccionados')),
                                    );
                                  }
                                  for (var file in result.files) {
                                    _archivosSeleccionados.add(result.files.elementAt(result.files.indexOf(file)));
                                  }
                                }
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Error al seleccionar el archivo')),
                                );
                              } finally {
                                if (mounted) setState(() => _subiendo = false);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromARGB(221, 118, 145, 255),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              
                              elevation: 0,
                            ),
                            child: _subiendo
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const SizedBox(
                                  width: 140, 
                                  height: 20,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                  Icon(Icons.file_upload, size: 20, color: Colors.white),
                                  SizedBox(width: 8),
                                  Text(
                                    'Subir archivos',
                                    style: TextStyle(
                                        fontSize: 16, fontWeight: FontWeight.w600),
                                  ),
                                  ]
                                  )
                                )
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_archivosSeleccionados.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Archivos seleccionados:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                ..._archivosSeleccionados.map((archivo) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.insert_drive_file, color: Colors.black45),
                                  title: InkWell(child: Text(
                                    archivo.name,
                                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                                  ),
                                  onTap: () => {
                                    launchUrl(_archivosSeleccionados.first.path != null ? Uri.file(_archivosSeleccionados.first.path!) : Uri.parse(''))
                                  },
                                  ),
                                  
                                )),
                              ],
                            ),
                          ),

                              const SizedBox(height: 20),
                              TextFormField(
                              initialValue: widget.nombreEvento,
                              readOnly: true,
                                decoration: _inputDecoration('Evento', Icons.event).copyWith(
                                  fillColor: Colors.black12, 
                                ),
                              ),
                            ],
                          ),
                        ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _enviando ? null : _registrarProyecto,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                        
                      ),
                      child: _enviando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Registrar Proyecto',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.black45, size: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black54),
      ),
      filled: true,
      fillColor: Colors.white.withOpacity(0.8),
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.8)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildBackgroundDecor() {
    return Stack(
      children: [
        Positioned(
          top: 100,
          left: -50,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          bottom: 50,
          right: -50,
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              color: Colors.purpleAccent.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}
