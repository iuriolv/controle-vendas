import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class UsuarioService {
  final AuthService _authService = AuthService();

  Future<List<Map<String, dynamic>>> listarUsuarios() async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/usuarios/',
    );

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
          .map((usuario) => Map<String, dynamic>.from(usuario))
          .toList();
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception(
        'Você não tem permissão para visualizar os usuários.',
      );
    }

    throw Exception('Erro ao carregar os usuários.');
  }

  Future<void> cadastrarUsuario({
    required String username,
    required String senha,
    required String tipoUsuario,
    int? lojaId,
  }) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/usuarios/',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'username': username,
        'senha': senha,
        'tipo_usuario': tipoUsuario,
        'loja': lojaId,
      }),
    );

    if (response.statusCode == 201) {
      return;
    }

    final dados = jsonDecode(response.body);

    if (response.statusCode == 400) {
      if (dados['username'] != null) {
        throw Exception('Este nome de usuário já está cadastrado.');
      }

      if (dados['senha'] != null) {
        throw Exception('Verifique a senha informada.');
      }

      if (dados['loja'] != null) {
        throw Exception('Verifique a loja selecionada.');
      }

      throw Exception('Verifique os dados informados.');
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception(
        'Você não tem permissão para cadastrar usuários.',
      );
    }

    throw Exception('Erro ao cadastrar usuário.');
  }

  Future<void> atualizarUsuario({
    required int id,
    required String username,
    required String tipoUsuario,
    int? lojaId,
    String? senha,
  }) async {
    final token = await _authService.obterAccessToken();

    if (token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final url = Uri.parse(
      '${AuthService.baseUrl}/api/usuarios/$id/',
    );

    final dadosEnvio = <String, dynamic>{
      'username': username,
      'tipo_usuario': tipoUsuario,
      'loja': lojaId,
    };

    if (senha != null && senha.isNotEmpty) {
      dadosEnvio['senha'] = senha;
    }

    final response = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(dadosEnvio),
    );

    if (response.statusCode == 200) {
      return;
    }

    if (response.statusCode == 400) {
      final dados = jsonDecode(response.body);

      if (dados['username'] != null) {
        throw Exception('Este nome de usuário já está cadastrado.');
      }

      if (dados['senha'] != null) {
        throw Exception('Verifique a senha informada.');
      }

      if (dados['loja'] != null) {
        throw Exception('Verifique a loja selecionada.');
      }

      if (dados['tipo_usuario'] != null) {
        throw Exception('Verifique o tipo de usuário.');
      }

      throw Exception('Verifique os dados informados.');
    }

    if (response.statusCode == 401) {
      throw Exception('Sessão expirada ou token inválido.');
    }

    if (response.statusCode == 403) {
      throw Exception(
        'Você não tem permissão para editar usuários.',
      );
    }

    if (response.statusCode == 404) {
      throw Exception('Usuário não encontrado.');
    }

    throw Exception('Erro ao atualizar usuário.');
  }

  Future<void> excluirUsuario(int id) async {
  final token = await _authService.obterAccessToken();

  if (token == null) {
    throw Exception('Usuário não autenticado.');
  }

  final url = Uri.parse(
    '${AuthService.baseUrl}/api/usuarios/$id/',
  );

  final response = await http.delete(
    url,
    headers: {
      'Authorization': 'Bearer $token',
    },
  );

  if (response.statusCode == 204) return;

  if (response.statusCode == 401) {
    throw Exception('Sessão expirada ou token inválido.');
  }

  if (response.statusCode == 403) {
    throw Exception('Você não tem permissão para excluir usuários.');
  }

  if (response.statusCode == 404) {
    throw Exception('Usuário não encontrado.');
  }

  throw Exception('Erro ao excluir usuário.');
}

}