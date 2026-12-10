import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../services/usuario_service.dart';
import 'usuario_form_page.dart';
import 'usuario_edicao_page.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  final UsuarioService _usuarioService = UsuarioService();

  List<Map<String, dynamic>> _usuarios = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarUsuarios();
  }

  Future<void> _carregarUsuarios() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final usuarios = await _usuarioService.listarUsuarios();

      if (!mounted) return;

      setState(() {
        _usuarios = usuarios;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = e.toString();
        _carregando = false;
      });
    }
  }

  Future<void> _abrirFormulario() async {
    final resultado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const UsuarioFormPage(),
      ),
    );

    if (resultado == true && mounted) {
      await _carregarUsuarios();
    }
  }

  Future<void> _editarUsuario(
    Map<String, dynamic> usuario,
  ) async {
    final resultado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => UsuarioEdicaoPage(
          usuario: usuario,
        ),
      ),
    );

    if (resultado == true && mounted) {
      await _carregarUsuarios();
    }
  }

  Future<void> _excluirUsuario(
    Map<String, dynamic> usuario,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir usuário'),
        content: Text(
          'Deseja realmente excluir o usuário '
          '"${usuario['username']}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    try {
      await _usuarioService.excluirUsuario(
        usuario['id'] as int,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Usuário excluído com sucesso!'),
          backgroundColor: AppColors.verde,
        ),
      );

      await _carregarUsuarios();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Gerenciamento de Usuários',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _carregarUsuarios,
        child: _construirConteudo(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirFormulario,
        backgroundColor: AppColors.roxo,
        foregroundColor: AppColors.branco,
        icon: const Icon(Icons.add),
        label: const Text('Novo usuário'),
      ),
    );
  }

  Widget _construirConteudo() {
    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.roxo,
        ),
      );
    }

    if (_erro != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 48,
          ),
          const SizedBox(height: 12),
          Center(child: Text(_erro!)),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton(
              onPressed: _carregarUsuarios,
              child: const Text('Tentar novamente'),
            ),
          ),
        ],
      );
    }

    if (_usuarios.isEmpty) {
      return const Center(
        child: Text('Nenhum usuário cadastrado.'),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Usuários cadastrados',
          style: TextStyle(
            color: AppColors.roxoEscuro,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${_usuarios.length} usuários encontrados',
          style: const TextStyle(
            color: AppColors.textoSecundario,
          ),
        ),
        const SizedBox(height: 20),
        ..._usuarios.map((usuario) {
          final tipo = usuario['tipo_usuario'];
          final loja = usuario['loja'];
          final isAdmin = tipo == 'ADMINISTRADOR';

          return Card(
            color: AppColors.branco,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(
                color: AppColors.borda,
              ),
            ),
            child: ListTile(
              onTap: () => _editarUsuario(usuario),
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor:
                    AppColors.roxo.withValues(alpha: 0.10),
                child: Icon(
                  isAdmin
                      ? Icons.admin_panel_settings_outlined
                      : Icons.person_outline,
                  color: AppColors.roxo,
                ),
              ),
              title: Text(
                usuario['username'].toString(),
                style: const TextStyle(
                  color: AppColors.roxoEscuro,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 5),
                  Text(
                    isAdmin ? 'Administrador' : 'Vendedor',
                    style: TextStyle(
                      color: isAdmin
                          ? AppColors.roxo
                          : AppColors.verde,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (loja != null)
                    Text(
                      'Loja: ${loja['nome']}',
                      style: const TextStyle(
                        color: AppColors.textoSecundario,
                      ),
                    ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Editar usuário',
                    onPressed: () => _editarUsuario(usuario),
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.roxo,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Excluir usuário',
                    onPressed: () => _excluirUsuario(usuario),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}