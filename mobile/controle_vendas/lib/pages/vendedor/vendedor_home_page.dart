import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../services/venda_service.dart';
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

  List<Map<String, dynamic>> _vendas = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarVendas();
  }

  Future<void> _carregarVendas() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final vendas = await _vendaService.listarVendas();

      if (!mounted) return;

      setState(() {
        _vendas = vendas;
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
                    'Total em vendas',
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
                    '${_vendas.length} vendas registradas',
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

          const SizedBox(height: 28),

          const Text(
            'Minhas vendas',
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
                    'Nenhuma venda registrada.',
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