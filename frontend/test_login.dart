import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  try {
    final r = await http.post(
      Uri.parse('http://localhost:8080/api/usuarios/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': 'aaron@mafia.com', 'password': '123'})
    );
    print(r.body);
  } catch (e) {
    print(e);
  }
}
