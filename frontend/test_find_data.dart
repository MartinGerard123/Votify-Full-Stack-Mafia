import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  try {
    print('1. Get all events');
    final evRes = await http.get(Uri.parse('http://localhost:8080/api/eventos'));
    if (evRes.statusCode == 200) {
      List eventos = jsonDecode(evRes.body);
      for (var ev in eventos) {
        int idEvento = ev['id'];
        final votRes = await http.get(Uri.parse('http://localhost:8080/api/votaciones/evento/$idEvento'));
        if (votRes.statusCode == 200) {
          List votaciones = jsonDecode(votRes.body);
          for (var vot in votaciones) {
            int idVotacion = vot['id'];
            final rankRes = await http.get(Uri.parse('http://localhost:8080/api/votaciones/$idVotacion/ranking'));
            if (rankRes.statusCode == 200) {
              List ranking = jsonDecode(rankRes.body);
              for (var proj in ranking) {
                int idProyecto = proj['idProyecto'] ?? proj['id_proyecto'] ?? proj['id'] ?? 0;
                print('Ev:$idEvento Vot:$idVotacion Proj:$idProyecto Pts:${proj["puntuacionTotal"]}');
                
                final fbRes = await http.get(Uri.parse('http://localhost:8080/api/proyectos/$idProyecto/feedback'));
                print(' -> FB status: ${fbRes.statusCode} Body: ${fbRes.body}');
              }
            }
          }
        }
      }
    }
  } catch(e) {
    print('Error: $e');
  }
}
