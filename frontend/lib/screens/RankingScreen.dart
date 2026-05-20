import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/EventoDTO.dart';
import '../models/RankingDTO.dart';
import '../models/VotacionDTO.dart';
import '../services/RankingService.dart';
import '../services/proyecto_service.dart';
import '../services/ganador_manual_service.dart';
import '../models/proyecto_feedback_dto.dart';
import '../services/session_manager.dart';

class RankingScreen extends StatefulWidget {
  final int? idEvento;
  final String? nombreEvento;
  final String? rolUsuario;

  const RankingScreen({
    super.key,
    this.idEvento,
    this.nombreEvento,
    this.rolUsuario,
  });

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final RankingService _rankingService = RankingService();
  final GanadorManualService _ganadorManualService = GanadorManualService();

  List<VotacionDTO> _votaciones = [];
  int? _votacionSeleccionada;
  String? _tipoRankingSeleccionado;
  Future<List<RankingDTO>>? _rankingFuture;

  List<Map<String, dynamic>> _ganadoresManuales = [];
  bool _tieneGanadoresManuales = false;

  List<EventoDTO> _eventos = [];
  EventoDTO? _eventoSeleccionado;

  @override
  void initState() {
    super.initState();
    if (widget.idEvento != null) {
      _cargarVotaciones(widget.idEvento!);
    } else {
      _cargarEventos();
    }
  }

  void _cargarEventos() async {
    try {
      final eventos = await _rankingService.obtenerEventos();
      if (mounted) setState(() => _eventos = eventos);
    } catch (e) {
      debugPrint('Error cargando eventos: $e');
    }
  }

  void _cargarVotaciones(int idEvento) async {
    try {
      final votaciones = await _rankingService.obtenerVotacionesPorEvento(idEvento);
      if (mounted) {
        setState(() {
          _votaciones = votaciones.cast<VotacionDTO>();
        });
      }
    } catch (e) {
      debugPrint("Error cargando votaciones: $e");
    }
  }

  void _alSeleccionarVotacion(int? idVotacion) {
    setState(() {
      _votacionSeleccionada = idVotacion;
      _tipoRankingSeleccionado = null;
      _rankingFuture = null;
      _ganadoresManuales = [];
      _tieneGanadoresManuales = false;
    });
    if (idVotacion != null) {
      _cargarGanadoresManuales(idVotacion);
    }
  }

  void _alSeleccionarTipoRanking(String? tipo) {
    setState(() {
      _tipoRankingSeleccionado = tipo;
      if (_votacionSeleccionada != null && tipo != null) {
        _rankingFuture = _rankingService.obtenerRanking(_votacionSeleccionada!, tipo);
      }
    });
  }

  Future<void> _cargarGanadoresManuales(int idVotacion) async {
    try {
      final tiene = await _ganadorManualService.tieneGanadoresManuales(idVotacion);
      final ganadores = await _ganadorManualService.obtenerGanadoresManuales(idVotacion);
      if (mounted) {
        setState(() {
          _tieneGanadoresManuales = tiene;
          _ganadoresManuales = ganadores;
        });
      }
    } catch (e) {
      debugPrint("Error cargando ganadores manuales: $e");
    }
  }

  bool get _puedeAsignarGanadores {
    final rol = widget.rolUsuario?.toUpperCase();
    return rol == 'ORGANIZADOR' || rol == 'JURADO';
  }

  void _mostrarDialogoAsignarGanador(List<RankingDTO> ranking) {
    int? idProyectoSeleccionado;
    int posicion = 1;
    final justificacionController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Asignar Ganador Manual'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(labelText: 'Proyecto ganador'),
                value: idProyectoSeleccionado,
                items: ranking.map((r) => DropdownMenuItem(
                  value: r.idProyecto,
                  child: Text(r.tituloProyecto),
                )).toList(),
                onChanged: (val) => setStateDialog(() => idProyectoSeleccionado = val),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: '1',
                decoration: const InputDecoration(labelText: 'Posicion (1 = primer lugar)'),
                keyboardType: TextInputType.number,
                onChanged: (val) => posicion = int.tryParse(val) ?? 1,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: justificacionController,
                decoration: const InputDecoration(labelText: 'Justificacion (opcional)'),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: idProyectoSeleccionado == null ? null : () async {
                try {
                  await _ganadorManualService.asignarGanador(
                    _votacionSeleccionada!,
                    idProyectoSeleccionado!,
                    posicion,
                    justificacionController.text,
                  );
                  if (mounted) {
                    Navigator.pop(ctx);
                    _cargarGanadoresManuales(_votacionSeleccionada!);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Ganador asignado correctamente'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmarRevertir() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revertir a automatico'),
        content: const Text('Se eliminaran todos los ganadores manuales y se volvera al ranking automatico. Estas seguro?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                await _ganadorManualService.revertirAAutomatico(_votacionSeleccionada!);
                if (mounted) {
                  Navigator.pop(ctx);
                  _cargarGanadoresManuales(_votacionSeleccionada!);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Revertido al ranking automatico'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Revertir'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Votify Analytics',
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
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
            child: Column(
              children: [
                _buildFiltersCard(),
                // Panel de ganadores manuales
                if (_tieneGanadoresManuales && _ganadoresManuales.isNotEmpty)
                  _buildGanadoresManualesPanel(),
                Expanded(
                  child: _rankingFuture == null
                      ? const Center(
                          child: Text(
                            'Selecciona la categoria\ny el tipo de ranking',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black45, fontSize: 16),
                          ),
                        )
                      : FutureBuilder<List<RankingDTO>>(
                          future: _rankingFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator(color: Colors.black54));
                            }
                            if (snapshot.hasError) {
                              return const Center(child: Text('Error al conectar con el backend'));
                            }
                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return const Center(child: Text('No hay datos disponibles para esta votacion'));
                            }

                            final ranking = snapshot.data!;
                            final votacionActiva = _votaciones.firstWhere(
                              (v) => v.id == _votacionSeleccionada,
                              orElse: () => VotacionDTO(
                                id: 0, nombre: '', votacionPopular: false,
                                votacionExperta: false, tipoMecanica: ''),
                            );
                            final double totalPuntos = ranking.fold(
                                0.0, (sum, item) => sum + item.puntuacionTotal);

                            return Column(
                              children: [
                                // Botones de accion para ORGANIZADOR/JURADO
                                if (_puedeAsignarGanadores)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: () => _mostrarDialogoAsignarGanador(ranking),
                                            icon: const Icon(Icons.emoji_events, size: 18),
                                            label: const Text('Asignar Ganador'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.amber,
                                              foregroundColor: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        if (_tieneGanadoresManuales) ...[
                                          const SizedBox(width: 8),
                                          ElevatedButton.icon(
                                            onPressed: _confirmarRevertir,
                                            icon: const Icon(Icons.undo, size: 18),
                                            label: const Text('Revertir'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.red,
                                              foregroundColor: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                Expanded(
                                  child: ListView.builder(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                    itemCount: ranking.length,
                                    itemBuilder: (context, index) {
                                      // Verificar si este proyecto tiene ganador manual asignado
                                      final ganadorManual = _ganadoresManuales.where(
                                        (g) => g['idProyecto'] == ranking[index].idProyecto,
                                      ).toList();
                                      final bool esGanadorManual = ganadorManual.isNotEmpty;

                                      return _ProjectCard(
                                        proyecto: ranking[index],
                                        index: index,
                                        votacion: votacionActiva,
                                        totalPuntos: totalPuntos,
                                        filtro: _tipoRankingSeleccionado,
                                        esGanadorManual: esGanadorManual,
                                        posicionManual: esGanadorManual
                                            ? ganadorManual.first['posicion']
                                            : null,
                                      );
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGanadoresManualesPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.emoji_events, color: Colors.amber, size: 16),
              SizedBox(width: 6),
              Text(
                'Ganadores asignados manualmente',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ..._ganadoresManuales.map((g) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Container(
                  width: 22, height: 22,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Colors.amber, shape: BoxShape.circle),
                  child: Text(
                    '${g['posicion']}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    g['nombreProyecto'] ?? 'Proyecto',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                if (_puedeAsignarGanadores)
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: Colors.red),
                    onPressed: () async {
                      await _ganadorManualService.eliminarGanador(g['id']);
                      _cargarGanadoresManuales(_votacionSeleccionada!);
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }

  Widget _buildFiltersCard() {
    VotacionDTO? votacionActiva;
    if (_votacionSeleccionada != null) {
      votacionActiva = _votaciones.firstWhere(
        (v) => v.id == _votacionSeleccionada,
        orElse: () => VotacionDTO(
            id: 0, nombre: '', votacionPopular: false,
            votacionExperta: false, tipoMecanica: ''),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.8)),
      ),
      child: Column(
        children: [
          if (widget.idEvento == null) ...[
            DropdownButtonFormField<EventoDTO>(
              decoration: const InputDecoration(labelText: 'Evento', border: InputBorder.none),
              value: _eventoSeleccionado,
              hint: _eventos.isEmpty ? const Text('Cargando eventos...') : const Text('Elige un evento'),
              items: _eventos.map((e) => DropdownMenuItem(value: e, child: Text(e.nombre))).toList(),
              onChanged: (evento) {
                setState(() {
                  _eventoSeleccionado = evento;
                  _votaciones = [];
                  _votacionSeleccionada = null;
                  _tipoRankingSeleccionado = null;
                  _rankingFuture = null;
                });
                if (evento != null) _cargarVotaciones(evento.id);
              },
            ),
          ] else
            Text(
              'Evento: ${widget.nombreEvento}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent),
              textAlign: TextAlign.center,
            ),
          const Divider(),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Categoria', border: InputBorder.none),
            value: _votaciones.any((v) => v.id == _votacionSeleccionada) ? _votacionSeleccionada : null,
            hint: _votaciones.isEmpty ? const Text("Cargando categorias...") : const Text("Elige la categoria"),
            items: _votaciones.map((v) => DropdownMenuItem(value: v.id, child: Text(v.nombre))).toList(),
            onChanged: _alSeleccionarVotacion,
          ),
          if (votacionActiva != null && (votacionActiva.votacionPopular || votacionActiva.votacionExperta)) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Tipo de Ranking:',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54)),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (votacionActiva.votacionPopular)
                          _buildRankingTab('POPULAR', 'Publico', _tipoRankingSeleccionado == 'POPULAR'),
                        if (votacionActiva.votacionExperta)
                          _buildRankingTab('EXPERTA', 'Jurado', _tipoRankingSeleccionado == 'EXPERTA'),
                      ],
                    ),
                  ),
                ],
              ),
            )
          ]
        ],
      ),
    );
  }

  Widget _buildRankingTab(String value, String title, bool isSelected) {
    return InkWell(
      onTap: () => _alSeleccionarTipoRanking(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)]
              : [],
        ),
        child: Text(
          title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.blueAccent : Colors.black54,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundDecor() {
    return Stack(
      children: [
        Positioned(
          top: 100, left: -50,
          child: Container(
            width: 200, height: 200,
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle),
          ),
        ),
        Positioned(
          bottom: 50, right: -50,
          child: Container(
            width: 250, height: 250,
            decoration: BoxDecoration(
              color: Colors.purpleAccent.withOpacity(0.05), shape: BoxShape.circle),
          ),
        ),
      ],
    );
  }
}

class _ProjectCard extends StatefulWidget {
  final RankingDTO proyecto;
  final int index;
  final VotacionDTO votacion;
  final double totalPuntos;
  final String? filtro;
  final bool esGanadorManual;
  final int? posicionManual;

  const _ProjectCard({
    required this.proyecto,
    required this.index,
    required this.votacion,
    required this.totalPuntos,
    this.filtro,
    this.esGanadorManual = false,
    this.posicionManual,
  });

  @override
  State<_ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<_ProjectCard> {
  bool _isExpanded = false;
  bool _isLoading = false;
  ProyectoFeedbackDTO? _feedback;
  final ProyectoService _proyectoService = ProyectoService();

  Future<void> _fetchFeedback() async {
    if (_feedback != null) return;
    setState(() => _isLoading = true);
    try {
      final list = await _proyectoService.obtenerFeedbackProyecto(
          widget.proyecto.idProyecto, filtro: widget.filtro);
      if (list.isNotEmpty) {
        final feedbackParaVotacion =
            list.where((f) => f.idVotacion == widget.votacion.id).toList();
        if (feedbackParaVotacion.isNotEmpty) {
          setState(() => _feedback = feedbackParaVotacion.first);
        }
      }
    } catch (e) {
      debugPrint('Error fetching feedback: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget trailingWidget;
    if (widget.votacion.tipoMecanica.toUpperCase() == 'RANKING') {
      trailingWidget = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${widget.index + 1}°',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
          const Text('Puesto', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      );
    } else if (widget.votacion.tipoMecanica.toUpperCase() == 'REPARTO') {
      trailingWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.proyecto.puntuacionTotal.toStringAsFixed(0),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(' / ${widget.totalPuntos.toStringAsFixed(0)} pts',
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      );
    } else {
      trailingWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.proyecto.puntuacionTotal.toStringAsFixed(1).replaceAll('.0', ''),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Text(' pts', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              // Badge dorado si es ganador manual
              color: widget.esGanadorManual
                  ? Colors.amber.withOpacity(0.15)
                  : Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: widget.esGanadorManual
                    ? Colors.amber.withOpacity(0.6)
                    : Colors.white.withOpacity(0.8),
                width: widget.esGanadorManual ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10, offset: const Offset(0, 5)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // Numero de posicion o trofeo si es ganador manual
                    if (widget.esGanadorManual)
                      Container(
                        width: 32, height: 32,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Colors.amber, shape: BoxShape.circle),
                        child: Text(
                          '${widget.posicionManual}',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      )
                    else
                      Text('${widget.index + 1}',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w300)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(widget.proyecto.tituloProyecto,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                              ),
                              if (widget.esGanadorManual)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Tooltip(
                                    message: 'Ganador asignado manualmente',
                                    child: Icon(Icons.emoji_events, color: Colors.amber, size: 18),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.votacion.nombre,
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black54),
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailingWidget,
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    setState(() => _isExpanded = !_isExpanded);
                    if (_isExpanded) _fetchFeedback();
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isExpanded ? 'Ocultar analiticas' : 'Ver analiticas de rendimiento',
                        style: const TextStyle(
                            color: Colors.blueAccent, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      Icon(
                        _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: Colors.blueAccent, size: 18,
                      ),
                    ],
                  ),
                ),
                if (_isExpanded) ...[
                  const SizedBox(height: 12),
                  const Divider(color: Colors.black12),
                  const SizedBox(height: 12),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator(color: Colors.blueAccent, strokeWidth: 2))
                  else if (_feedback == null || _feedback!.puntuacionTotal == null)
                    const Center(
                      child: Text(
                        "Aun no hay feedback disponible para este proyecto",
                        style: TextStyle(color: Colors.black54, fontSize: 14, fontStyle: FontStyle.italic),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    _buildFeedbackDetails(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackDetails() {
    Widget statsHeader = Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatBadge(Icons.people, '${_feedback!.totalVotantes ?? 0}', 'Votantes'),
          if (widget.votacion.tipoMecanica.toUpperCase() == 'REPARTO' ||
              widget.votacion.tipoMecanica.toUpperCase() == 'RANKING')
            _buildStatBadge(
              Icons.analytics,
              '${(_feedback!.totalVotantes != null && _feedback!.totalVotantes! > 0) ? ((_feedback!.puntuacionTotal ?? 0) / _feedback!.totalVotantes!).toStringAsFixed(1) : "0.0"}',
              'Media/Voto',
            ),
        ],
      ),
    );

    if (widget.votacion.tipoMecanica.toUpperCase() == 'MULTICRITERIO' &&
        _feedback!.desgloseCriterios.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          statsHeader,
          ..._feedback!.desgloseCriterios.map((crit) {
            bool isBest = _feedback!.mejorCriterio != null && crit.nombre == _feedback!.mejorCriterio;
            bool isWorst = _feedback!.peorCriterio != null && crit.nombre == _feedback!.peorCriterio && !isBest;
            Color barColor = isBest ? Colors.green : (isWorst ? Colors.redAccent : Colors.blueAccent);

            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      crit.nombre,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: (isBest || isWorst) ? FontWeight.bold : FontWeight.w500,
                        color: (isBest || isWorst) ? barColor : Colors.black87,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (crit.notaMedia / 10).clamp(0.0, 1.0),
                        backgroundColor: Colors.black12,
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${crit.notaMedia.toStringAsFixed(1)}/10',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: (isBest || isWorst) ? barColor : Colors.black54,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      );
    } else {
      return Column(
        children: [
          statsHeader,
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.blueAccent.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text('Total Acumulado', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(
                    '${_feedback!.puntuacionTotal?.toStringAsFixed(1).replaceAll('.0', '')} Puntos',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
  }

  Widget _buildStatBadge(IconData icon, String value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: Colors.blueAccent),
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ],
    );
  }
}