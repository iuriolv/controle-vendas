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

  Future<void> cadastrarProduto({
    required String nome,
    String? descricao,
    required double precoVenda,
    bool ativo = true,
  }) async {
    final token = await _obterToken();

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/estoque/produtos/',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'nome': nome,
        'descricao': descricao ?? '',
        'preco_venda': precoVenda.toStringAsFixed(2),
        'ativo': ativo,
      }),
    );

    if (response.statusCode == 201) return;

    if (response.statusCode == 400) {
      final dados = jsonDecode(response.body);
      throw Exception(dados.toString());
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Somente administradores podem cadastrar produtos.');
    }

    throw Exception('Erro ao cadastrar produto.');
  }

  Future<void> inativarProduto(int produtoId) async {
    final token = await _obterToken();

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/estoque/produtos/$produtoId/inativar/',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) return;

    if (response.statusCode == 400) {
      final dados = jsonDecode(response.body);
      throw Exception(dados.toString());
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Somente administradores podem inativar produtos.');
    }

    throw Exception('Erro ao inativar produto.');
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

  Future<void> registrarEntrada({
    required int lojaId,
    required int produtoId,
    required int quantidade,
    String? observacao,
  }) async {
    final token = await _obterToken();

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/estoque/entradas/',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'loja': lojaId,
        'produto': produtoId,
        'quantidade': quantidade,
        'observacao': observacao ?? '',
      }),
    );

    if (response.statusCode == 201) return;

    if (response.statusCode == 400) {
      final dados = jsonDecode(response.body);
      throw Exception(dados.toString());
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Somente administradores podem registrar entradas.');
    }

    throw Exception('Erro ao registrar entrada no estoque.');
  }

  Future<List<Map<String, dynamic>>> listarMovimentacoes() async {
    final token = await _obterToken();

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/estoque/movimentacoes/',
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
          .map((movimentacao) => Map<String, dynamic>.from(movimentacao))
          .toList();
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception(
        'Você não tem permissão para visualizar as movimentações.',
      );
    }

    throw Exception('Erro ao carregar o histórico de movimentações.');
  }

  Future<Map<String, dynamic>> limparEstoque({
    int? lojaId,
    bool todas = false,
  }) async {
    if (!todas && lojaId == null) {
      throw Exception('Selecione uma loja para limpar o estoque.');
    }

    if (todas && lojaId != null) {
      throw Exception('Selecione uma loja ou todas as lojas.');
    }

    final token = await _obterToken();

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/estoque/limpar/',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(
        todas ? {'todas': true} : {'loja': lojaId},
      ),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    if (response.statusCode == 400) {
      final dados = jsonDecode(response.body);
      throw Exception(dados.toString());
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Somente administradores podem limpar o estoque.');
    }

    throw Exception('Erro ao limpar o estoque.');
  }
}