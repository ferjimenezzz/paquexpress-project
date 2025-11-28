import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:paquexpress_app/models/package.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // PARA CHROME (WEB) - localhost
  static const String baseUrl = 'http://localhost:8000';

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      print('🔐 Intentando login con: $email');
      
      final response = await http.post(
        Uri.parse('$baseUrl/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      print('📡 Respuesta del servidor: ${response.statusCode}');
      print('📦 Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return {
            'success': true,
            'access_token': data['access_token'],
            'user_id': data['user_id'],
            'user_name': data['user_name'],
          };
        } else {
          return {
            'success': false,
            'message': data['message'] ?? 'Credenciales incorrectas',
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: ${response.statusCode}',
        };
      }
    } catch (e) {
      print('❌ Error en login: $e');
      return {
        'success': false,
        'message': 'Error de conexión: $e',
      };
    }
  }

  Future<List<Package>> getPackages(int agentId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/paquetes/$agentId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> packagesJson = data['paquetes'];
          return packagesJson.map((json) => Package.fromJson(json)).toList();
        } else {
          throw Exception('Error: ${data['message']}');
        }
      } else {
        throw Exception('Error al cargar paquetes: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  Future<Map<String, dynamic>> registerDelivery({
    required int packageId,
    required int agentId,
    required String photoEvidence,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/entregas'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'paquete_id': packageId,
          'agente_id': agentId,
          'foto_evidencia': photoEvidence,
          'latitud': latitude,
          'longitud': longitude,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return {
            'success': true,
            'message': data['message'],
          };
        } else {
          return {
            'success': false,
            'message': data['message'] ?? 'Error al registrar entrega',
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: $e',
      };
    }
  }
}