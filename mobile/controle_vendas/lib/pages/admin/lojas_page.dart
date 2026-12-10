import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../services/loja_service.dart';
import 'loja_form_page.dart';

class LojasPage extends StatefulWidget {
  const LojasPage({super.key});

  @override
  State<LojasPage> createState() => _LojasPageState();
}

class _LojasPageState extends State<LojasPage> {
  final LojaService _lojaService = LojaService();

  List<Map<String, dynamic>> _lojas = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarLojas();
  }

  Future<void> _carregarLojas() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final lojas = await _lojaService.listarLojas();

      if (!mounted) return;

      setState(() {
        _lojas = lojas;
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
        builder: (_) => const LojaFormPage(),
      ),
    );

    if (resultado == true && mounted) {
      await _carregarLojas();
    }
  }

  Future<void> _confirmarExclusao(
    Map<String, dynamic> loja,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir loja'),
        content: Text(
          'Deseja realmente excluir a loja "${loja['nome']}"?',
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
              foregroundColor: AppColors.branco,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    try {
      await _lojaService.excluirLoja(loja['id'] as int);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loja excluída com sucesso!'),
          backgroundColor: AppColors.verde,
        ),
      );

      await _carregarLojas();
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
          'Gerenciamento de Lojas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _carregarLojas,
        child: _construirConteudo(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirFormulario,
        backgroundColor: AppColors.roxo,
        foregroundColor: AppColors.branco,
        icon: const Icon(Icons.add),
        label: const Text('Nova loja'),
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
              onPressed: _carregarLojas,
              child: const Text('Tentar novamente'),
            ),
          ),
        ],
      );
    }

    if (_lojas.isEmpty) {
      return const Center(
        child: Text('Nenhuma loja cadastrada.'),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Lojas cadastradas',
          style: const TextStyle(
            color: AppColors.roxoEscuro,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${_lojas.length} lojas encontradas',
          style: const TextStyle(
            color: AppColors.textoSecundario,
          ),
        ),
        const SizedBox(height: 20),
        ..._lojas.map((loja) {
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
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor:
                    AppColors.roxo.withValues(alpha: 0.10),
                child: const Icon(
                  Icons.store_outlined,
                  color: AppColors.roxo,
                ),
              ),
              title: Text(
                loja['nome'].toString(),
                style: const TextStyle(
                  color: AppColors.roxoEscuro,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Código: ${loja['codigo']}',
              ),
              trailing: IconButton(
                onPressed: () => _confirmarExclusao(loja),
                tooltip: 'Excluir loja',
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}