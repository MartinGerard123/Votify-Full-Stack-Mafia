import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  try {
    final r = await http.post(
      Uri.parse('http://localhost:8080/api/usuarios/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': 'aaron@mafia.com', 'password': '123'})
    );
    final token = jsonDecode(r.body)['token'];
    
    // Test assigning self to event 67 as PUBLICO using /participantes
    print('Testing /participantes endpoint');
    final pr = await http.post(
      Uri.parse('http://localhost:8080/api/eventos/67/participantes'),
      headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
      },
      body: jsonEncode({'email': 'aaron@mafia.com', 'rol': 'PUBLICO'})
    );
    print('Status: ${pr.statusCode}');
    print('Body: ${pr.body}');
  } catch (e) {
    print(e);
  }
}
