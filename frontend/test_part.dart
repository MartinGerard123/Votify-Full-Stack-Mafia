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
    
    // We don't know an exact event ID, let's just get the user's events first to find an ID
    final evR = await http.get(
      Uri.parse('http://localhost:8080/api/eventos'),
      headers: {'Authorization': 'Bearer $token'}
    );
    final evs = jsonDecode(utf8.decode(evR.bodyBytes)) as List;
    if (evs.isEmpty) {
      print('No events');
      return;
    }
    
    final evId = evs[0]['id'];
    
    final pr = await http.get(
      Uri.parse('http://localhost:8080/api/eventos/$evId/participantes'),
      headers: {'Authorization': 'Bearer $token'}
    );
    print(pr.body);
  } catch (e) {
    print(e);
  }
}
