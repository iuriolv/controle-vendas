import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class VendaService {
  final AuthService _authService = AuthService();

  Future<List<Map<String, dynamic>>> listarVendas() async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse('${AuthService.baseUrl}/api/vendas/');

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
          .map((venda) => Map<String, dynamic>.from(venda))
          .toList();
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Você não tem permissão para visualizar vendas.');
    }

    throw Exception('Erro ao carregar as vendas.');
  }

  Future<void> cadastrarVenda({
    required List<Map<String, dynamic>> itens,
    required String formaPagamento,
    int? lojaId,
    String? observacao,
  }) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse('${AuthService.baseUrl}/api/vendas/');

    final dadosEnvio = <String, dynamic>{
      'itens': itens,
      'forma_pagamento': formaPagamento,
      'observacao': observacao,
    };

    if (lojaId != null) {
      dadosEnvio['loja'] = lojaId;
    }

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(dadosEnvio),
    );

    if (response.statusCode == 201) return;

    if (response.statusCode == 400) {
      final dados = jsonDecode(response.body);

      if (dados['estoque'] != null) {
        throw Exception(dados['estoque'].toString());
      }

      if (dados['itens'] != null) {
        throw Exception(dados['itens'].toString());
      }

      if (dados['loja'] != null) {
        throw Exception(dados['loja'].toString());
      }

      throw Exception('Verifique os dados da venda.');
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Você não tem permissão para cadastrar vendas.');
    }

    throw Exception('Erro ao cadastrar venda: ${response.body}');
  }

  Future<void> atualizarVenda({
    required int vendaId,
    String? valor,
    String? formaPagamento,
    int? lojaId,
    String? observacao,
  }) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/vendas/$vendaId/',
    );

    final dadosEnvio = <String, dynamic>{};

    if (valor != null) {
      dadosEnvio['valor'] = valor;
    }

    if (formaPagamento != null) {
      dadosEnvio['forma_pagamento'] = formaPagamento;
    }

    if (lojaId != null) {
      dadosEnvio['loja'] = lojaId;
    }

    if (observacao != null) {
      dadosEnvio['observacao'] = observacao;
    }

    if (dadosEnvio.isEmpty) {
      throw Exception('Nenhuma alteração informada.');
    }

    final response = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(dadosEnvio),
    );

    if (response.statusCode == 200) return;

    if (response.statusCode == 400) {
      throw Exception('Verifique os dados informados.');
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Você não tem permissão para editar esta venda.');
    }

    if (response.statusCode == 404) {
      throw Exception('Venda não encontrada.');
    }

    throw Exception('Erro ao atualizar a venda.');
  }

  Future<void> excluirVenda(int vendaId) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/vendas/$vendaId/',
    );

    final response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 204) return;

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Você não tem permissão para excluir esta venda.');
    }

    if (response.statusCode == 404) {
      throw Exception('Venda não encontrada.');
    }

    throw Exception('Erro ao excluir a venda.');
  }

  Future<Map<String, dynamic>> limparTodasVendas() async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/vendas/limpar/',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception('Somente administradores podem limpar as vendas.');
    }

    throw Exception('Erro ao limpar o histórico de vendas.');
  }
}