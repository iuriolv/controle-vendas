import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../services/estoque_service.dart';
import '../../services/loja_service.dart';

class EstoquePage extends StatefulWidget {
  const EstoquePage({super.key});

  @override
  State<EstoquePage> createState() => _EstoquePageState();
}

class _EstoquePageState extends State<EstoquePage> {
  final EstoqueService _estoqueService = EstoqueService();
  final LojaService _lojaService = LojaService();

  List<Map<String, dynamic>> _lojas = [];
  List<Map<String, dynamic>> _produtos = [];
  List<Map<String, dynamic>> _estoques = [];
  int? _lojaSelecionada;
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    if (!mounted) return;

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final lojas = await _lojaService.listarLojas();
      final produtos = await _estoqueService.listarProdutos();

      if (!mounted) return;

      final lojaId = _lojaSelecionada ??
          (lojas.isNotEmpty ? lojas.first['id'] as int : null);

      List<Map<String, dynamic>> estoques = [];

      if (lojaId != null) {
        estoques = await _estoqueService.listarEstoque(
          lojaId: lojaId,
        );
      }

      if (!mounted) return;

      setState(() {
        _lojas = lojas;
        _produtos = produtos;
        _lojaSelecionada = lojaId;
        _estoques = estoques;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = e.toString().replaceFirst('Exception: ', '');
        _carregando = false;
      });
    }
  }

  Future<void> _selecionarLoja(int? lojaId) async {
    if (lojaId == null) return;

    setState(() {
      _lojaSelecionada = lojaId;
      _carregando = true;
      _erro = null;
    });

    try {
      final estoques = await _estoqueService.listarEstoque(
        lojaId: lojaId,
      );

      if (!mounted) return;

      setState(() {
        _estoques = estoques;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = e.toString().replaceFirst('Exception: ', '');
        _carregando = false;
      });
    }
  }

  Future<void> _cadastrarProduto() async {
    final dados = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _CadastroProdutoDialog(),
    );

    if (dados == null || !mounted) return;

    try {
      await _estoqueService.cadastrarProduto(
        nome: dados['nome'],
        descricao: dados['descricao'],
        precoVenda: dados['preco'],
      );

      await _carregarDados();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produto cadastrado com sucesso!'),
          backgroundColor: AppColors.verde,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _mostrarErro(e);
    }
  }

  Future<void> _registrarEntrada() async {
    final lojaId = _lojaSelecionada;

    if (lojaId == null || _produtos.isEmpty) return;

    final dados = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EntradaEstoqueDialog(
        produtos: _produtos,
      ),
    );

    if (dados == null || !mounted) return;

    try {
      await _estoqueService.registrarEntrada(
        lojaId: lojaId,
        produtoId: dados['produto'],
        quantidade: dados['quantidade'],
        observacao: dados['observacao'],
      );

      await _carregarDados();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entrada registrada com sucesso!'),
          backgroundColor: AppColors.verde,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _mostrarErro(e);
    }
  }

  void _mostrarErro(Object erro) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          erro.toString().replaceFirst('Exception: ', ''),
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Gerenciamento de Estoque',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _carregarDados,
        child: _construirConteudo(),
      ),
      floatingActionButton: _lojas.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _registrarEntrada,
              backgroundColor: AppColors.roxo,
              foregroundColor: AppColors.branco,
              icon: const Icon(Icons.add),
              label: const Text('Entrada'),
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
              onPressed: _carregarDados,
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
        const Text(
          'Estoque por loja',
          style: TextStyle(
            color: AppColors.roxoEscuro,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: _lojaSelecionada,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Selecione a loja',
            border: OutlineInputBorder(),
          ),
          items: _lojas.map((loja) {
            return DropdownMenuItem<int>(
              value: loja['id'] as int,
              child: Text(loja['nome'].toString()),
            );
          }).toList(),
          onChanged: _selecionarLoja,
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Produtos em estoque',
              style: TextStyle(
                color: AppColors.roxoEscuro,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton.icon(
              onPressed: _cadastrarProduto,
              icon: const Icon(Icons.add),
              label: const Text('Novo produto'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_estoques.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Nenhum produto com estoque cadastrado nesta loja.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ..._estoques.map((estoque) {
          return Card(
            color: AppColors.branco,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 12),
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
                  Icons.inventory_2_outlined,
                  color: AppColors.roxo,
                ),
              ),
              title: Text(
                estoque['produto_nome'].toString(),
                style: const TextStyle(
                  color: AppColors.roxoEscuro,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Quantidade disponível: ${estoque['quantidade']}',
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: AppColors.textoSecundario,
              ),
            ),
          );
        }),
        const SizedBox(height: 80),
      ],
    );
  }
}

class _CadastroProdutoDialog extends StatefulWidget {
  const _CadastroProdutoDialog();

  @override
  State<_CadastroProdutoDialog> createState() =>
      _CadastroProdutoDialogState();
}

class _CadastroProdutoDialogState
    extends State<_CadastroProdutoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _precoController = TextEditingController();

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _precoController.dispose();
    super.dispose();
  }

  void _cadastrar() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop({
      'nome': _nomeController.text.trim(),
      'descricao': _descricaoController.text.trim(),
      'preco': double.parse(
        _precoController.text.replaceAll(',', '.'),
      ),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Novo produto'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nomeController,
                decoration: const InputDecoration(
                  labelText: 'Nome do produto',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o nome do produto.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descricaoController,
                decoration: const InputDecoration(
                  labelText: 'Descrição (opcional)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _precoController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Preço de venda',
                  prefixText: 'R\$ ',
                ),
                validator: (value) {
                  final preco = double.tryParse(
                    (value ?? '').replaceAll(',', '.'),
                  );

                  if (preco == null || preco <= 0) {
                    return 'Informe um preço válido.';
                  }

                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _cadastrar,
          child: const Text('Cadastrar'),
        ),
      ],
    );
  }
}

class _EntradaEstoqueDialog extends StatefulWidget {
  final List<Map<String, dynamic>> produtos;

  const _EntradaEstoqueDialog({
    required this.produtos,
  });

  @override
  State<_EntradaEstoqueDialog> createState() =>
      _EntradaEstoqueDialogState();
}

class _EntradaEstoqueDialogState
    extends State<_EntradaEstoqueDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantidadeController = TextEditingController();
  final _observacaoController = TextEditingController();

  int? _produtoSelecionado;

  @override
  void initState() {
    super.initState();

    if (widget.produtos.isNotEmpty) {
      _produtoSelecionado = widget.produtos.first['id'] as int;
    }
  }

  @override
  void dispose() {
    _quantidadeController.dispose();
    _observacaoController.dispose();
    super.dispose();
  }

  void _registrar() {
    if (!_formKey.currentState!.validate()) return;
    if (_produtoSelecionado == null) return;

    Navigator.of(context).pop({
      'produto': _produtoSelecionado,
      'quantidade': int.parse(_quantidadeController.text),
      'observacao': _observacaoController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Entrada de estoque'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _produtoSelecionado,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Produto',
                ),
                items: widget.produtos.map((produto) {
                  return DropdownMenuItem<int>(
                    value: produto['id'] as int,
                    child: Text(produto['nome'].toString()),
                  );
                }).toList(),
                onChanged: (valor) {
                  setState(() {
                    _produtoSelecionado = valor;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantidadeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantidade',
                ),
                validator: (value) {
                  final quantidade = int.tryParse(value ?? '');

                  if (quantidade == null || quantidade <= 0) {
                    return 'Informe uma quantidade válida.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _observacaoController,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _registrar,
          child: const Text('Registrar'),
        ),
      ],
    );
  }
}