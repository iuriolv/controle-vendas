import 'package:material_ui/material_ui.dart';
import 'services/auth_service.dart';
import 'pages/admin/admin_home_page.dart';
import 'pages/vendedor/vendedor_home_page.dart';

void main() {
  runApp(const ControleVendasApp());
}

class AppColors {
  static const roxo = Color(0xFF723F82);
  static const roxoEscuro = Color(0xFF26243D);
  static const verde = Color(0xFF8ABC59);
  static const fundo = Color(0xFFF7F6F8);
  static const branco = Colors.white;
  static const textoSecundario = Color(0xFF777481);
  static const borda = Color(0xFFE5E1E8);
}

class ControleVendasApp extends StatelessWidget {
  const ControleVendasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Controle de Vendas',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.roxo,
          primary: AppColors.roxo,
          secondary: AppColors.verde,
        ),
        scaffoldBackgroundColor: AppColors.fundo,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.branco,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.borda,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.borda,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.roxo,
              width: 1.5,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
        ),
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usuarioController = TextEditingController();
  final _senhaController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _mostrarSenha = false;
  bool _carregando = false;

  @override
  void dispose() {
    _usuarioController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _carregando = true;
    });

    try {
      final resultado = await _authService.login(
        usuario: _usuarioController.text.trim(),
        senha: _senhaController.text,
      );

      if (!mounted) return;

      if (resultado['success'] == true) {
        final perfil = await _authService.buscarPerfil();

        if (!mounted) return;

        if (perfil['tipo_usuario'] == 'ADMINISTRADOR') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => AdminHomePage(
                username: perfil['username'],
                onLogout: () async {
                  await _authService.logout();

                  if (!context.mounted) return;

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (context) => const LoginPage(),
                    ),
                    (route) => false,
                  );
                },
              ),
            ),
          );
        } else if (perfil['tipo_usuario'] == 'VENDEDOR') {
          final loja = perfil['loja'];

          if (loja == null) {
            throw Exception(
              'Vendedor não possui loja vinculada.',
            );
          }

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => VendedorHomePage(
                username: perfil['username'].toString(),
                lojaId: loja['id'] as int,
                nomeLoja: loja['nome'].toString(),
                onLogout: () async {
                  await _authService.logout();

                  if (!context.mounted) return;

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (context) => const LoginPage(),
                    ),
                    (route) => false,
                  );
                },
              ),
            ),
          );
        } else {
          throw Exception(
            'Tipo de usuário não reconhecido.',
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade700,
            content: Text(
              resultado['message'] ??
                  'Erro ao realizar login.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(
            'Não foi possível carregar o perfil: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 28,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 420,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),

                    Center(
                      child: Image.asset(
                        'assets/images/acailandia.jpg',
                        width: 230,
                        height: 183,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.image_not_supported_outlined,
                            size: 70,
                            color: AppColors.roxo,
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Usuário',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.roxoEscuro,
                      ),
                    ),

                    const SizedBox(height: 9),

                    TextFormField(
                      controller: _usuarioController,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'Digite seu usuário',
                        prefixIcon: Icon(
                          Icons.person_outline,
                          color: AppColors.roxo,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Informe seu usuário.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Senha',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.roxoEscuro,
                      ),
                    ),

                    const SizedBox(height: 9),

                    TextFormField(
                      controller: _senhaController,
                      obscureText: !_mostrarSenha,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!_carregando) {
                          _entrar();
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Digite sua senha',
                        prefixIcon: const Icon(
                          Icons.lock_outline,
                          color: AppColors.roxo,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _mostrarSenha = !_mostrarSenha;
                            });
                          },
                          icon: Icon(
                            _mostrarSenha
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textoSecundario,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Informe sua senha.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 32),

                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _carregando ? null : _entrar,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.roxo,
                          foregroundColor: AppColors.branco,
                          disabledBackgroundColor:
                              AppColors.roxo.withValues(alpha: 0.6),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _carregando
                            ? const SizedBox(
                                width: 23,
                                height: 23,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.branco,
                                ),
                              )
                            : const Text(
                                'Entrar',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.verde,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'CONTROLE DE VENDAS',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                            color: AppColors.roxoEscuro,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}