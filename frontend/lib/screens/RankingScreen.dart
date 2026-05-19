import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/RankingDTO.dart';
import '../models/EventoDTO.dart';
import '../models/VotacionDTO.dart';
import '../services/RankingService.dart';
import '../services/proyecto_service.dart';
import '../models/proyecto_feedback_dto.dart';

class RankingScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;

  const RankingScreen({
    super.key, 
    required this.idEvento, 
    required this.nombreEvento,
  });

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  final RankingService _rankingService = RankingService();

  List<VotacionDTO> _votaciones = [];
  int? _votacionSeleccionada;
  
  String? _tipoRankingSeleccionado;

  Future<List<RankingDTO>>? _rankingFuture;

  @override
  void initState() {
    super.initState();
    _cargarVotaciones();
  }

  void _cargarVotaciones() async {
    try {
      final votaciones = await _rankingService.obtenerVotacionesPorEvento(widget.idEvento);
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
    });
  }

  
  void _alSeleccionarTipoRanking(String? tipo) {
    setState(() {
      _tipoRankingSeleccionado = tipo;
      if (_votacionSeleccionada != null && tipo != null) {
        _rankingFuture = _rankingService.obtenerRanking(_votacionSeleccionada!, tipo);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Votify Analytics', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
        centerTitle: true,
        backgroundColor: Colors.white.withOpacity(0.5),
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(color: Colors.transparent)),
        ),
      ),
      body: Stack(
        children: [
          _buildBackgroundDecor(),
          SafeArea(
            child: Column(
              children: [
                _buildFiltersCard(),
                Expanded(
                  child: _rankingFuture == null
                      ? const Center(
                          child: Text(
                            'Selecciona la categoría\ny el tipo de ranking',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black45, fontSize: 16),
                          ),
                        )
                      : FutureBuilder<List<RankingDTO>>(
                          future: _rankingFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black54));
                            if (snapshot.hasError) return const Center(child: Text('Error al conectar con el backend'));
                            if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text('No hay datos disponibles para esta votación'));

                            final ranking = snapshot.data!;
                            final votacionActiva = _votaciones.firstWhere((v) => v.id == _votacionSeleccionada, orElse: () => VotacionDTO(id: 0, nombre: '', votacionPopular: false, votacionExperta: false, tipoMecanica: ''));
                            final double totalPuntos = ranking.fold(0.0, (sum, item) => sum + item.puntuacionTotal);

                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              itemCount: ranking.length,
                              itemBuilder: (context, index) => _ProjectCard(
                                proyecto: ranking[index],
                                index: index,
                                votacion: votacionActiva,
                                totalPuntos: totalPuntos,
                                filtro: _tipoRankingSeleccionado,
                              ),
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

  Widget _buildFiltersCard() {
    VotacionDTO? votacionActiva;
    if (_votacionSeleccionada != null) {
      votacionActiva = _votaciones.firstWhere(
        (v) => v.id == _votacionSeleccionada,
        orElse: () => VotacionDTO(id: 0, nombre: '', votacionPopular: false, votacionExperta: false, tipoMecanica: ''),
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
          Text(
            'Evento: ${widget.nombreEvento}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent),
            textAlign: TextAlign.center,
          ),
          const Divider(),
          
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Categoría', border: InputBorder.none),
            value: _votaciones.any((v) => v.id == _votacionSeleccionada) ? _votacionSeleccionada : null,
            hint: _votaciones.isEmpty ? const Text("Cargando categorías...") : const Text("Elige la categoría"),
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
                  const Text('Tipo de Ranking:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54)),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (votacionActiva.votacionPopular)
                          _buildRankingTab('POPULAR', 'Público', _tipoRankingSeleccionado == 'POPULAR'),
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
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : [],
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
        Positioned(top: 100, left: -50, child: Container(width: 200, height: 200, decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle))),
        Positioned(bottom: 50, right: -50, child: Container(width: 250, height: 250, decoration: BoxDecoration(color: Colors.purpleAccent.withOpacity(0.05), shape: BoxShape.circle))),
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

  const _ProjectCard({
    required this.proyecto,
    required this.index,
    required this.votacion,
    required this.totalPuntos,
    this.filtro,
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
      print('Fetching feedback for project: \${widget.proyecto.idProyecto}, votacion: \${widget.votacion.id}, filtro: \${widget.filtro}');
      final list = await _proyectoService.obtenerFeedbackProyecto(widget.proyecto.idProyecto, filtro: widget.filtro);
      print('Feedback list length: \${list.length}');
      if (list.isNotEmpty) {
        final feedbackParaVotacion = list.where((f) => f.idVotacion == widget.votacion.id).toList();
        print('Feedback filtered length: \${feedbackParaVotacion.length}');
        if (feedbackParaVotacion.isNotEmpty) {
          setState(() {
            _feedback = feedbackParaVotacion.first;
            print('Feedback assigned! PuntuacionTotal: \${_feedback!.puntuacionTotal}');
          });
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
          Text('${widget.index + 1}º', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
          const Text('Puesto', style: TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      );
    } else if (widget.votacion.tipoMecanica.toUpperCase() == 'REPARTO') {
      trailingWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.proyecto.puntuacionTotal.toStringAsFixed(0), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(' / ${widget.totalPuntos.toStringAsFixed(0)} pts', style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      );
    } else {
      trailingWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.proyecto.puntuacionTotal.toStringAsFixed(1).replaceAll('.0', ''), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
              color: Colors.white.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.8)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('${widget.index + 1}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w300)),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.proyecto.tituloProyecto, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.votacion.nombre,
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black54),
                            ),
                          ),
                        ],
                      )),
                    trailingWidget,
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    setState(() {
                      _isExpanded = !_isExpanded;
                    });
                    if (_isExpanded) {
                      _fetchFeedback();
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isExpanded ? 'Ocultar analíticas' : 'Ver analíticas de rendimiento',
                        style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      Icon(_isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: Colors.blueAccent, size: 18),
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
                        "Aún no hay feedback disponible para este proyecto",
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
          if (widget.votacion.tipoMecanica.toUpperCase() == 'REPARTO' || widget.votacion.tipoMecanica.toUpperCase() == 'RANKING')
            _buildStatBadge(Icons.analytics, '${(_feedback!.totalVotantes != null && _feedback!.totalVotantes! > 0) ? ((_feedback!.puntuacionTotal ?? 0) / _feedback!.totalVotantes!).toStringAsFixed(1) : "0.0"}', 'Media/Voto'),
        ],
      ),
    );

    if (widget.votacion.tipoMecanica.toUpperCase() == 'MULTICRITERIO' && _feedback!.desgloseCriterios.isNotEmpty) {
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
                      style: TextStyle(fontSize: 13, fontWeight: (isBest || isWorst) ? FontWeight.bold : FontWeight.w500, color: (isBest || isWorst) ? barColor : Colors.black87),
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
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: (isBest || isWorst) ? barColor : Colors.black54),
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
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueAccent),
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
          decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: Colors.blueAccent),
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ],
    );
  }
}