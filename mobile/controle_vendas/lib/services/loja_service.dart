import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class LojaService {
  final AuthService _authService = AuthService();

  Future<List<Map<String, dynamic>>> listarLojas() async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse('${AuthService.baseUrl}/api/lojas/');

    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(response.body);

      return dados
          .map((loja) => Map<String, dynamic>.from(loja))
          .toList();
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception(
        'Você não tem permissão para visualizar as lojas.',
      );
    }

    throw Exception('Erro ao carregar as lojas.');
  }

  Future<void> cadastrarLoja({
    required String nome,
    required String codigo,
  }) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse('${AuthService.baseUrl}/api/lojas/');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'nome': nome,
        'codigo': codigo,
      }),
    );

    if (response.statusCode == 201) {
      return;
    }

    final dados = jsonDecode(response.body);

    if (response.statusCode == 400) {
      if (dados['codigo'] != null) {
        throw Exception('Este código já está cadastrado.');
      }

      throw Exception('Verifique os dados informados.');
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception(
        'Você não tem permissão para cadastrar lojas.',
      );
    }

    throw Exception('Erro ao cadastrar loja.');
  }

  Future<void> excluirLoja(int lojaId) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/lojas/$lojaId/',
    );

    final response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 204) {
      return;
    }

    if (response.statusCode == 400) {
      final dados = jsonDecode(response.body);
      final mensagem = dados.values.first;

      throw Exception(
        mensagem is List ? mensagem.first : mensagem.toString(),
      );
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Você não tem permissão para excluir lojas.');
    }

    if (response.statusCode == 404) {
      throw Exception('Loja não encontrada.');
    }

    throw Exception('Erro ao excluir loja.');
  }
}