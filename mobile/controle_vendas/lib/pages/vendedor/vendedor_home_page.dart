import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../services/venda_service.dart';
import '../../services/fechamento_service.dart';
import '../../services/exportacao_pdf_service.dart';
import '../admin/vendas/nova_venda_page.dart';

class VendedorHomePage extends StatefulWidget {
  final String username;
  final int lojaId;
  final String nomeLoja;
  final Future<void> Function() onLogout;

  const VendedorHomePage({
    super.key,
    required this.username,
    required this.lojaId,
    required this.nomeLoja,
    required this.onLogout,
  });

  @override
  State<VendedorHomePage> createState() => _VendedorHomePageState();
}

class _VendedorHomePageState extends State<VendedorHomePage> {
  final VendaService _vendaService = VendaService();
  final FechamentoService _fechamentoService = FechamentoService();
  final ExportacaoPdfService _exportacaoPdfService =
      ExportacaoPdfService();

  List<Map<String, dynamic>> _vendas = [];
  bool _carregando = true;
  bool _gerandoFechamento = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarVendas();
  }

  bool _ehVendaDeHoje(Map<String, dynamic> venda) {
    try {
      final dataVenda = DateTime.parse(
        venda['data_hora'].toString(),
      ).toLocal();

      final hoje = DateTime.now();

      return dataVenda.year == hoje.year &&
          dataVenda.month == hoje.month &&
          dataVenda.day == hoje.day;
    } catch (_) {
      return false;
    }
  }

  Future<void> _carregarVendas() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final todasVendas = await _vendaService.listarVendas();
      final vendasHoje = todasVendas
          .where(_ehVendaDeHoje)
          .toList();

      if (!mounted) return;

      setState(() {
        _vendas = vendasHoje;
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

  double get _totalVendas {
    return _vendas.fold<double>(
      0,
      (total, venda) {
        return total +
            (double.tryParse(venda['valor'].toString()) ?? 0);
      },
    );
  }

  String _formatarValor(dynamic valor) {
    final numero = double.tryParse(valor.toString()) ?? 0;

    return 'R\$ ${numero.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  int _inteiro(dynamic valor) {
    return int.tryParse(valor?.toString() ?? '') ?? 0;
  }

  String _formatarPagamento(String formaPagamento) {
    switch (formaPagamento) {
      case 'DINHEIRO':
        return 'Dinheiro';
      case 'CARTAO_CREDITO':
        return 'Cartão de Crédito';
      case 'CARTAO_DEBITO':
        return 'Cartão de Débito';
      case 'PIX':
        return 'Pix';
      case 'OUTROS':
        return 'Outros';
      default:
        return formaPagamento;
    }
  }

  String _formatarData(String data) {
    final dataHora = DateTime.parse(data).toLocal();
    final dia = dataHora.day.toString().padLeft(2, '0');
    final mes = dataHora.month.toString().padLeft(2, '0');
    final ano = dataHora.year.toString();
    final hora = dataHora.hour.toString().padLeft(2, '0');
    final minuto = dataHora.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$ano às $hora:$minuto';
  }

  String _dataAtualParaApi() {
    final hoje = DateTime.now();
    final ano = hoje.year.toString();
    final mes = hoje.month.toString().padLeft(2, '0');
    final dia = hoje.day.toString().padLeft(2, '0');

    return '$ano-$mes-$dia';
  }

  Future<void> _gerarFechamentoPdf() async {
    setState(() {
      _gerandoFechamento = true;
    });

    try {
      final data = _dataAtualParaApi();

      final resultado = await _fechamentoService.consultarFechamento(
        lojaId: widget.lojaId,
        data: data,
      );

      if (!mounted) return;

      // Garante que o PDF identifique corretamente a loja
      // e a data consultada.
      final fechamento = <String, dynamic>{
        ...resultado,
        'loja': widget.nomeLoja,
        'data': data,
      };

      final quantidadeVendas = _inteiro(
        fechamento['quantidade_vendas'],
      );

      final unidadesVendidas = _inteiro(
        fechamento['total_unidades_vendidas'],
      );

      final faturamento = fechamento['faturamento_total'];

      final compartilhar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Fechamento diário'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.nomeLoja),
              const SizedBox(height: 16),
              const Text(
                'Resumo do dia',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              Text('Vendas realizadas: $quantidadeVendas'),
              const SizedBox(height: 6),
              Text('Unidades vendidas: $unidadesVendidas'),
              const SizedBox(height: 6),
              Text(
                'Faturamento total: ${_formatarValor(faturamento)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.roxo,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Deseja gerar e compartilhar o PDF deste fechamento?',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Compartilhar PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.roxo,
                foregroundColor: AppColors.branco,
              ),
            ),
          ],
        ),
      );

      if (compartilhar != true || !mounted) return;

      await _exportacaoPdfService.exportarFechamento(fechamento);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao gerar fechamento: '
            '${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _gerandoFechamento = false;
        });
      }
    }
  }

  Future<void> _abrirNovaVenda() async {
    final resultado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => NovaVendaPage(
          tipoUsuario: 'VENDEDOR',
          lojaId: widget.lojaId,
          nomeLoja: widget.nomeLoja,
        ),
      ),
    );

    if (resultado == true && mounted) {
      await _carregarVendas();
    }
  }

  Future<void> _editarVenda(
    Map<String, dynamic> venda,
  ) async {
    final resultado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => NovaVendaPage(
          tipoUsuario: 'VENDEDOR',
          lojaId: widget.lojaId,
          nomeLoja: widget.nomeLoja,
          venda: venda,
        ),
      ),
    );

    if (resultado == true && mounted) {
      await _carregarVendas();
    }
  }

  Future<void> _confirmarExclusao(
    Map<String, dynamic> venda,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir venda'),
        content: Text(
          'Deseja realmente excluir a venda #${venda['id']}?',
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
      await _vendaService.excluirVenda(venda['id'] as int);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Venda excluída com sucesso!'),
          backgroundColor: AppColors.verde,
        ),
      );

      await _carregarVendas();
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

  Future<void> _confirmarLogout() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta'),
        content: const Text(
          'Deseja realmente encerrar sua sessão?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.roxo,
              foregroundColor: AppColors.branco,
            ),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await widget.onLogout();
    }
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
              onPressed: _carregarVendas,
              child: const Text('Tentar novamente'),
            ),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: _carregarVendas,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Olá, ${widget.username}!',
            style: const TextStyle(
              color: AppColors.roxoEscuro,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.nomeLoja,
            style: const TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 24),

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
                    'Total em vendas de hoje',
                    style: TextStyle(
                      color: AppColors.branco,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _formatarValor(_totalVendas),
                    style: const TextStyle(
                      color: AppColors.branco,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_vendas.length} vendas registradas hoje',
                    style: const TextStyle(
                      color: AppColors.branco,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _abrirNovaVenda,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.verde,
                foregroundColor: AppColors.roxoEscuro,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text(
                'Registrar nova venda',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _gerandoFechamento
                  ? null
                  : _gerarFechamentoPdf,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.roxo,
                foregroundColor: AppColors.branco,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _gerandoFechamento
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.branco,
                      ),
                    )
                  : const Icon(Icons.picture_as_pdf),
              label: Text(
                _gerandoFechamento
                    ? 'Preparando fechamento...'
                    : 'Fechamento diário (PDF)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),

          const Text(
            'Minhas vendas de hoje',
            style: TextStyle(
              color: AppColors.roxoEscuro,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 14),

          if (_vendas.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Column(
                children: [
                  Icon(
                    Icons.point_of_sale_outlined,
                    size: 48,
                    color: AppColors.textoSecundario,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Nenhuma venda registrada hoje.',
                    style: TextStyle(
                      color: AppColors.textoSecundario,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._vendas.map((venda) {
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
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Venda #${venda['id']}',
                            style: const TextStyle(
                              color: AppColors.roxoEscuro,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _formatarValor(venda['valor']),
                            style: const TextStyle(
                              color: AppColors.verde,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _formatarPagamento(
                          venda['forma_pagamento'].toString(),
                        ),
                        style: const TextStyle(
                          color: AppColors.textoSecundario,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatarData(
                          venda['data_hora'].toString(),
                        ),
                        style: const TextStyle(
                          color: AppColors.textoSecundario,
                          fontSize: 13,
                        ),
                      ),
                      if (venda['observacao'] != null &&
                          venda['observacao'].toString().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          venda['observacao'].toString(),
                          style: const TextStyle(
                            color: AppColors.textoSecundario,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => _editarVenda(venda),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                            ),
                            label: const Text('Editar'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.roxo,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () =>
                                _confirmarExclusao(venda),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                            ),
                            label: const Text('Excluir'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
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
          'Painel do Vendedor',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _confirmarLogout,
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _construirConteudo(),
    );
  }
}