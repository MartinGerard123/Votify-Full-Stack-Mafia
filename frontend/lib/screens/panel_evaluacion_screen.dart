import 'package:flutter/material.dart';
import '../services/session_manager.dart';
import '../services/voto_service.dart';
import '../models/VotacionDTO.dart';
import '../models/voto_bulk_dto.dart';
import '../widgets/votacion_estandar_widget.dart';
import '../widgets/votacion_reparto_widget.dart';
import '../widgets/votacion_ranking_widget.dart';

class PanelEvaluacionScreen extends StatefulWidget {
  final int idProyecto;
  final int idEvento; 
  final String tituloProyecto;
  final int idVotacion;
  final String descripcionProyecto;

const PanelEvaluacionScreen({
    super.key,
    required this.idProyecto,
    required this.idEvento,
    required this.idVotacion, 
    required this.tituloProyecto,
    required this.descripcionProyecto,
  });

  @override
  State<PanelEvaluacionScreen> createState() => _PanelEvaluacionScreenState();
}

class _PanelEvaluacionScreenState extends State<PanelEvaluacionScreen> {
  final _votoService = VotoService();
  
  // Variables de estado
  int? _idVotacionSeleccionada;
  List<VotacionDTO> _sesionesVotacion = [];
  List<VotoSimple> _votosActuales = [];
  bool _esValido = false;
  bool _enviando = false;
  bool _cargandoSesiones = true;

  @override
  void initState() {
    super.initState();
    // Usamos directamente la votación en la que el usuario hizo clic en la pantalla anterior
    _idVotacionSeleccionada = widget.idVotacion;
    _cargarSesiones();
  }

  // Cargamos las sesiones (Votaciones) desde el Backend
  Future<void> _cargarSesiones() async {
    try {
      final sesiones = await _votoService.obtenerSesionesVotacion(widget.idEvento);
      setState(() {
        _sesionesVotacion = sesiones.map((s) => VotacionDTO.fromJson(s as Map<String, dynamic>)).toList();
        _cargandoSesiones = false;
      });
    } catch (e) {
      setState(() => _cargandoSesiones = false);
    }
  }

  void _actualizarVotos(List<VotoSimple> votos, bool esValido) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _votosActuales = votos;
          _esValido = esValido;
        });
      }
    });
  }

  Widget _buildWidgetDinamico() {
    if (_idVotacionSeleccionada == null) return const SizedBox.shrink();
    if (_sesionesVotacion.isEmpty) return const SizedBox.shrink();
    
    VotacionDTO? votacion;
    try {
      votacion = _sesionesVotacion.firstWhere((v) => v.id == _idVotacionSeleccionada);
    } catch (e) {
      return const Text('No se encontró la configuración de esta votación.', style: TextStyle(color: Colors.red));
    }
    
    // Simulamos una lista con un único proyecto, ya que el panel actual evalúa 1 a 1
    final proyectos = [{'id': widget.idProyecto, 'nombre': widget.tituloProyecto}];

    switch (votacion.tipoMecanica.toUpperCase()) {
      case 'REPARTO':
        return VotacionRepartoWidget(
          proyectos: proyectos,
          puntosMaximos: votacion.puntosMaximos ?? 100,
          onVotosChanged: _actualizarVotos,
        );
      case 'RANKING':
        return VotacionRankingWidget(
          proyectos: proyectos,
          onVotosChanged: _actualizarVotos,
        );
      case 'ESTANDAR':
      default:
        return VotacionEstandarWidget(
          proyectos: proyectos,
          onVotosChanged: _actualizarVotos,
        );
    }
  }

  Future<void> _enviarVoto() async {
    if (!_esValido || _votosActuales.isEmpty || _idVotacionSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor completa la evaluación correctamente.'))
      );
      return;
    }

    setState(() => _enviando = true);
    try {
      final bulkDTO = VotoBulkDTO(
        idVotacion: _idVotacionSeleccionada!,
        idParticipante: SessionManager.idParticipante!,
        idUsuario: SessionManager.idUsuario,
        votos: _votosActuales,
      );

      await _votoService.enviarVotacionBulk(bulkDTO);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Evaluación enviada con éxito!'), backgroundColor: Colors.green)
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'), backgroundColor: Colors.red)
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

                const Text('Evaluación', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                
                // Aquí inyectamos el Widget dependiendo de si es ESTANDAR, REPARTO o RANKING
                _buildWidgetDinamico(),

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