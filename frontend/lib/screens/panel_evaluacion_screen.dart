import 'package:flutter/material.dart';
import '../services/session_manager.dart';
import '../services/voto_service.dart';
import '../models/voto_dto.dart';
import '../models/voto_bulk_dto.dart';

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
  final _comentarioController = TextEditingController();
  final _repartoController = TextEditingController(); // Controlador para evitar bugs al escribir
  
  // Variables de estado (Corregidas)
  int _puntuacionSeleccionada = 0;
  double _puntosReparto = 0;
  int? _posicionRanking;
  double _puntosGastadosAnteriormente = 0.0;
  List<dynamic> _sesionesVotacion = [];
  bool _enviando = false;
  bool _cargandoSesiones = true;

  @override
  void initState() {
    super.initState();
    _cargarSesiones();
  }

  @override
  void dispose() {
    _comentarioController.dispose();
    _repartoController.dispose();
    super.dispose();
  }

  // Cargamos las sesiones (Votaciones) desde el Backend
  Future<void> _cargarSesiones() async {
    try {
      final sesiones = await _votoService.obtenerSesionesVotacion(widget.idEvento);
      setState(() {
        _sesionesVotacion = sesiones;
        _cargandoSesiones = false;
      });
      _cargarPuntosGastadosSiEsReparto(widget.idVotacion);
    } catch (e) {
      setState(() => _cargandoSesiones = false);
    }
  }

  Future<void> _cargarPuntosGastadosSiEsReparto(int idVotacion) async {
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == idVotacion, orElse: () => null);
    if (s != null && s['tipoMecanica'] == 'REPARTO') {
      try {
        // 🔥 FIX: Evitar crash si idUsuario es nulo (ej. Participante invitado)
        final int idUsr = SessionManager.idUsuario ?? SessionManager.idParticipante ?? 0;
        final gastados = await _votoService.obtenerPuntosGastados(idVotacion, idUsr);
        if (mounted) setState(() => _puntosGastadosAnteriormente = gastados);
      } catch (e) {
        // Ignorar
      }
    }
  }

  String _obtenerMecanicaActual() {
    if (_sesionesVotacion.isEmpty) return 'ESTANDAR';
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
    return s != null ? (s['tipoMecanica'] ?? 'ESTANDAR') : 'ESTANDAR';
  }

  Future<void> _enviarVoto() async {
    final mecanica = _obtenerMecanicaActual();
    double puntuacionFinal = 0;

    if (mecanica == 'ESTANDAR') {
      if (_puntuacionSeleccionada == 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una puntuación del 1 al 10')));
        return;
      }
      puntuacionFinal = _puntuacionSeleccionada.toDouble();
    } else if (mecanica == 'REPARTO') {
      if (_puntosReparto <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Asigna una cantidad de puntos válida')));
        return;
      }
      
      // 🔥 FIX: Validación estricta para que no envíe más puntos de los que le quedan
      double puntosMaximos = 100.0;
      final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
      if (s != null && s['puntosMaximos'] != null) {
        puntosMaximos = (s['puntosMaximos'] as num).toDouble();
      }
      double restantes = puntosMaximos - _puntosGastadosAnteriormente;
      if (_puntosReparto > restantes) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No tienes suficientes puntos (Máximo disponible: ${restantes.toInt()})')));
        return;
      }

      puntuacionFinal = _puntosReparto;
    } else if (mecanica == 'RANKING') {
      if (_posicionRanking == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una posición del Top 3')));
        return;
      }
      
      // Convertimos el puesto a los puntos que espera el Backend
      if (_posicionRanking == 1) puntuacionFinal = 10.0;
      if (_posicionRanking == 2) puntuacionFinal = 5.0;
      if (_posicionRanking == 3) puntuacionFinal = 3.0;
    }

    setState(() => _enviando = true);
    try {
      await _votoService.enviarVotacionBulk(VotoBulkDTO(
        idVotacion: widget.idVotacion,
        idParticipante: SessionManager.idParticipante!,
        idUsuario: SessionManager.idUsuario,
        votos: [
          VotoSimple(
            idProyecto: widget.idProyecto,
            puntuacion: puntuacionFinal,
            comentario: _comentarioController.text.isNotEmpty ? _comentarioController.text : null,
          )
        ]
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

                const SizedBox(height: 30),
                Text(_obtenerMecanicaActual() == 'RANKING' ? 'Selección de Podio' : 'Calificación', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                _buildMecanicaVotacion(_obtenerMecanicaActual()),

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

  Widget _buildMecanicaVotacion(String mecanica) {
    if (mecanica == 'REPARTO') return _buildSelectorReparto();
    if (mecanica == 'RANKING') return _buildSelectorRanking();
    return _buildSelectorNumerico();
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

  Widget _buildSelectorReparto() {
    double puntosMaximos = 100.0;
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
    if (s != null && s['puntosMaximos'] != null) {
      puntosMaximos = (s['puntosMaximos'] as num).toDouble();
    }
    
    double restantes = puntosMaximos - _puntosGastadosAnteriormente - _puntosReparto;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: restantes >= 0 ? Colors.blue.shade50 : Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: restantes >= 0 ? Colors.blue.shade200 : Colors.red.shade200),
          ),
          child: Text(
            'Puntos restantes: ${restantes.toInt()} / ${puntosMaximos.toInt()}',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: restantes >= 0 ? Colors.blue.shade700 : Colors.red),
          ),
        ),
        if (_puntosGastadosAnteriormente > 0)
          Text('Ya has gastado ${_puntosGastadosAnteriormente.toInt()} pts en otros proyectos.', style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 10),
        TextField(
          controller: _repartoController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Puntos a asignar', border: OutlineInputBorder(), prefixIcon: Icon(Icons.star_border)),
          onChanged: (val) {
            setState(() => _puntosReparto = double.tryParse(val) ?? 0.0);
          },
        ),
        Text('Recuerda que tienes un máximo de ${puntosMaximos.toInt()} puntos en total para distribuir entre todos los proyectos en esta categoría.', style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildSelectorRanking() {
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('1º Lugar (10 pts)'),
          selected: _posicionRanking == 1,
          onSelected: (val) => setState(() => _posicionRanking = val ? 1 : null),
          selectedColor: Colors.amber.shade300,
        ),
        ChoiceChip(
          label: const Text('2º Lugar (5 pts)'),
          selected: _posicionRanking == 2,
          onSelected: (val) => setState(() => _posicionRanking = val ? 2 : null),
          selectedColor: Colors.grey.shade400,
        ),
        ChoiceChip(
          label: const Text('3º Lugar (3 pts)'),
          selected: _posicionRanking == 3,
          onSelected: (val) => setState(() => _posicionRanking = val ? 3 : null),
          selectedColor: Colors.brown.shade300,
        ),
      ],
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