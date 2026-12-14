import 'package:material_ui/material_ui.dart';
import '../../services/fechamento_service.dart';
import '../../services/loja_service.dart';
import '../../services/exportacao_excel_service.dart';
import '../../services/exportacao_pdf_service.dart';

class FechamentoPage extends StatefulWidget {
  const FechamentoPage({super.key});

  @override
  State<FechamentoPage> createState() => _FechamentoPageState();
}

class _FechamentoPageState extends State<FechamentoPage> {
  final FechamentoService _fechamentoService = FechamentoService();
  final LojaService _lojaService = LojaService();

  final ExportacaoExcelService _exportacaoExcelService =
      ExportacaoExcelService();

  final ExportacaoPdfService _exportacaoPdfService =
      ExportacaoPdfService();

  List<Map<String, dynamic>> _lojas = [];
  Map<String, dynamic>? _fechamento;
  int? _lojaSelecionada;
  DateTime _dataSelecionada = DateTime.now();
  DateTime _dataInicio = DateTime(DateTime.now().year, 1, 1);
  DateTime _dataFim = DateTime.now();
  int _anoSelecionado = DateTime.now().year;
  bool _modoPeriodo = false;
  bool _carregando = false;
  bool _exportando = false;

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
      });

      if (lojas.isNotEmpty) {
        _lojaSelecionada = int.tryParse(
          lojas.first['id'].toString(),
        );

        await _consultarFechamento();
      } else {
        setState(() {
          _carregando = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = e.toString();
        _carregando = false;
      });
    }
  }

  Future<void> _consultarFechamento() async {
    if (_lojaSelecionada == null) return;

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final data = _formatarDataApi(_dataSelecionada);

      final resultado = await _fechamentoService.consultarFechamento(
        lojaId: _lojaSelecionada!,
        data: data,
      );

      if (!mounted) return;

      setState(() {
        _fechamento = resultado;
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

  Future<void> _consultarPeriodo() async {
    if (_lojaSelecionada == null) return;

    if (_dataInicio.isAfter(_dataFim)) {
      setState(() {
        _erro = 'A data inicial não pode ser posterior à data final.';
      });
      return;
    }

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final resultado =
          await _fechamentoService.consultarFechamentoPeriodo(
        lojaId: _lojaSelecionada!,
        dataInicio: _formatarDataApi(_dataInicio),
        dataFim: _formatarDataApi(_dataFim),
      );

      if (!mounted) return;

      setState(() {
        _fechamento = resultado;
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

  Future<void> _consultarAtual() async {
    if (_modoPeriodo) {
      await _consultarPeriodo();
    } else {
      await _consultarFechamento();
    }
  }

  String _formatarDataApi(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');

    return '$ano-$mes-$dia';
  }

  String _formatarDataExibicao(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString();

    return '$dia/$mes/$ano';
  }

  String _formatarMoeda(dynamic valor) {
    final numero = double.tryParse(valor.toString()) ?? 0;

    return 'R\$ ${numero.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String _nomeFormaPagamento(String forma) {
    switch (forma) {
      case 'DINHEIRO':
        return 'Dinheiro';
      case 'CARTAO_CREDITO':
        return 'Cartão de crédito';
      case 'CARTAO_DEBITO':
        return 'Cartão de débito';
      case 'PIX':
        return 'Pix';
      case 'OUTROS':
        return 'Outros';
      default:
        return forma;
    }
  }

  Future<void> _selecionarData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (data == null) return;

    setState(() {
      _dataSelecionada = data;
    });

    await _consultarFechamento();
  }

  Future<void> _selecionarDataInicio() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataInicio,
      firstDate: DateTime(2020),
      lastDate: _dataFim,
    );

    if (data == null) return;

    setState(() {
      _dataInicio = data;
      _anoSelecionado = data.year;
    });

    await _consultarPeriodo();
  }

  Future<void> _selecionarDataFim() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataFim,
      firstDate: _dataInicio,
      lastDate: DateTime.now(),
    );

    if (data == null) return;

    setState(() {
      _dataFim = data;
      _anoSelecionado = data.year;
    });

    await _consultarPeriodo();
  }

  Future<void> _selecionarAno(int? ano) async {
    if (ano == null) return;

    final hoje = DateTime.now();

    setState(() {
      _anoSelecionado = ano;
      _dataInicio = DateTime(ano, 1, 1);
      _dataFim = ano == hoje.year
          ? hoje
          : DateTime(ano, 12, 31);
    });

    await _consultarPeriodo();
  }

  Future<void> _exportarExcel() async {
    if (_fechamento == null || _exportando) return;

    setState(() {
      _exportando = true;
    });

    try {
      final dadosExportacao = Map<String, dynamic>.from(_fechamento!);

      if (_modoPeriodo) {
        dadosExportacao['data'] =
            '${_formatarDataApi(_dataInicio)}_a_${_formatarDataApi(_dataFim)}';
      }

      await _exportacaoExcelService.exportarFechamento(
        dadosExportacao,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Planilha preparada para compartilhamento.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao exportar Excel: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _exportando = false;
        });
      }
    }
  }

  Future<void> _exportarPdf() async {
    if (_fechamento == null || _exportando) return;

    setState(() {
      _exportando = true;
    });

    try {
      final dadosExportacao = Map<String, dynamic>.from(_fechamento!);

      if (_modoPeriodo) {
        dadosExportacao['data_inicio'] =
            _formatarDataApi(_dataInicio);

        dadosExportacao['data_fim'] =
            _formatarDataApi(_dataFim);
      } else {
        dadosExportacao['data'] =
            _formatarDataApi(_dataSelecionada);
      }

      await _exportacaoPdfService.exportarFechamento(
        dadosExportacao,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF preparado para compartilhamento.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao exportar PDF: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _exportando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fechamento de caixa'),
      ),
      body: _construirConteudo(),
    );
  }

  Widget _construirConteudo() {
    if (_carregando && _fechamento == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_erro != null && _fechamento == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erro!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _carregarLojas,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _consultarAtual,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _construirFiltros(),
          const SizedBox(height: 20),
          if (_carregando)
            const LinearProgressIndicator(),
          if (_erro != null)
            Text(
              _erro!,
              style: const TextStyle(color: Colors.red),
            ),
          if (_fechamento != null) ...[
            _construirResumoGeral(),
            const SizedBox(height: 16),
            _construirProdutos(),
            const SizedBox(height: 16),
            _construirPagamentos(),
            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _exportando ? null : _exportarExcel,
              icon: const Icon(Icons.file_download),
              label: const Text('Exportar para Excel'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF723F82),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _exportando ? null : _exportarPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Exportar para PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF26243D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),

            if (_exportando) ...[
              const SizedBox(height: 12),
              const Center(
                child: CircularProgressIndicator(),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text('Preparando relatório...'),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _construirFiltros() {
    final anos = List.generate(
      DateTime.now().year - 2019,
      (index) => DateTime.now().year - index,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Consultar fechamento',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<int>(
              initialValue: _lojaSelecionada,
              decoration: const InputDecoration(
                labelText: 'Loja',
                border: OutlineInputBorder(),
              ),
              items: _lojas.map((loja) {
                return DropdownMenuItem<int>(
                  value: int.parse(loja['id'].toString()),
                  child: Text(loja['nome'].toString()),
                );
              }).toList(),
              onChanged: (valor) async {
                if (valor == null) return;

                setState(() {
                  _lojaSelecionada = valor;
                });

                await _consultarAtual();
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<bool>(
              initialValue: _modoPeriodo,
              decoration: const InputDecoration(
                labelText: 'Tipo de consulta',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: false,
                  child: Text('Fechamento diário'),
                ),
                DropdownMenuItem(
                  value: true,
                  child: Text('Fechamento por período'),
                ),
              ],
              onChanged: (valor) async {
                if (valor == null) return;

                setState(() {
                  _modoPeriodo = valor;
                  _fechamento = null;
                  _erro = null;
                });

                await _consultarAtual();
              },
            ),

            const SizedBox(height: 16),

            if (!_modoPeriodo)
              OutlinedButton.icon(
                onPressed: _selecionarData,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  'Data: ${_formatarDataExibicao(_dataSelecionada)}',
                ),
              ),

            if (_modoPeriodo) ...[
              DropdownButtonFormField<int>(
                initialValue: _anoSelecionado,
                decoration: const InputDecoration(
                  labelText: 'Selecionar ano',
                  border: OutlineInputBorder(),
                ),
                items: anos.map((ano) {
                  return DropdownMenuItem<int>(
                    value: ano,
                    child: Text(ano.toString()),
                  );
                }).toList(),
                onChanged: _selecionarAno,
              ),

              const SizedBox(height: 16),

              OutlinedButton.icon(
                onPressed: _selecionarDataInicio,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  'Data inicial: ${_formatarDataExibicao(_dataInicio)}',
                ),
              ),

              const SizedBox(height: 8),

              OutlinedButton.icon(
                onPressed: _selecionarDataFim,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  'Data final: ${_formatarDataExibicao(_dataFim)}',
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _carregando ? null : _consultarPeriodo,
                  icon: const Icon(Icons.search),
                  label: const Text('Consultar período'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _construirResumoGeral() {
    final dados = _fechamento!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Faturamento total',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              _formatarMoeda(dados['faturamento_total']),
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Color(0xFF723F82),
              ),
            ),
            const Divider(height: 28),
            _linhaResumo(
              'Loja',
              dados['loja']?.toString() ?? '-',
            ),
            if (_modoPeriodo) ...[
              _linhaResumo(
                'Data inicial',
                _formatarDataExibicao(_dataInicio),
              ),
              _linhaResumo(
                'Data final',
                _formatarDataExibicao(_dataFim),
              ),
            ] else
              _linhaResumo(
                'Data',
                _formatarDataExibicao(_dataSelecionada),
              ),
            _linhaResumo(
              'Vendas realizadas',
              dados['quantidade_vendas']?.toString() ?? '0',
            ),
            _linhaResumo(
              'Unidades vendidas',
              dados['total_unidades_vendidas']?.toString() ?? '0',
            ),
            _linhaResumo(
              'Vendas sem itens',
              _formatarMoeda(
                dados['faturamento_vendas_sem_itens'],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirProdutos() {
    final produtos = (_fechamento!['faturamento_por_produto'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Produtos vendidos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (produtos.isEmpty)
              const Text('Nenhum produto vendido neste período.')
            else
              ...produtos.map((produto) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    produto['produto_nome'].toString(),
                  ),
                  subtitle: Text(
                    '${produto['quantidade']} unidade(s)',
                  ),
                  trailing: Text(
                    _formatarMoeda(produto['faturamento']),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _construirPagamentos() {
    final pagamentos =
        (_fechamento!['faturamento_por_forma_pagamento'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Formas de pagamento',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (pagamentos.isEmpty)
              const Text('Nenhum pagamento registrado neste período.')
            else
              ...pagamentos.map((pagamento) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _nomeFormaPagamento(
                      pagamento['forma_pagamento'].toString(),
                    ),
                  ),
                  subtitle: Text(
                    '${pagamento['quantidade_vendas']} venda(s)',
                  ),
                  trailing: Text(
                    _formatarMoeda(pagamento['faturamento']),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _linhaResumo(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titulo),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}