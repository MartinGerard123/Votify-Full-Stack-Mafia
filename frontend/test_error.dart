import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  try {
    print('Testing Ranking API...');
    final rReq = await http.get(Uri.parse('http://localhost:8080/api/votaciones/1/ranking?filtro=POPULAR'));
    print('Ranking Code: ${rReq.statusCode}');
    print('Ranking Body: ${rReq.body}');
  } catch(e) {
    print('Error Ranking: $e');
  }

  try {
    print('\nTesting Projects API...');
    final pReq = await http.get(Uri.parse('http://localhost:8080/api/proyectos/evento/1'));
    print('Projects Code: ${pReq.statusCode}');
    print('Projects Body: ${pReq.body}');
  } catch(e) {
    print('Error Projects: $e');
  }

  try {
    print('\nTesting Feedback API...');
    final fReq = await http.get(Uri.parse('http://localhost:8080/api/proyectos/1/feedback?filtro=POPULAR'));
    print('Feedback Code: ${fReq.statusCode}');
    print('Feedback Body: ${fReq.body}');
  } catch(e) {
    print('Error Feedback: $e');
  }
}
