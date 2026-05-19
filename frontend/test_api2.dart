import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('Fetching events...');
  try {
    // Try to get all projects for event 1
    final pRes = await http.get(Uri.parse('http://localhost:8080/api/proyectos/evento/1'));
    if (pRes.statusCode == 200) {
      List proys = jsonDecode(pRes.body);
      for (var p in proys) {
        int id = p['id'] ?? p['idProyecto'] ?? 0;
        print('Proyecto ID: $id');
        
        final fbRes = await http.get(Uri.parse('http://localhost:8080/api/proyectos/$id/feedback?filtro=POPULAR'));
        print(' Feedback: ${fbRes.body}');
        
        final fbRes2 = await http.get(Uri.parse('http://localhost:8080/api/proyectos/$id/feedback?filtro=EXPERTA'));
        print(' Feedback (EXPERTA): ${fbRes2.body}');
      }
    } else {
      print('Status: ${pRes.statusCode}');
    }
  } catch(e) {
    print('Error: $e');
  }
}
