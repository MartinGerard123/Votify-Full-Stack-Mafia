import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:io';

void main() async {
  print('Starting check...');
  
  // We don't have a token, but let's see if we get a 401 or data
  // Wait, SecurityConfig says permitAll(), so we should get data!
  
  try {
    // Check ranking first
    final rankingRes = await http.get(Uri.parse('http://localhost:8080/api/votaciones/1/ranking?filtro=POPULAR'));
    print('Ranking status: ${rankingRes.statusCode}');
    if (rankingRes.statusCode == 200) {
      print('Ranking: ${rankingRes.body}');
      List data = jsonDecode(rankingRes.body);
      if (data.isNotEmpty) {
        int idProyecto = data[0]['idProyecto'];
        print('First project ID: $idProyecto');
        
        // Fetch feedback
        final fbRes = await http.get(Uri.parse('http://localhost:8080/api/proyectos/$idProyecto/feedback?filtro=POPULAR'));
        print('Feedback status: ${fbRes.statusCode}');
        print('Feedback: ${fbRes.body}');
      }
    }
  } catch(e) {
    print('Error: $e');
  }
}
