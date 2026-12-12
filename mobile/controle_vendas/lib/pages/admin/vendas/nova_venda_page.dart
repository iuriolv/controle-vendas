import 'package:material_ui/material_ui.dart';
import '../../../main.dart';
import '../../../services/loja_service.dart';
import '../../../services/estoque_service.dart';
import '../../../services/venda_service.dart';

class NovaVendaPage extends StatefulWidget {
  final String tipoUsuario;
  final int? lojaId;
  final String? nomeLoja;
  final Map<String, dynamic>? venda;

  const NovaVendaPage({
    super.key,
    required this.tipoUsuario,
    this.lojaId,
    this.nomeLoja,
    this.venda,
  });

  @override
  State<NovaVendaPage> createState() => _NovaVendaPageState();
}

class _NovaVendaPageState extends State<NovaVendaPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _observacaoController =
      TextEditingController();

  final VendaService _vendaService = VendaService();
  final LojaService _lojaService = LojaService();
  final EstoqueService _estoqueService = EstoqueService();

  String? _formaPagamento;
  int? _lojaSelecionada;

  List<Map<String, dynamic>> _lojas = [];
  List<Map<String, dynamic>> _produtos = [];
  List<Map<String, dynamic>> _estoque = [];

  final Map<int, int> _quantidades = {};

  bool _carregandoLojas = false;
  bool _carregandoProdutos = false;
  bool _salvando = false;

  final List<Map<String, String>> _formasPagamento = [
    {'valor': 'DINHEIRO', 'nome': 'Dinheiro'},
    {'valor': 'CARTAO_CREDITO', 'nome': 'Cartão de Crédito'},
    {'valor': 'CARTAO_DEBITO', 'nome': 'Cartão de Débito'},
    {'valor': 'PIX', 'nome': 'Pix'},
    {'valor': 'OUTROS', 'nome': 'Outros'},
  ];

  bool get _ehAdministrador =>
      widget.tipoUsuario == 'ADMINISTRADOR';

  bool get _ehEdicao => widget.venda != null;

  double _preco(Map<String, dynamic> produto) {
    return double.tryParse(
          produto['preco_venda'].toString().replaceAll(',', '.'),
        ) ??
        0;
  }

  int _estoqueDisponivel(int produtoId) {
    final registro = _estoque.where(
      (item) => item['produto'] == produtoId,
    );

    if (registro.isEmpty) return 0;

    return int.tryParse(
          registro.first['quantidade'].toString(),
        ) ??
        0;
  }

  double get _valorTotal {
    double total = 0;

    for (final produto in _produtos) {
      final id = produto['id'] as int;
      final quantidade = _quantidades[id] ?? 0;

      total += _preco(produto) * quantidade;
    }

    return total;
  }

  String _formatarMoeda(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  @override
  void initState() {
    super.initState();

    _lojaSelecionada = widget.lojaId;

    if (_ehAdministrador) {
      _carregarLojas();
    } else if (_lojaSelecionada != null) {
      _carregarProdutosEstoque();
    }
  }

  @override
  void dispose() {
    _observacaoController.dispose();
    super.dispose();
  }

  Future<void> _carregarLojas() async {
    setState(() {
      _carregandoLojas = true;
    });

    try {
      final lojas = await _lojaService.listarLojas();

      if (!mounted) return;

      setState(() {
        _lojas = lojas;

        if (_lojaSelecionada != null &&
            !_lojas.any(
              (loja) => loja['id'] == _lojaSelecionada,
            )) {
          _lojaSelecionada = null;
        }

        _carregandoLojas = false;
      });

      if (_lojaSelecionada != null) {
        await _carregarProdutosEstoque();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregandoLojas = false;
      });

      _mostrarMensagem(e);
    }
  }

  Future<void> _carregarProdutosEstoque() async {
    if (_lojaSelecionada == null) return;

    setState(() {
      _carregandoProdutos = true;
      _produtos = [];
      _estoque = [];
      _quantidades.clear();
    });

    try {
      final produtos = await _estoqueService.listarProdutos();

      final estoque = await _estoqueService.listarEstoque(
        lojaId: _lojaSelecionada!,
      );

      if (!mounted) return;

      setState(() {
        _produtos = produtos;
        _estoque = estoque;
        _carregandoProdutos = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregandoProdutos = false;
      });

      _mostrarMensagem(e);
    }
  }

  void _alterarQuantidade(int produtoId, int quantidade) {
    setState(() {
      _quantidades[produtoId] = quantidade;
    });
  }

  void _mostrarMensagem(Object erro) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          erro.toString().replaceFirst('Exception: ', ''),
        ),
      ),
    );
  }

  Future<void> _salvarVenda() async {
    if (_ehEdicao) {
      _mostrarMensagem(
        'A edição de vendas ainda não está disponível.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_lojaSelecionada == null) {
      _mostrarMensagem('Selecione uma loja.');
      return;
    }

    if (_formaPagamento == null) {
      _mostrarMensagem('Selecione uma forma de pagamento.');
      return;
    }

    final itens = _quantidades.entries
        .where((item) => item.value > 0)
        .map(
          (item) => {
            'produto': item.key,
            'quantidade': item.value,
          },
        )
        .toList();

    if (itens.isEmpty) {
      _mostrarMensagem('Adicione pelo menos um produto à venda.');
      return;
    }

    for (final item in itens) {
      final disponivel = _estoqueDisponivel(item['produto'] as int);

      if ((item['quantidade'] as int) > disponivel) {
        _mostrarMensagem('Quantidade maior que o estoque disponível.');
        return;
      }
    }

    setState(() {
      _salvando = true;
    });

    try {
      await _vendaService.cadastrarVenda(
        itens: itens,
        formaPagamento: _formaPagamento!,
        lojaId: _lojaSelecionada,
        observacao: _observacaoController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Venda cadastrada com sucesso!'),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _mostrarMensagem(e);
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
      backgroundColor: AppColors.fundo,
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Nova venda',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Dados da venda',
                style: TextStyle(
                  color: AppColors.roxoEscuro,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              if (_ehAdministrador)
                _carregandoLojas
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.roxo,
                        ),
                      )
                    : DropdownButtonFormField<int>(
                        initialValue: _lojaSelecionada,
                        decoration: InputDecoration(
                          labelText: 'Loja',
                          filled: true,
                          fillColor: AppColors.branco,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: _lojas.map((loja) {
                          return DropdownMenuItem<int>(
                            value: loja['id'] as int,
                            child: Text(loja['nome'].toString()),
                          );
                        }).toList(),
                        onChanged: (valor) {
                          setState(() {
                            _lojaSelecionada = valor;
                          });

                          _carregarProdutosEstoque();
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Selecione uma loja.';
                          }
                          return null;
                        },
                      )
              else
                TextFormField(
                  initialValue: widget.nomeLoja ?? '',
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Loja',
                    filled: true,
                    fillColor: AppColors.branco,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              const Text(
                'Produtos',
                style: TextStyle(
                  color: AppColors.roxoEscuro,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              if (_carregandoProdutos)
                const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.roxo,
                  ),
                )
              else if (_lojaSelecionada == null)
                const Text(
                  'Selecione uma loja para visualizar os produtos.',
                )
              else if (_produtos.isEmpty)
                const Text(
                  'Nenhum produto cadastrado.',
                )
              else
                ..._produtos.map((produto) {
                  final id = produto['id'] as int;
                  final quantidade = _quantidades[id] ?? 0;
                  final disponivel = _estoqueDisponivel(id);
                  final preco = _preco(produto);

                  return Card(
                    color: AppColors.branco,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            produto['nome'].toString(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.roxoEscuro,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            'Preço: ${_formatarMoeda(preco)}',
                          ),

                          Text(
                            'Disponível: $disponivel unidades',
                            style: TextStyle(
                              color: disponivel > 0
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),

                          const SizedBox(height: 10),

                          Row(
                            children: [
                              IconButton(
                                onPressed: quantidade > 0
                                    ? () => _alterarQuantidade(
                                          id,
                                          quantidade - 1,
                                        )
                                    : null,
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                ),
                                color: AppColors.roxo,
                              ),

                              Text(
                                quantidade.toString(),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              IconButton(
                                onPressed: quantidade < disponivel
                                    ? () => _alterarQuantidade(
                                          id,
                                          quantidade + 1,
                                        )
                                    : null,
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                ),
                                color: AppColors.roxo,
                              ),

                              const Spacer(),

                              Text(
                                _formatarMoeda(preco * quantidade),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.roxoEscuro,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.roxoEscuro,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total da venda',
                      style: TextStyle(
                        color: AppColors.branco,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _formatarMoeda(_valorTotal),
                      style: const TextStyle(
                        color: AppColors.branco,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              DropdownButtonFormField<String>(
                initialValue: _formaPagamento,
                decoration: InputDecoration(
                  labelText: 'Forma de pagamento',
                  filled: true,
                  fillColor: AppColors.branco,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _formasPagamento.map((forma) {
                  return DropdownMenuItem<String>(
                    value: forma['valor'],
                    child: Text(forma['nome']!),
                  );
                }).toList(),
                onChanged: (valor) {
                  setState(() {
                    _formaPagamento = valor;
                  });
                },
              ),

              const SizedBox(height: 18),

              TextFormField(
                controller: _observacaoController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Observação (opcional)',
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: AppColors.branco,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _salvando ||
                          _carregandoLojas ||
                          _carregandoProdutos ||
                          _ehEdicao
                      ? null
                      : _salvarVenda,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.roxo,
                    foregroundColor: AppColors.branco,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _salvando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.branco,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _salvando ? 'Salvando...' : 'Salvar venda',
                    style: const TextStyle(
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