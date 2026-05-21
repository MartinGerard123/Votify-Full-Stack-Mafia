import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final List<Map<String, String>> _faqs = [
    {
      'pregunta': '¿Qué es Votify?',
      'respuesta':
          'Votify es una plataforma de gestión de votaciones y eventos que permite a organizadores crear eventos, configurar categorías de votación y gestionar participantes. Los participantes pueden registrar sus proyectos y recibir evaluaciones del jurado y del público.',
    },
    {
      'pregunta': '¿Cómo puedo unirme a un evento?',
      'respuesta':
          'Accede a la pestaña "Disponibles" en la pantalla principal. Verás los eventos a los que aún puedes unirte. Pulsa el icono de persona (verde) para unirte como público, o el icono de caja azul para registrar tu proyecto como participante. Solo podrás unirte si el evento no está finalizado.',
    },
    {
      'pregunta': '¿Cuáles son los roles disponibles?',
      'respuesta':
          'Existen cuatro roles: Organizador (crea y gestiona el evento, configura votaciones y participantes), Jurado (evalúa los proyectos en votaciones expertas), Participante (registra proyectos y recibe feedback) y Público (vota en categorías populares y visualiza proyectos).',
    },
    {
      'pregunta': '¿Cómo funciona el sistema de votación?',
      'respuesta':
          'Votify soporta cuatro mecánicas de votación: Estándar (puntuación del 1 al 10), Reparto (distribuir puntos entre proyectos), Ranking (ordenar proyectos por preferencia) y Multicriterio (evaluar según criterios con pesos ponderados). El organizador elige la mecánica al crear cada categoría.',
    },
    {
      'pregunta': '¿Puedo votar por mi propio proyecto?',
      'respuesta':
          'Depende de la configuración del evento. El organizador puede activar o desactivar el autovoto por cada categoría de votación. Si el autovoto está desactivado, al intentar votar por tu propio proyecto verás un mensaje de "Bloqueado".',
    },
    {
      'pregunta': '¿Cuándo puedo ver los resultados y el ranking?',
      'respuesta':
          'El organizador puede consultar el ranking en cualquier momento desde el icono de trofeo en la lista de eventos. Los participantes y el público podrán ver los resultados una vez el evento esté finalizado. Los comentarios del jurado también se muestran al finalizar el evento.',
    },
    {
      'pregunta': '¿Qué es la asignación manual de ganadores?',
      'respuesta':
          'El organizador o el jurado pueden intervenir en el ranking automático para asignar manualmente los ganadores de cada categoría antes de cerrar el evento. Esta opción está disponible en la pantalla de Rankings. También es posible revertir la asignación manual y volver al ranking automático.',
    },
    {
      'pregunta': '¿Cómo puedo editar mi perfil?',
      'respuesta':
          'Pulsa sobre tu avatar en la esquina superior derecha de la pantalla principal. Desde allí podrás cambiar tu nombre, contraseña y foto de perfil. Los cambios se guardan al pulsar "Guardar Cambios".',
    },
    {
      'pregunta': '¿Qué hago si el sistema muestra un error al cargar eventos?',
      'respuesta':
          'Si ves un mensaje de error al cargar los eventos, asegúrate de que tienes conexión a internet y que el servidor está disponible. Puedes pulsar el botón "Reintentar" para volver a cargar los datos. Si el problema persiste, contacta con el administrador del sistema.',
    },
    {
      'pregunta': '¿Cómo se calculan los premios de cada categoría?',
      'respuesta':
          'Los premios son configurados por el organizador en cada categoría de votación. Cada premio tiene un nombre, un orden (posición) y opcionalmente una cuantía o trofeo. Los premios se asignan automáticamente según el ranking final o manualmente si el organizador interviene.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F4F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text(
          'Preguntas Frecuentes',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.help_outline, color: Colors.blue.shade600, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Centro de Ayuda',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Encuentra respuestas a las preguntas más comunes sobre Votify.',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Lista de FAQs
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _faqs.length,
              itemBuilder: (context, index) {
                return _FaqItem(
                  pregunta: _faqs[index]['pregunta']!,
                  respuesta: _faqs[index]['respuesta']!,
                  index: index,
                );
              },
            ),
          ),
          // Footer
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Text(
              '¿No encuentras lo que buscas? Contacta con el administrador del evento.',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.black45),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem extends StatefulWidget {
  final String pregunta;
  final String respuesta;
  final int index;

  const _FaqItem({
    required this.pregunta,
    required this.respuesta,
    required this.index,
  });

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _expandido ? Colors.blue.shade200 : Colors.transparent,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => _expandido = !_expandido),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _expandido ? Colors.blue : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${widget.index + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _expandido ? Colors.white : Colors.black54,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.pregunta,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      Icon(
                        _expandido ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: _expandido ? Colors.blue : Colors.black45,
                        size: 20,
                      ),
                    ],
                  ),
                  if (_expandido) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Colors.black12),
                    const SizedBox(height: 12),
                    Text(
                      widget.respuesta,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Colors.black54,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}