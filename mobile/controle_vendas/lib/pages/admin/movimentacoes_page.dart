import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../services/estoque_service.dart';
import '../../services/loja_service.dart';

class MovimentacoesPage extends StatefulWidget {
  const MovimentacoesPage({super.key});

  @override
  State<MovimentacoesPage> createState() => _MovimentacoesPageState();
}

class _MovimentacoesPageState extends State<MovimentacoesPage> {
  final EstoqueService _estoqueService = EstoqueService();
  final LojaService _lojaService = LojaService();

  List<Map<String, dynamic>> _movimentacoes = [];
  List<Map<String, dynamic>> _lojas = [];

  String? _lojaSelecionada;
  String? _tipoSelecionado;

  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarMovimentacoes();
  }

  Future<void> _carregarMovimentacoes() async {
    if (!mounted) return;

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final lojas = await _lojaService.listarLojas();
      final dados = await _estoqueService.listarMovimentacoes();

      if (!mounted) return;

      setState(() {
        _lojas = lojas;
        _movimentacoes = dados;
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

  List<Map<String, dynamic>> get _movimentacoesFiltradas {
    return _movimentacoes.where((movimentacao) {
      final correspondeLoja = _lojaSelecionada == null ||
          movimentacao['loja_nome']?.toString() == _lojaSelecionada;

      final correspondeTipo = _tipoSelecionado == null ||
          movimentacao['tipo']?.toString() == _tipoSelecionado;

      return correspondeLoja && correspondeTipo;
    }).toList();
  }

  Color _corTipo(String tipo) {
    switch (tipo) {
      case 'ENTRADA':
      case 'AJUSTE_ENTRADA':
        return AppColors.verde;
      case 'SAIDA':
      case 'AJUSTE_SAIDA':
        return Colors.red;
      default:
        return AppColors.textoSecundario;
    }
  }

  IconData _iconeTipo(String tipo) {
    switch (tipo) {
      case 'ENTRADA':
      case 'AJUSTE_ENTRADA':
        return Icons.arrow_downward;
      case 'SAIDA':
      case 'AJUSTE_SAIDA':
        return Icons.arrow_upward;
      default:
        return Icons.swap_horiz;
    }
  }

  String _nomeTipo(String tipo) {
    switch (tipo) {
      case 'ENTRADA':
        return 'Entrada';
      case 'SAIDA':
        return 'Saída';
      case 'AJUSTE_ENTRADA':
        return 'Ajuste de entrada';
      case 'AJUSTE_SAIDA':
        return 'Ajuste de saída';
      default:
        return tipo;
    }
  }

  String _formatarData(dynamic valor) {
    if (valor == null) return 'Data não disponível';

    final data = DateTime.tryParse(valor.toString());

    if (data == null) return valor.toString();

    final local = data.toLocal();

    String doisDigitos(int numero) =>
        numero.toString().padLeft(2, '0');

    return '${doisDigitos(local.day)}/${doisDigitos(local.month)}/${local.year} '
        '${doisDigitos(local.hour)}:${doisDigitos(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Movimentações de Estoque',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _carregarMovimentacoes,
        child: _construirConteudo(),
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
              onPressed: _carregarMovimentacoes,
              child: const Text('Tentar novamente'),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Filtrar movimentações',
          style: TextStyle(
            color: AppColors.roxoEscuro,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        DropdownButtonFormField<String?>(
          initialValue: _lojaSelecionada,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Loja',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Todas as lojas'),
            ),
            ..._lojas.map((loja) {
              return DropdownMenuItem<String?>(
                value: loja['nome'].toString(),
                child: Text(loja['nome'].toString()),
              );
            }),
          ],
          onChanged: (valor) {
            setState(() {
              _lojaSelecionada = valor;
            });
          },
        ),

        const SizedBox(height: 12),

        DropdownButtonFormField<String?>(
          initialValue: _tipoSelecionado,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Tipo de movimentação',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem<String?>(
              value: null,
              child: Text('Todos os tipos'),
            ),
            DropdownMenuItem<String?>(
              value: 'ENTRADA',
              child: Text('Entrada'),
            ),
            DropdownMenuItem<String?>(
              value: 'SAIDA',
              child: Text('Saída'),
            ),
            DropdownMenuItem<String?>(
              value: 'AJUSTE_ENTRADA',
              child: Text('Ajuste de entrada'),
            ),
            DropdownMenuItem<String?>(
              value: 'AJUSTE_SAIDA',
              child: Text('Ajuste de saída'),
            ),
          ],
          onChanged: (valor) {
            setState(() {
              _tipoSelecionado = valor;
            });
          },
        ),

        const SizedBox(height: 12),

        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              setState(() {
                _lojaSelecionada = null;
                _tipoSelecionado = null;
              });
            },
            icon: const Icon(Icons.filter_alt_off),
            label: const Text('Limpar filtros'),
          ),
        ),

        const SizedBox(height: 8),

        Text(
          '${_movimentacoesFiltradas.length} movimentação(ões) encontrada(s)',
          style: const TextStyle(
            color: AppColors.textoSecundario,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 12),

        if (_movimentacoesFiltradas.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Nenhuma movimentação encontrada com esses filtros.',
                textAlign: TextAlign.center,
              ),
            ),
          ),

        ..._movimentacoesFiltradas.map((movimentacao) {
          return _construirCartao(movimentacao);
        }),
      ],
    );
  }

  Widget _construirCartao(
    Map<String, dynamic> movimentacao,
  ) {
    final tipo = movimentacao['tipo']?.toString() ?? '';
    final cor = _corTipo(tipo);

    return Card(
      color: AppColors.branco,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: cor.withValues(alpha: 0.12),
                  child: Icon(
                    _iconeTipo(tipo),
                    color: cor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    movimentacao['produto_nome']?.toString() ??
                        'Produto não informado',
                    style: const TextStyle(
                      color: AppColors.roxoEscuro,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  'x${movimentacao['quantidade'] ?? 0}',
                  style: TextStyle(
                    color: cor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _nomeTipo(tipo),
              style: TextStyle(
                color: cor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            _informacao(
              Icons.store_outlined,
              movimentacao['loja_nome']?.toString() ??
                  'Loja não informada',
            ),
            const SizedBox(height: 6),
            _informacao(
              Icons.calendar_today_outlined,
              _formatarData(movimentacao['data_hora']),
            ),
            const SizedBox(height: 6),
            _informacao(
              Icons.person_outline,
              movimentacao['usuario']?.toString() ??
                  'Usuário não informado',
            ),
            if ((movimentacao['observacao'] ?? '')
                .toString()
                .trim()
                .isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Observação: ${movimentacao['observacao']}',
                style: const TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _informacao(IconData icone, String texto) {
    return Row(
      children: [
        Icon(
          icone,
          size: 16,
          color: AppColors.textoSecundario,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}