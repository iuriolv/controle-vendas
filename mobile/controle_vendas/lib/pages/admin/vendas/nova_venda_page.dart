import 'package:material_ui/material_ui.dart';
import '../../../main.dart';
import '../../../services/loja_service.dart';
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
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _observacaoController =
      TextEditingController();

  final VendaService _vendaService = VendaService();
  final LojaService _lojaService = LojaService();

  String? _formaPagamento;
  int? _lojaSelecionada;
  List<Map<String, dynamic>> _lojas = [];
  bool _carregandoLojas = false;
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

  @override
  void initState() {
    super.initState();

    if (_ehEdicao) {
      _valorController.text =
          widget.venda!['valor'].toString();

      _observacaoController.text =
          widget.venda!['observacao']?.toString() ?? '';

      _formaPagamento =
          widget.venda!['forma_pagamento']?.toString();

      _lojaSelecionada =
          widget.venda!['loja'] as int?;
    } else {
      _lojaSelecionada = widget.lojaId;
    }

    if (_ehAdministrador) {
      _carregarLojas();
    }
  }

  @override
  void dispose() {
    _valorController.dispose();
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
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregandoLojas = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  double? _converterValor(String texto) {
    String valor = texto.trim().replaceAll(' ', '');

    if (valor.isEmpty) return null;

    final temVirgula = valor.contains(',');
    final temPonto = valor.contains('.');

    if (temVirgula && temPonto) {
      if (valor.lastIndexOf(',') > valor.lastIndexOf('.')) {
        valor = valor
            .replaceAll('.', '')
            .replaceAll(',', '.');
      } else {
        valor = valor.replaceAll(',', '');
      }
    } else if (temVirgula) {
      valor = valor.replaceAll(',', '.');
    }

    return double.tryParse(valor);
  }

  Future<void> _salvarVenda() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final valor = _converterValor(_valorController.text);

    if (valor == null || valor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Informe um valor válido para a venda.',
          ),
        ),
      );
      return;
    }

    if (_formaPagamento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecione uma forma de pagamento.',
          ),
        ),
      );
      return;
    }

    if (_lojaSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecione uma loja para a venda.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _salvando = true;
    });

    try {
      if (_ehEdicao) {
        await _vendaService.atualizarVenda(
          vendaId: widget.venda!['id'] as int,
          valor: valor.toStringAsFixed(2),
          formaPagamento: _formaPagamento!,
          lojaId: _lojaSelecionada,
          observacao: _observacaoController.text.trim(),
        );
      } else {
        await _vendaService.cadastrarVenda(
          valor: valor.toStringAsFixed(2),
          formaPagamento: _formaPagamento!,
          lojaId: _lojaSelecionada,
          observacao: _observacaoController.text.trim(),
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _ehEdicao
                ? 'Venda atualizada com sucesso!'
                : 'Venda cadastrada com sucesso!',
          ),
        ),
      );

      Navigator.of(context).pop(true);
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
        title: Text(
          _ehEdicao ? 'Editar venda' : 'Nova venda',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _ehEdicao
                    ? 'Alterar dados da venda #${widget.venda!['id']}'
                    : 'Dados da venda',
                style: const TextStyle(
                  color: AppColors.roxoEscuro,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _valorController,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Valor da venda',
                  hintText: 'Ex.: 25,50',
                  prefixText: 'R\$ ',
                  filled: true,
                  fillColor: AppColors.branco,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o valor da venda.';
                  }

                  final numero = _converterValor(value);

                  if (numero == null || numero <= 0) {
                    return 'Informe um valor válido.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 18),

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
                validator: (value) {
                  if (value == null) {
                    return 'Selecione uma forma de pagamento.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 18),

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
                            child: Text(
                              loja['nome'].toString(),
                            ),
                          );
                        }).toList(),
                        onChanged: (valor) {
                          setState(() {
                            _lojaSelecionada = valor;
                          });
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
                  onPressed: _salvando || _carregandoLojas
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
                    _salvando
                        ? 'Salvando...'
                        : _ehEdicao
                            ? 'Salvar alterações'
                            : 'Salvar venda',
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