import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/session_manager.dart';
import '../services/voto_service.dart';
import '../services/criterio_service.dart';
import '../models/voto_bulk_dto.dart';
import '../models/votacion_criterio_dto.dart';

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
  final _criterioService = CriterioService();
  final _comentarioController = TextEditingController();
  final _repartoController = TextEditingController();

  int _puntuacionSeleccionada = 0;
  double _puntosReparto = 0;
  int? _posicionRanking;
  double _puntosGastadosAnteriormente = 0.0;
  List<dynamic> _sesionesVotacion = [];
  bool _enviando = false;
  bool _cargandoSesiones = true;

  // Estado para MULTICRITERIO
  List<VotacionCriterioDTO> _criteriosMulticriterio = [];
  Map<int, double> _notasMulticriterio = {};
  List<double> _puntuacionesEmitidasRanking = [];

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

  // Obtiene las sesiones de votación del evento.
  Future<void> _cargarSesiones() async {
    try {
      final sesiones = await _votoService.obtenerSesionesVotacion(widget.idEvento);
      setState(() {
        _sesionesVotacion = sesiones;
        _cargandoSesiones = false;
      });
      _cargarPuntosGastadosSiEsReparto(widget.idVotacion);
      if (_obtenerMecanicaActual() == 'MULTICRITERIO') {
        await _cargarCriteriosMulticriterio(widget.idVotacion);
      }
      if (_obtenerMecanicaActual() == 'RANKING') {
        await _cargarPuntuacionesEmitidasRanking(widget.idVotacion);
      }
    } catch (e) {
      setState(() => _cargandoSesiones = false);
    }
  }

  Future<void> _cargarPuntosGastadosSiEsReparto(int idVotacion) async {
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == idVotacion, orElse: () => null);
    if (s != null && s['tipoMecanica'] == 'REPARTO') {
      try {
        final int idUsr = SessionManager.idUsuario ?? 0;
        final gastados = await _votoService.obtenerPuntosGastados(idVotacion, idUsr);
        if (mounted) setState(() => _puntosGastadosAnteriormente = gastados);
      } catch (e) {
      }
    }
  }

  Future<void> _cargarPuntuacionesEmitidasRanking(int idVotacion) async {
    try {
      final int idUsr = SessionManager.idUsuario ?? 0;
      final url = Uri.parse('http://127.0.0.1:8080/api/votaciones/$idVotacion/puntuaciones-emitidas/usuario/$idUsr');
      final response = await http.get(url, headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer ${SessionManager.token}',
      });
      if (response.statusCode == 200) {
        final List<dynamic> datos = json.decode(response.body);
        if (mounted) {
          setState(() {
            _puntuacionesEmitidasRanking = datos.map((e) => (e as num).toDouble()).toList();
          });
        }
      }
    } catch (e) {
      debugPrint('Error obteniendo puntuaciones ranking: $e');
    }
  }

  Future<void> _cargarCriteriosMulticriterio(int idVotacion) async {
    try {
      final criterios = await _criterioService.obtenerCriteriosDeVotacion(idVotacion);
      if (mounted) {
        setState(() {
          _criteriosMulticriterio = criterios;
        });
      }
    } catch (e) {
      // La votación podría no tener criterios aún; no es un error fatal
    }
  }

  String _obtenerMecanicaActual() {
    if (_sesionesVotacion.isEmpty) return 'ESTANDAR';
    final s = _sesionesVotacion.firstWhere((v) => v['id'] == widget.idVotacion, orElse: () => null);
    return s != null ? (s['tipoMecanica'] ?? 'ESTANDAR') : 'ESTANDAR';
  }

  Future<void> _enviarVoto() async {
    final mecanica = _obtenerMecanicaActual();

    // ─── MULTICRITERIO ────────────────────────────────────────────────────────
    if (mecanica == 'MULTICRITERIO') {
      for (final c in _criteriosMulticriterio) {
        final nota = _notasMulticriterio[c.idCriterio];
        if (nota == null) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Ingresa una nota para: ${c.nombre}')));
          return;
        }
        if (nota < c.valorMin || nota > c.valorMax) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  'La nota de "${c.nombre}" debe estar entre '
                  '${c.valorMin.toStringAsFixed(0)} y ${c.valorMax.toStringAsFixed(0)}')));
          return;
        }
      }

      final notas = _criteriosMulticriterio
          .map((c) => {'idCriterio': c.idCriterio, 'nota': _notasMulticriterio[c.idCriterio]!})
          .toList();

      setState(() => _enviando = true);
      try {
        await _votoService.enviarVotoMulticriterio(
          idUsuario: SessionManager.idUsuario ?? 0,
          idVotacion: widget.idVotacion,
          idProyecto: widget.idProyecto,
          comentario: _comentarioController.text.isNotEmpty ? _comentarioController.text : null,
          notas: notas,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('¡Evaluación enviada con éxito!'), backgroundColor: Colors.green));
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
        }
      } finally {
        if (mounted) setState(() => _enviando = false);
      }
      return;
    }

    // ─── MÉTODOS EXISTENTES (sin alteraciones) ────────────────────────────────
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

      if (_posicionRanking == 1) puntuacionFinal = 10.0;
      if (_posicionRanking == 2) puntuacionFinal = 5.0;
      if (_posicionRanking == 3) puntuacionFinal = 3.0;
    }

    setState(() => _enviando = true);
    try {
      await _votoService.enviarVotacionBulk(VotoBulkDTO(
        idVotacion: widget.idVotacion,
        idParticipante: 0,
        idUsuario: SessionManager.idUsuario ?? 0,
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
                Text(
                  _obtenerMecanicaActual() == 'RANKING'
                      ? 'Selección de Podio'
                      : _obtenerMecanicaActual() == 'MULTICRITERIO'
                          ? 'Evaluación por Criterios'
                          : 'Calificación',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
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
    if (mecanica == 'MULTICRITERIO') return _buildSelectorMulticriterio();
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
    final bool usado1 = _puntuacionesEmitidasRanking.contains(10.0);
    final bool usado2 = _puntuacionesEmitidasRanking.contains(5.0);
    final bool usado3 = _puntuacionesEmitidasRanking.contains(3.0);

    int restantes = 3 - _puntuacionesEmitidasRanking.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: restantes > 0 ? Colors.amber.shade50 : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: restantes > 0 ? Colors.amber.shade200 : Colors.grey.shade400),
          ),
          child: Text(
            'Te quedan $restantes posiciones por asignar en el podio.',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: restantes > 0 ? Colors.amber.shade800 : Colors.grey.shade700),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(usado1 ? '1º Lugar (Usado)' : '1º Lugar (10 pts)'),
              selected: _posicionRanking == 1,
              onSelected: usado1 ? null : (val) => setState(() => _posicionRanking = val ? 1 : null),
              selectedColor: Colors.amber.shade300,
              disabledColor: Colors.grey.shade200,
            ),
            ChoiceChip(
              label: Text(usado2 ? '2º Lugar (Usado)' : '2º Lugar (5 pts)'),
              selected: _posicionRanking == 2,
              onSelected: usado2 ? null : (val) => setState(() => _posicionRanking = val ? 2 : null),
              selectedColor: Colors.grey.shade400,
              disabledColor: Colors.grey.shade200,
            ),
            ChoiceChip(
              label: Text(usado3 ? '3º Lugar (Usado)' : '3º Lugar (3 pts)'),
              selected: _posicionRanking == 3,
              onSelected: usado3 ? null : (val) => setState(() => _posicionRanking = val ? 3 : null),
              selectedColor: Colors.brown.shade300,
              disabledColor: Colors.grey.shade200,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSelectorMulticriterio() {
    if (_criteriosMulticriterio.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.purple.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.purple.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.tune, color: Colors.purple.shade700, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Evalúa cada criterio. El sistema calculará el promedio ponderado automáticamente.',
                  style: TextStyle(fontSize: 12, color: Colors.purple.shade700),
                ),
              ),
            ],
          ),
        ),
        ..._criteriosMulticriterio.map((c) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(c.nombre,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: Colors.blue.shade100, borderRadius: BorderRadius.circular(10)),
                      child: Text('Peso: ${c.peso.toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 11, color: Colors.blue)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextField(
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: 'Entre ${c.valorMin.toStringAsFixed(0)} y ${c.valorMax.toStringAsFixed(0)}',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                    suffixText: '/ ${c.valorMax.toStringAsFixed(0)}',
                    isDense: true,
                  ),
                  onChanged: (val) {
                    final nota = double.tryParse(val);
                    setState(() {
                      if (nota != null) {
                        _notasMulticriterio[c.idCriterio] = nota;
                      } else {
                        _notasMulticriterio.remove(c.idCriterio);
                      }
                    });
                  },
                ),
                Text('Rango: ${c.valorMin.toStringAsFixed(0)} – ${c.valorMax.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          );
        }),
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
