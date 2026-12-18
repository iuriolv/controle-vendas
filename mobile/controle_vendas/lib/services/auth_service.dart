import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthService { static const String baseUrl ='https://controle-vendas-api-hf1h.onrender.com';

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  Future<Map<String, dynamic>> login({
    required String usuario,
    required String senha,
  }) async {
    final url = Uri.parse('$baseUrl/api/token/');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'username': usuario,
          'password': senha,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await salvarTokens(
          access: data['access'],
          refresh: data['refresh'],
        );

        return {
          'success': true,
          'message': 'Login realizado com sucesso.',
        };
      }

      if (response.statusCode == 401) {
        return {
          'success': false,
          'message': 'Usuário ou senha inválidos.',
        };
      }

      return {
        'success': false,
        'message': data['detail'] ?? 'Erro ao realizar login.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Não foi possível conectar ao servidor Django.',
      };
    }
  }

  Future<void> salvarTokens({
    required String access,
    required String refresh,
  }) async {
    await Future.wait([
      _storage.write(
        key: 'access_token',
        value: access,
      ),
      _storage.write(
        key: 'refresh_token',
        value: refresh,
      ),
    ]);
  }

  Future<String?> obterAccessToken() async {
    return await _storage.read(key: 'access_token');
  }

  Future<String?> obterRefreshToken() async {
    return await _storage.read(key: 'refresh_token');
  }

  Future<Map<String, dynamic>> buscarPerfil() async {
    final token = await obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse('$baseUrl/api/usuarios/me/');

    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    throw Exception('Erro ao buscar perfil do usuário.');
  }

  Future<void> logout() async {
    await _storage.deleteAll();
  }
}