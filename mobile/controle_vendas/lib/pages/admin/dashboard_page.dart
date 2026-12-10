import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../main.dart';
import '../../services/loja_service.dart';
import '../../services/venda_service.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final VendaService _vendaService = VendaService();
  final LojaService _lojaService = LojaService();

  List<Map<String, dynamic>> _vendas = [];
  List<Map<String, dynamic>> _lojas = [];
  bool _carregando = true;
  String? _erro;
  String _periodoSelecionado = 'Todo o período';
  DateTime? _dataInicial;
  DateTime? _dataFinal;

  final List<String> _periodos = [
    'Todo o período',
    'Hoje',
    'Esta semana',
    'Este mês',
    'Personalizado',
  ];

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final resultados = await Future.wait([
        _vendaService.listarVendas(),
        _lojaService.listarLojas(),
      ]);

      if (!mounted) return;

      setState(() {
        _vendas = resultados[0];
        _lojas = resultados[1];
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

  double _valorVenda(Map<String, dynamic> venda) {
    return double.tryParse(venda['valor'].toString()) ?? 0;
  }

  DateTime? _dataVenda(Map<String, dynamic> venda) {
    final data = DateTime.tryParse(
      venda['data_hora'].toString(),
    );

    return data?.toLocal();
  }

  DateTime _inicioDaSemana(DateTime data) {
    final dia = DateTime(data.year, data.month, data.day);

    return dia.subtract(
      Duration(days: dia.weekday - 1),
    );
  }

  List<Map<String, dynamic>> get _vendasFiltradas {
    final agora = DateTime.now();

    return _vendas.where((venda) {
      final dataVenda = _dataVenda(venda);

      if (dataVenda == null) return false;

      switch (_periodoSelecionado) {
        case 'Hoje':
          return dataVenda.year == agora.year &&
              dataVenda.month == agora.month &&
              dataVenda.day == agora.day;

        case 'Esta semana':
          final inicio = _inicioDaSemana(agora);
          final fim = inicio.add(const Duration(days: 7));

          return !dataVenda.isBefore(inicio) &&
              dataVenda.isBefore(fim);

        case 'Este mês':
          return dataVenda.year == agora.year &&
              dataVenda.month == agora.month;

        case 'Personalizado':
          if (_dataInicial == null || _dataFinal == null) {
            return false;
          }

          final inicio = DateTime(
            _dataInicial!.year,
            _dataInicial!.month,
            _dataInicial!.day,
          );

          final fim = DateTime(
            _dataFinal!.year,
            _dataFinal!.month,
            _dataFinal!.day,
          ).add(const Duration(days: 1));

          return !dataVenda.isBefore(inicio) &&
              dataVenda.isBefore(fim);

        default:
          return true;
      }
    }).toList();
  }

  double get _faturamentoTotal {
    return _vendasFiltradas.fold<double>(
      0,
      (total, venda) => total + _valorVenda(venda),
    );
  }

  Map<int, double> get _faturamentoPorLoja {
    final resultado = <int, double>{};

    for (final venda in _vendasFiltradas) {
      final lojaId = venda['loja'] as int?;

      if (lojaId == null) continue;

      resultado[lojaId] =
          (resultado[lojaId] ?? 0) + _valorVenda(venda);
    }

    return resultado;
  }

  Map<String, double> get _faturamentoPorPagamento {
    final resultado = <String, double>{};

    for (final venda in _vendasFiltradas) {
      final forma = venda['forma_pagamento'].toString();

      resultado[forma] =
          (resultado[forma] ?? 0) + _valorVenda(venda);
    }

    return resultado;
  }

  Map<String, int> get _quantidadePorPagamento {
    final resultado = <String, int>{};

    for (final venda in _vendasFiltradas) {
      final forma = venda['forma_pagamento'].toString();

      resultado[forma] = (resultado[forma] ?? 0) + 1;
    }

    return resultado;
  }

  Map<DateTime, double> get _faturamentoPorDia {
    final resultado = <DateTime, double>{};

    for (final venda in _vendasFiltradas) {
      final data = _dataVenda(venda);

      if (data == null) continue;

      final dia = DateTime(
        data.year,
        data.month,
        data.day,
      );

      resultado[dia] =
          (resultado[dia] ?? 0) + _valorVenda(venda);
    }

    return resultado;
  }

  List<DateTime> get _datasGrafico {
    final datas = _faturamentoPorDia.keys.toList();

    datas.sort((a, b) => a.compareTo(b));

    return datas;
  }

  List<BarChartGroupData> _construirBarras(
    List<DateTime> datas,
  ) {
    final faturamento = _faturamentoPorDia;

    return List.generate(datas.length, (index) {
      final valor = faturamento[datas[index]] ?? 0;

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: valor,
            color: AppColors.roxo,
            width: 16,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(6),
            ),
          ),
        ],
      );
    });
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

  String _formatarValor(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String _formatarData(DateTime? data) {
    if (data == null) return 'Selecionar data';

    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');

    return '$dia/$mes/${data.year}';
  }

  String _formatarDataGrafico(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');

    return '$dia/$mes';
  }

  String _formatarEixo(double valor) {
    if (valor >= 1000000) {
      return '${(valor / 1000000).toStringAsFixed(1)} mi';
    }

    if (valor >= 1000) {
      return '${(valor / 1000).toStringAsFixed(1)} mil';
    }

    return valor.toStringAsFixed(0);
  }

  Future<void> _selecionarDataInicial() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataInicial ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Selecione a data inicial',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );

    if (data == null || !mounted) return;

    setState(() {
      _dataInicial = data;

      if (_dataFinal != null && _dataFinal!.isBefore(data)) {
        _dataFinal = null;
      }
    });
  }

  Future<void> _selecionarDataFinal() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataFinal ?? _dataInicial ?? DateTime.now(),
      firstDate: _dataInicial ?? DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Selecione a data final',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );

    if (data == null || !mounted) return;

    setState(() {
      _dataFinal = data;
    });
  }

  Widget _construirFiltros() {
    final datasValidas = _dataInicial != null &&
        _dataFinal != null;

    return Card(
      color: AppColors.branco,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Período de consulta',
              style: TextStyle(
                color: AppColors.roxoEscuro,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _periodoSelecionado,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.fundo,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              items: _periodos.map((periodo) {
                return DropdownMenuItem<String>(
                  value: periodo,
                  child: Text(periodo),
                );
              }).toList(),
              onChanged: (valor) {
                if (valor == null) return;

                setState(() {
                  _periodoSelecionado = valor;
                });
              },
            ),
            if (_periodoSelecionado == 'Personalizado') ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _selecionarDataInicial,
                      icon: const Icon(
                        Icons.calendar_today_outlined,
                      ),
                      label: Text(
                        _formatarData(_dataInicial),
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.roxo,
                        side: const BorderSide(
                          color: AppColors.borda,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                          horizontal: 8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _dataInicial == null
                          ? null
                          : _selecionarDataFinal,
                      icon: const Icon(
                        Icons.calendar_month_outlined,
                      ),
                      label: Text(
                        _formatarData(_dataFinal),
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.roxo,
                        side: const BorderSide(
                          color: AppColors.borda,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                          horizontal: 8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (!datasValidas) ...[
                const SizedBox(height: 8),
                const Text(
                  'Selecione as duas datas para consultar as vendas.',
                  style: TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _construirIndicador({
    required String titulo,
    required String valor,
    required IconData icone,
  }) {
    return Expanded(
      child: Card(
        color: AppColors.branco,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.borda),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icone,
                color: AppColors.roxo,
                size: 25,
              ),
              const SizedBox(height: 12),
              Text(
                titulo,
                style: const TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                valor,
                style: const TextStyle(
                  color: AppColors.roxoEscuro,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construirGraficoFaturamento() {
    final datas = _datasGrafico;

    if (datas.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text(
            'Nenhuma venda registrada neste período.',
            style: TextStyle(
              color: AppColors.textoSecundario,
            ),
          ),
        ),
      );
    }

    final valores = _faturamentoPorDia.values.toList();

    final maiorValor = valores.reduce(
      (a, b) => a > b ? a : b,
    );

    final maxY = maiorValor > 0 ? maiorValor * 1.2 : 1.0;

    final intervalo = math.max(
      1,
      (datas.length / 6).ceil(),
    );

    final larguraGrafico = math.max(
      MediaQuery.of(context).size.width - 115,
      datas.length * 42.0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total: ${_formatarValor(_faturamentoTotal)}',
          style: const TextStyle(
            color: AppColors.roxo,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: larguraGrafico,
            height: 250,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                barGroups: _construirBarras(datas),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (valor) {
                    return FlLine(
                      color: AppColors.borda,
                      strokeWidth: 1,
                    );
                  },
                ),
                borderData: FlBorderData(
                  show: false,
                ),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (
                      grupo,
                      grupoIndex,
                      barra,
                      rodIndex,
                    ) {
                      final data = datas[grupo.x];

                      return BarTooltipItem(
                        '${_formatarDataGrafico(data)}\n'
                        '${_formatarValor(barra.toY)}',
                        const TextStyle(
                          color: AppColors.branco,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: false,
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: false,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      getTitlesWidget: (valor, meta) {
                        return Text(
                          _formatarEixo(valor),
                          style: const TextStyle(
                            color: AppColors.textoSecundario,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: intervalo.toDouble(),
                      getTitlesWidget: (valor, meta) {
                        final index = valor.toInt();

                        if (index < 0 || index >= datas.length) {
                          return const SizedBox.shrink();
                        }

                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            _formatarDataGrafico(datas[index]),
                            style: const TextStyle(
                              color: AppColors.textoSecundario,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _construirFaturamentoPorLoja() {
    final faturamento = _faturamentoPorLoja;

    if (faturamento.isEmpty) {
      return const Text(
        'Nenhuma venda registrada por loja neste período.',
        style: TextStyle(
          color: AppColors.textoSecundario,
        ),
      );
    }

    final maiorValor = faturamento.values.reduce(
      (a, b) => a > b ? a : b,
    );

    return Column(
      children: _lojas.map((loja) {
        final id = loja['id'] as int;
        final nome = loja['nome'].toString();
        final valor = faturamento[id] ?? 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      nome,
                      style: const TextStyle(
                        color: AppColors.roxoEscuro,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatarValor(valor),
                    style: const TextStyle(
                      color: AppColors.roxo,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: maiorValor > 0 ? valor / maiorValor : 0,
                minHeight: 9,
                borderRadius: BorderRadius.circular(10),
                backgroundColor: AppColors.borda,
                color: AppColors.roxo,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _construirFaturamentoPorPagamento() {
    const formas = [
      'DINHEIRO',
      'CARTAO_CREDITO',
      'CARTAO_DEBITO',
      'PIX',
      'OUTROS',
    ];

    final faturamento = _faturamentoPorPagamento;
    final quantidade = _quantidadePorPagamento;

    return Column(
      children: formas.map((forma) {
        final valor = faturamento[forma] ?? 0;
        final qtd = quantidade[forma] ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.fundo,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.roxo.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  forma == 'PIX'
                      ? Icons.pix
                      : forma == 'DINHEIRO'
                          ? Icons.payments_outlined
                          : Icons.credit_card,
                  color: AppColors.roxo,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nomeFormaPagamento(forma),
                      style: const TextStyle(
                        color: AppColors.roxoEscuro,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$qtd ${qtd == 1 ? 'venda' : 'vendas'}',
                      style: const TextStyle(
                        color: AppColors.textoSecundario,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _formatarValor(valor),
                style: const TextStyle(
                  color: AppColors.roxo,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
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
          Center(
            child: Text(
              _erro!,
              textAlign: TextAlign.center,
            ),
          ),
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

    return RefreshIndicator(
      onRefresh: _carregarDados,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Visão geral',
            style: TextStyle(
              color: AppColors.roxoEscuro,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          _construirFiltros(),

          const SizedBox(height: 16),

          Card(
            color: AppColors.roxo,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Faturamento total',
                    style: TextStyle(
                      color: AppColors.branco,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatarValor(_faturamentoTotal),
                    style: const TextStyle(
                      color: AppColors.branco,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              _construirIndicador(
                titulo: 'Vendas registradas',
                valor: _vendasFiltradas.length.toString(),
                icone: Icons.point_of_sale_outlined,
              ),
              const SizedBox(width: 10),
              _construirIndicador(
                titulo: 'Lojas cadastradas',
                valor: _lojas.length.toString(),
                icone: Icons.store_outlined,
              ),
            ],
          ),

          const SizedBox(height: 28),

          const Text(
            'Faturamento por período',
            style: TextStyle(
              color: AppColors.roxoEscuro,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Acompanhe a evolução das vendas ao longo dos dias.',
            style: TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            color: AppColors.branco,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(
                color: AppColors.borda,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _construirGraficoFaturamento(),
            ),
          ),

          const SizedBox(height: 28),

          const Text(
            'Faturamento por loja',
            style: TextStyle(
              color: AppColors.roxoEscuro,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          _construirFaturamentoPorLoja(),

          const SizedBox(height: 20),

          const Text(
            'Total por forma de pagamento',
            style: TextStyle(
              color: AppColors.roxoEscuro,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          _construirFaturamentoPorPagamento(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fundo,
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _construirConteudo(),
    );
  }
}