import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class EstoqueService {
  final AuthService _authService = AuthService();

  Future<String> _obterToken() async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    return token;
  }

  Future<List<Map<String, dynamic>>> listarProdutos() async {
    final token = await _obterToken();

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/estoque/produtos/',
    );

    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final dados = jsonDecode(response.body) as List;

      return dados
          .map((produto) => Map<String, dynamic>.from(produto))
          .toList();
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Você não tem permissão para visualizar produtos.');
    }

    throw Exception('Erro ao carregar os produtos.');
  }

  Future<List<Map<String, dynamic>>> listarEstoque({
    required int lojaId,
  }) async {
    final token = await _obterToken();

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/estoque/?loja=$lojaId',
    );

    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final dados = jsonDecode(response.body) as List;

      return dados
          .map((estoque) => Map<String, dynamic>.from(estoque))
          .toList();
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Você não tem permissão para visualizar o estoque.');
    }

    throw Exception('Erro ao carregar o estoque.');
  }
}