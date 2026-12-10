import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../services/loja_service.dart';
import '../../services/usuario_service.dart';

class UsuarioFormPage extends StatefulWidget {
  const UsuarioFormPage({super.key});

  @override
  State<UsuarioFormPage> createState() => _UsuarioFormPageState();
}

class _UsuarioFormPageState extends State<UsuarioFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _senhaController = TextEditingController();
  final UsuarioService _usuarioService = UsuarioService();
  final LojaService _lojaService = LojaService();

  List<Map<String, dynamic>> _lojas = [];

  String _tipoUsuario = 'VENDEDOR';
  int? _lojaSelecionada;
  bool _carregandoLojas = true;
  bool _salvando = false;
  bool _mostrarSenha = false;

  @override
  void initState() {
    super.initState();
    _carregarLojas();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _carregarLojas() async {
    try {
      final lojas = await _lojaService.listarLojas();

      if (!mounted) return;

      setState(() {
        _lojas = lojas;
        _carregandoLojas = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregandoLojas = false;
      });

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

  Future<void> _salvarUsuario() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _salvando = true;
    });

    try {
      await _usuarioService.cadastrarUsuario(
        username: _usernameController.text.trim(),
        senha: _senhaController.text,
        tipoUsuario: _tipoUsuario,
        lojaId: _tipoUsuario == 'VENDEDOR'
            ? _lojaSelecionada
            : null,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Usuário cadastrado com sucesso!'),
          backgroundColor: AppColors.verde,
        ),
      );

      Navigator.of(context).pop(true);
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
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Cadastrar Usuário',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Novo usuário',
                style: TextStyle(
                  color: AppColors.roxoEscuro,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Informe os dados para cadastrar um novo usuário.',
                style: TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),

              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Nome de usuário',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o nome de usuário.';
                  }

                  if (value.trim().length < 3) {
                    return 'Informe pelo menos 3 caracteres.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _senhaController,
                obscureText: !_mostrarSenha,
                decoration: InputDecoration(
                  labelText: 'Senha',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        _mostrarSenha = !_mostrarSenha;
                      });
                    },
                    icon: Icon(
                      _mostrarSenha
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                  ),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Informe a senha.';
                  }

                  if (value.length < 8) {
                    return 'A senha deve ter pelo menos 8 caracteres.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              DropdownButtonFormField<String>(
                initialValue: _tipoUsuario,
                decoration: const InputDecoration(
                  labelText: 'Tipo de usuário',
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'ADMINISTRADOR',
                    child: Text('Administrador'),
                  ),
                  DropdownMenuItem(
                    value: 'VENDEDOR',
                    child: Text('Vendedor'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _tipoUsuario = value;
                    _lojaSelecionada = null;
                  });
                },
              ),

              if (_tipoUsuario == 'VENDEDOR') ...[
                const SizedBox(height: 20),

                if (_carregandoLojas)
                  const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.roxo,
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    initialValue: _lojaSelecionada,
                    decoration: const InputDecoration(
                      labelText: 'Loja',
                      prefixIcon: Icon(Icons.store_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: _lojas.map((loja) {
                      return DropdownMenuItem<int>(
                        value: loja['id'] as int,
                        child: Text(
                          loja['nome'].toString(),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _lojaSelecionada = value;
                      });
                    },
                    validator: (value) {
                      if (_tipoUsuario == 'VENDEDOR' &&
                          value == null) {
                        return 'Selecione uma loja.';
                      }

                      return null;
                    },
                  ),
              ],

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _salvando ? null : _salvarUsuario,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.roxo,
                    foregroundColor: AppColors.branco,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _salvando
                      ? const CircularProgressIndicator(
                          color: AppColors.branco,
                        )
                      : const Text(
                          'Cadastrar Usuário',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}