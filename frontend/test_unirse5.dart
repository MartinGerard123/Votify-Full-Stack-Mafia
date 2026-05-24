import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  try {
    final baseUrl = 'http://localhost:8080/api';
    final email = 'test_user_${DateTime.now().millisecondsSinceEpoch}@example.com';
    
    // 1. Register
    print('Registering $email...');
    final regR = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'nombre': 'Test User', 'email': email, 'password': '123'})
    );
    print('Reg status: ${regR.statusCode}');

    // 2. Login
    final loginR = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': '123'})
    );
    if (loginR.statusCode != 200) {
        print('Login failed: ${loginR.body}');
        return;
    }
    final token = jsonDecode(loginR.body)['token'];
    final idUsuario = jsonDecode(loginR.body)['idUsuario'];
    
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
