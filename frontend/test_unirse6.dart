import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  try {
    final baseUrl = 'http://localhost:8080/api';
    final email = 'test_user_1779387675206@example.com';
    
    // 2. Login
    final loginR = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': '123'})
    );
    final token = jsonDecode(loginR.body)['token'];
    final idUsuario = jsonDecode(loginR.body)['user']['id'];
    
    // 3. Get Events
    final evR = await http.get(
      Uri.parse('$baseUrl/eventos'),
      headers: {'Authorization': 'Bearer $token'}
    );
    final evs = jsonDecode(utf8.decode(evR.bodyBytes)) as List;
    final available = evs.where((e) => e['rolUsuario'] == null || e['rolUsuario'] == 'NO_INSCRITO').toList();
    if (available.isEmpty) {
        print('No available events');
        return;
    }
    final evId = available[0]['id'];
    
    // 4. Join event
    print('Joining event $evId with idUsuario $idUsuario');
    final pr = await http.post(
      Uri.parse('$baseUrl/eventos/$evId/unirse?idUsuario=$idUsuario'),
      headers: {'Authorization': 'Bearer $token'}
    );
    print('Join status: ${pr.statusCode}');
    print('Join body: ${pr.body}');
  } catch (e) {
    print(e);
  }
}
