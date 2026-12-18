import 'package:material_ui/material_ui.dart';
import '../../../main.dart';
import '../../../services/loja_service.dart';
import '../../../services/venda_service.dart';
import 'nova_venda_page.dart';

class VendasPage extends StatefulWidget {
  const VendasPage({super.key});

  @override
  State<VendasPage> createState() => _VendasPageState();
}

class _VendasPageState extends State<VendasPage> {
  final VendaService _vendaService = VendaService();
  final LojaService _lojaService = LojaService();

  List<Map<String, dynamic>> _vendas = [];
  Map<int, String> _nomesLojas = {};
  bool _carregando = true;
  bool _limpandoVendas = false;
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
      final resultados = await Future.wait([
        _vendaService.listarVendas(),
        _lojaService.listarLojas(),
      ]);

      final vendas = resultados[0];
      final lojas = resultados[1];

      if (!mounted) return;

      setState(() {
        _vendas = vendas;
        _nomesLojas = {
          for (final loja in lojas)
            loja['id'] as int: loja['nome'].toString(),
        };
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

  Future<void> _abrirNovaVenda() async {
    final resultado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const NovaVendaPage(
          tipoUsuario: 'ADMINISTRADOR',
        ),
      ),
    );

    if (resultado == true && mounted) {
      await _carregarVendas();
    }
  }

  Future<void> _editarVenda(Map<String, dynamic> venda) async {
    final resultado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => NovaVendaPage(
          tipoUsuario: 'ADMINISTRADOR',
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
      builder: (context) {
        return AlertDialog(
          title: const Text('Excluir venda'),
          content: Text(
            'Tem certeza que deseja excluir a venda #${venda['id']}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmar != true || !mounted) return;

    try {
      await _vendaService.excluirVenda(venda['id'] as int);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Venda excluída com sucesso!'),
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
        ),
      );
    }
  }

  Future<void> _confirmarLimpezaVendas() async {
    final quantidade = _vendas.length;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Limpar todas as vendas?'),
          content: Text(
            'Esta ação excluirá permanentemente as $quantidade vendas '
            'de todas as lojas e os respectivos itens vendidos.\n\n'
            'O estoque atual, os produtos e o histórico de movimentações '
            'serão preservados.\n\n'
            'Essa operação não poderá ser desfeita. Deseja continuar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Limpar todas'),
            ),
          ],
        );
      },
    );

    if (confirmar != true || !mounted) return;

    setState(() {
      _limpandoVendas = true;
    });

    try {
      final resultado = await _vendaService.limparTodasVendas();

      if (!mounted) return;

      final excluidas = resultado['vendas_excluidas'] ?? 0;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$excluidas vendas excluídas com sucesso!',
          ),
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
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _limpandoVendas = false;
        });
      }
    }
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

  String _formatarValor(dynamic valor) {
    final numero = double.tryParse(valor.toString()) ?? 0;
    return 'R\$ ${numero.toStringAsFixed(2).replaceAll('.', ',')}';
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

    if (_vendas.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 100),
          Icon(
            Icons.point_of_sale_outlined,
            color: AppColors.textoSecundario,
            size: 56,
          ),
          SizedBox(height: 16),
          Center(
            child: Text('Nenhuma venda cadastrada.'),
          ),
        ],
      );
    }

    final totalVendas = _vendas.fold<double>(
      0,
      (total, venda) {
        return total +
            (double.tryParse(venda['valor'].toString()) ?? 0);
      },
    );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Vendas registradas',
          style: TextStyle(
            color: AppColors.roxoEscuro,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${_vendas.length} vendas encontradas',
          style: const TextStyle(
            color: AppColors.textoSecundario,
          ),
        ),
        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: _limpandoVendas ? null : _confirmarLimpezaVendas,
          icon: _limpandoVendas
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.red,
                  ),
                )
              : const Icon(Icons.delete_sweep_outlined),
          label: Text(
            _limpandoVendas
                ? 'Limpando vendas...'
                : 'Limpar todas as vendas',
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red,
            side: const BorderSide(color: Colors.red),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),

        const SizedBox(height: 20),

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
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatarValor(totalVendas),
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

        const SizedBox(height: 24),

        ..._vendas.map((venda) {
          final lojaId = venda['loja'] as int?;

          final nomeLoja = lojaId == null
              ? 'Loja não informada'
              : _nomesLojas[lojaId] ?? 'Loja #$lojaId';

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
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Venda #${venda['id']}',
                        style: const TextStyle(
                          color: AppColors.roxoEscuro,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        _formatarValor(venda['valor']),
                        style: const TextStyle(
                          color: AppColors.verde,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _informacao(Icons.store_outlined, nomeLoja),
                  const SizedBox(height: 8),
                  _informacao(
                    Icons.person_outline,
                    venda['usuario'].toString(),
                  ),
                  const SizedBox(height: 8),
                  _informacao(
                    Icons.payment_outlined,
                    _formatarPagamento(
                      venda['forma_pagamento'].toString(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _informacao(
                    Icons.calendar_today_outlined,
                    _formatarData(venda['data_hora'].toString()),
                  ),
                  if (venda['observacao'] != null &&
                      venda['observacao'].toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _informacao(
                      Icons.notes_outlined,
                      venda['observacao'].toString(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(color: AppColors.borda),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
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
                        onPressed: () => _confirmarExclusao(venda),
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
    );
  }

  Widget _informacao(IconData icone, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icone,
          color: AppColors.roxo,
          size: 18,
        ),
        const SizedBox(width: 10),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.roxoEscuro,
        foregroundColor: AppColors.branco,
        title: const Text(
          'Gerenciamento de Vendas',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _carregarVendas,
        child: _construirConteudo(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _abrirNovaVenda,
        backgroundColor: AppColors.roxo,
        child: const Icon(Icons.add),
      ),
    );
  }
}