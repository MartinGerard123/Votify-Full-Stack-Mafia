import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/VotacionDTO.dart';
import '../models/ProgresoVotacionDTO.dart';
import '../services/RankingService.dart';

class PanelProgresoScreen extends StatefulWidget {
  final int idEvento;
  final String nombreEvento;

  const PanelProgresoScreen({
    super.key,
    required this.idEvento,
    required this.nombreEvento,
  });

  @override
  State<PanelProgresoScreen> createState() => _PanelProgresoScreenState();
}

class _PanelProgresoScreenState extends State<PanelProgresoScreen> {
  final RankingService _rankingService = RankingService();
  
  bool _isLoadingCategorias = true;
  bool _isLoadingProgreso = false;
  
  List<VotacionDTO> _votaciones = [];
  VotacionDTO? _votacionSeleccionada;
  ProgresoVotacionDTO? _progresoActual;
  bool _verRankingExperto = false;

  @override
  void initState() {
    super.initState();
    _cargarVotaciones();
  }

  Future<void> _cargarVotaciones() async {
    try {
      final votaciones = await _rankingService.obtenerVotacionesPorEvento(widget.idEvento);
      setState(() {
        _votaciones = votaciones.cast<VotacionDTO>();
        _isLoadingCategorias = false;
        if (_votaciones.isNotEmpty) {
          _votacionSeleccionada = _votaciones.first;
          _cargarProgreso(_votacionSeleccionada!);
        }
      });
    } catch (e) {
      setState(() => _isLoadingCategorias = false);
      debugPrint('Error cargando votaciones: $e');
    }
  }

  Future<void> _cargarProgreso(VotacionDTO votacion) async {
    setState(() => _isLoadingProgreso = true);
    try {
      final progreso = await _rankingService.obtenerProgresoVotacion(votacion.id);
      setState(() {
        _progresoActual = progreso;
        _verRankingExperto = progreso.esExperta && !progreso.esPopular;
        if (progreso.esExperta && progreso.esPopular) {
          _verRankingExperto = false; // Por defecto popular si es mixta
        }
      });
    } catch (e) {
      debugPrint('Error cargando progreso: $e');
    } finally {
      setState(() => _isLoadingProgreso = false);
    }
  }

  String _formatearMetrica(double valor, String mecanica) {
    final mecA = mecanica.toUpperCase();
    if (mecA.contains('MULTICRITERIO') || mecA.contains('PUNTUACION')) {
      return '⭐ ${valor.toStringAsFixed(2)} / 10';
    } else if (mecA.contains('REPARTO') || mecA.contains('PUNTOS')) {
      return '🏆 ${valor.toInt()} pts';
    } else if (mecA.contains('RANKING') || mecA.contains('POSICION')) {
      return '🥇 ${valor.toInt()} pts pond.';
    }
    return '${valor.toStringAsFixed(2)} pts';
  }

  double _obtenerMaximoRanking(List<ItemProgresoDTO> ranking) {
    if (_progresoActual == null || ranking.isEmpty) return 1.0;
    final mecA = _progresoActual!.mecanica.toUpperCase();
    
    // Para multicriterio el máximo es 10. Para puntos, es la nota más alta + 10% margen.
    if (mecA.contains('MULTICRITERIO') || mecA.contains('PUNTUACION')) return 10.0;
    
    double max = ranking.map((e) => e.valor).reduce((a, b) => a > b ? a : b);
    return max == 0 ? 1.0 : max * 1.1; 
  }

  Color _getColorEstado(String estado) {
    switch (estado.toUpperCase()) {
      case 'ACTIVA': return Colors.green;
      case 'PAUSADA': return Colors.orange;
      case 'FINALIZADA': return Colors.red;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Text('Panel de Progreso: ${widget.nombreEvento}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: _isLoadingCategorias
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Selector de Categoría
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Categoría / Mecánica', 
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 10),
                      if (_votaciones.isEmpty)
                        const Text('No hay categorías configuradas.', style: TextStyle(color: Colors.red))
                      else
                        DropdownButtonFormField<VotacionDTO>(
                          decoration: const InputDecoration(border: OutlineInputBorder()),
                          value: _votacionSeleccionada,
                          items: _votaciones.map((v) => DropdownMenuItem(
                            value: v, 
                            child: Text(v.nombre)
                          )).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _votacionSeleccionada = val);
                              _cargarProgreso(val);
                            }
                          },
                        ),
                    ],
                  ),
                ),

                Expanded(
                  child: _isLoadingProgreso
                      ? const Center(child: CircularProgressIndicator())
                      : _progresoActual == null
                          ? const Center(child: Text('Selecciona una categoría para ver su progreso.'))
                          : SingleChildScrollView(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildGlobalIndicators(),
                                  const SizedBox(height: 24),
                                _buildRankingSection(),
                                ],
                              ),
                            ),
                ),
              ],
            ),
    );
  }

  Widget _buildGlobalIndicators() {
    final estado = _progresoActual!.estado;
    final fechaCierre = _progresoActual!.fechaCierre;
    final total = _progresoActual!.participacionTotal;
    final esPop = _progresoActual!.esPopular;
    final esExp = _progresoActual!.esExperta;
    
    String tipoVotacion = 'Desconocido';
    if (esPop && esExp) tipoVotacion = 'Mixta (Público y Jurado)';
    else if (esPop) tipoVotacion = 'Solo Público';
    else if (esExp) tipoVotacion = 'Solo Jurado';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _IndicatorCard(
                icon: Icons.info_outline,
                title: 'Estado Actual',
                value: estado,
                valueColor: _getColorEstado(estado),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _IndicatorCard(
                icon: Icons.timer_outlined,
                title: 'Cierre Programado',
                value: fechaCierre != null ? DateFormat('dd/MM HH:mm').format(fechaCierre) : 'Sin cierre',
                valueColor: Colors.blueAccent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _IndicatorCard(
                icon: Icons.how_to_vote_outlined,
                title: 'Participación',
                value: '$total votos',
                valueColor: Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _IndicatorCard(
                icon: Icons.groups_outlined,
                title: 'Tipo Votación',
                value: tipoVotacion,
                valueColor: Colors.teal,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRankingSection() {
    final mixta = _progresoActual!.esPopular && _progresoActual!.esExperta;
    final currentList = _verRankingExperto ? _progresoActual!.rankingExperto : _progresoActual!.rankingPopular;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Ranking Provisional',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            if (mixta)
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTabButton('Popular', !_verRankingExperto),
                    _buildTabButton('Experto', _verRankingExperto),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _buildRankingList(currentList),
      ],
    );
  }

  Widget _buildTabButton(String title, bool isSelected) {
    return InkWell(
      onTap: () => setState(() => _verRankingExperto = title == 'Experto'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected ? [const BoxShadow(color: Colors.black12, blurRadius: 4)] : [],
        ),
        child: Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
      ),
    );
  }

  Widget _buildRankingList(List<ItemProgresoDTO> ranking) {
    if (ranking.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Text('Aún no hay votos para mostrar en este ranking.'),
      );
    }

    final maxValor = _obtenerMaximoRanking(ranking);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: ranking.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = ranking[index];
          final porcentaje = (item.valor / maxValor).clamp(0.0, 1.0);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                SizedBox(width: 28, child: Text('${index + 1}.', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                Expanded(
                  flex: 2,
                  child: Text(item.nombreProyecto, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
                ),
                Expanded(
                  flex: 3,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(height: 12, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(6))),
                      LayoutBuilder(builder: (context, constraints) {
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          height: 12,
                          width: constraints.maxWidth * porcentaje,
                          decoration: BoxDecoration(color: Colors.blueAccent, borderRadius: BorderRadius.circular(6)),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: Text(_formatearMetrica(item.valor, _progresoActual!.mecanica),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _IndicatorCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color valueColor;

  const _IndicatorCard({required this.icon, required this.title, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [
        BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 1, blurRadius: 4, offset: const Offset(0, 2)),
      ]),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.grey[600], size: 24),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 14), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}