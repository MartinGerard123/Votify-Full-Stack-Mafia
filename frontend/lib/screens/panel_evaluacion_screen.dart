import 'package:flutter/material.dart';
import '../services/session_manager.dart';
import '../services/voto_service.dart';
import '../models/voto_dto.dart';

class PanelEvaluacionScreen extends StatefulWidget {
  final int idProyecto;
  final int idEvento; // 🔥 AÑADIDO: Necesario para buscar las votaciones
  final String tituloProyecto;
  final String descripcionProyecto;

  const PanelEvaluacionScreen({
    super.key, 
    required this.idProyecto, 
    required this.idEvento,
    required this.tituloProyecto,
    required this.descripcionProyecto
  });

  @override
  State<PanelEvaluacionScreen> createState() => _PanelEvaluacionScreenState();
}

class _PanelEvaluacionScreenState extends State<PanelEvaluacionScreen> {
  final _votoService = VotoService();
  final _comentarioController = TextEditingController();
  
  // Variables de estado (Corregidas)
  int _puntuacionSeleccionada = 0;
  int? _idVotacionSeleccionada; // 🔥 DEFINIDA: Para el desplegable
  List<dynamic> _sesionesVotacion = [];
  bool _enviando = false;
  bool _cargandoSesiones = true;

  @override
  void initState() {
    super.initState();
    _cargarSesiones();
  }

  // Cargamos las sesiones (Votaciones) desde el Backend
  Future<void> _cargarSesiones() async {
    try {
      final sesiones = await _votoService.obtenerSesionesVotacion(widget.idEvento);
      setState(() {
        _sesionesVotacion = sesiones;
        if (sesiones.isNotEmpty) {
          _idVotacionSeleccionada = sesiones[0]['id'];
        }
        _cargandoSesiones = false;
      });
    } catch (e) {
      setState(() => _cargandoSesiones = false);
    }
  }

  Future<void> _enviarVoto() async {
    if (_puntuacionSeleccionada == 0 || _idVotacionSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor completa la puntuación y selecciona la sesión'))
      );
      return;
    }

    setState(() => _enviando = true);
    try {
      // 🔥 CORREGIDO: Usamos enviarVoto (nombre correcto en el service)
      await _votoService.enviarVoto(VotoRequestDTO(
        idUsuario: SessionManager.idUsuario!,
        idVotacion: _idVotacionSeleccionada!,
        idProyecto: widget.idProyecto,
        idParticipante: SessionManager.idParticipante!,
        puntuacion: _puntuacionSeleccionada.toDouble(),
        comentario: _comentarioController.text,
      ));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Evaluación enviada con éxito!'), backgroundColor: Colors.green)
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      appBar: AppBar(title: const Text('Panel de Evaluación')),
      body: _cargandoSesiones 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Proyecto: ${widget.tituloProyecto}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                _buildCardContexto(),
                const SizedBox(height: 20),

                // Selector de Sesión de Votación
                const Text('Sesión de Votación', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                DropdownButton<int>(
                  value: _idVotacionSeleccionada,
                  isExpanded: true,
                  items: _sesionesVotacion.map((s) => DropdownMenuItem<int>(
                    value: s['id'],
                    child: Text('Sesión: ${s['tipo']}'),
                  )).toList(),
                  onChanged: (val) => setState(() => _idVotacionSeleccionada = val),
                ),

                const SizedBox(height: 30),
                const Text('Calificación Numérica', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                _buildSelectorNumerico(),

                const SizedBox(height: 30),
                const Text('Comentarios Constructivos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextField(
                  controller: _comentarioController,
                  maxLines: 5,
                  decoration: const InputDecoration(filled: true, fillColor: Colors.white, border: OutlineInputBorder()),
                ),

                const SizedBox(height: 30),
                _buildAvisoAnonimato(),

                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _enviando ? null : _enviarVoto,
                    icon: const Icon(Icons.send),
                    label: Text(_enviando ? 'Enviando...' : 'Enviar Evaluación'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
                  ),
                )
              ],
            ),
          ),
    );
  }

  Widget _buildCardContexto() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Contexto del Proyecto', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(widget.descripcionProyecto),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectorNumerico() {
    return Wrap(
      spacing: 8,
      children: List.generate(10, (index) {
        int nota = index + 1;
        bool seleccionado = _puntuacionSeleccionada == nota;
        return ChoiceChip(
          label: Text('$nota'),
          selected: seleccionado,
          onSelected: (bool selected) {
            setState(() => _puntuacionSeleccionada = selected ? nota : 0);
          },
          selectedColor: Colors.blue.withOpacity(0.2),
          labelStyle: TextStyle(color: seleccionado ? Colors.blue : Colors.black),
        );
      }),
    );
  }

  Widget _buildAvisoAnonimato() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.blue.withOpacity(0.05), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.blue.withOpacity(0.2))),
      child: const Row(
        children: [
          Icon(Icons.lock_outline, color: Colors.blue),
          SizedBox(width: 12),
          Expanded(child: Text('Votación Anónima Activada. Tu identidad será oculta para los participantes.', style: TextStyle(fontSize: 12, color: Colors.blueGrey))),
        ],
      ),
    );
  }
}