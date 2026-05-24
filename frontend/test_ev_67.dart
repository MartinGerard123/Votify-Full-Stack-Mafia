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
    
    final evR = await http.get(
      Uri.parse('http://localhost:8080/api/eventos'),
      headers: {'Authorization': 'Bearer $token'}
    );
    final evs = jsonDecode(utf8.decode(evR.bodyBytes)) as List;
    final ev67 = evs.firstWhere((e) => e['id'] == 67, orElse: () => null);
    print(ev67);
  } catch (e) {
    print(e);
  }
}
