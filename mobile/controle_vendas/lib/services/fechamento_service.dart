import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class FechamentoService {
  final AuthService _authService = AuthService();

  Future<Map<String, dynamic>> consultarFechamento({
    required int lojaId,
    String? data,
  }) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final parametros = <String, String>{
      'loja': lojaId.toString(),
    };

    if (data != null && data.isNotEmpty) {
      parametros['data'] = data;
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/vendas/fechamento/',
    ).replace(queryParameters: parametros);

    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    return _tratarResposta(
      response,
      'Erro ao consultar fechamento diário',
    );
  }

  Future<Map<String, dynamic>> consultarFechamentoPeriodo({
    required int lojaId,
    required String dataInicio,
    required String dataFim,
  }) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final parametros = <String, String>{
      'loja': lojaId.toString(),
      'data_inicio': dataInicio,
      'data_fim': dataFim,
    };

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/vendas/fechamento-periodo/',
    ).replace(queryParameters: parametros);

    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    return _tratarResposta(
      response,
      'Erro ao consultar fechamento por período',
    );
  }

  Map<String, dynamic> _tratarResposta(
    http.Response response,
    String mensagemErro,
  ) {
    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception(
        'Você não tem permissão para consultar este fechamento.',
      );
    }

    if (response.statusCode == 400) {
      throw Exception(
        'Dados inválidos: ${response.body}',
      );
    }

    throw Exception(
      '$mensagemErro: ${response.body}',
    );
  }
}