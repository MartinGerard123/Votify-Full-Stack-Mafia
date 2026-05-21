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
    final idU = jsonDecode(r.body)['idUsuario'];
    
    final evR = await http.get(
      Uri.parse('http://localhost:8080/api/eventos'),
      headers: {'Authorization': 'Bearer $token'}
    );
    final evs = jsonDecode(utf8.decode(evR.bodyBytes)) as List;
    final evId = evs[0]['id'];
    
    final pr = await http.post(
      Uri.parse('http://localhost:8080/api/eventos/$evId/unirse?idUsuario=$idU'),
      headers: {'Authorization': 'Bearer $token'}
    );
    print('Status: ${pr.statusCode}');
    print('Body: ${pr.body}');
  } catch (e) {
    print(e);
  }
}
