import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class ExportacaoPdfService {
  Future<void> exportarFechamento(
    Map<String, dynamic> fechamento,
  ) async {
    final pdf = pw.Document();
    final loja = fechamento['loja']?.toString() ?? 'Loja';
    final data = fechamento['data']?.toString() ?? '';
    final dataInicio = fechamento['data_inicio']?.toString();
    final dataFim = fechamento['data_fim']?.toString();

    final fechamentoPorPeriodo =
        dataInicio != null && dataFim != null;

    final produtos = _lista(
      fechamento['faturamento_por_produto'],
    );

    final pagamentos = _lista(
      fechamento['faturamento_por_forma_pagamento'],
    );

    final periodo = fechamentoPorPeriodo
        ? '$dataInicio até $dataFim'
        : data;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Center(
            child: pw.Text(
              'FECHAMENTO DE CAIXA',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),

          pw.SizedBox(height: 20),

          pw.Text(
            'Loja: $loja',
            style: const pw.TextStyle(fontSize: 12),
          ),

          pw.Text(
            fechamentoPorPeriodo
                ? 'Período: $periodo'
                : 'Data: $data',
            style: const pw.TextStyle(fontSize: 12),
          ),

          pw.SizedBox(height: 20),

          _titulo('RESUMO GERAL'),

          _tabela([
            ['Descrição', 'Valor'],
            [
              'Quantidade de vendas',
              _inteiro(fechamento['quantidade_vendas']).toString(),
            ],
            [
              'Unidades vendidas',
              _inteiro(fechamento['total_unidades_vendidas']).toString(),
            ],
            [
              'Faturamento total',
              _moeda(fechamento['faturamento_total']),
            ],
            [
              'Vendas sem itens',
              _moeda(fechamento['faturamento_vendas_sem_itens']),
            ],
          ]),

          pw.SizedBox(height: 20),

          _titulo('PRODUTOS VENDIDOS'),

          _tabela([
            ['Produto', 'Quantidade', 'Faturamento'],
            if (produtos.isEmpty)
              ['Nenhum produto vendido', '', '']
            else
              ...produtos.map(
                (produto) => [
                  produto['produto_nome']?.toString() ?? '',
                  _inteiro(produto['quantidade']).toString(),
                  _moeda(produto['faturamento']),
                ],
              ),
          ]),

          pw.SizedBox(height: 20),

          _titulo('FORMAS DE PAGAMENTO'),

          _tabela([
            ['Forma de pagamento', 'Vendas', 'Faturamento'],
            if (pagamentos.isEmpty)
              ['Nenhum pagamento registrado', '', '']
            else
              ...pagamentos.map(
                (pagamento) => [
                  _nomeFormaPagamento(
                    pagamento['forma_pagamento']?.toString() ?? '',
                  ),
                  _inteiro(
                    pagamento['quantidade_vendas'],
                  ).toString(),
                  _moeda(pagamento['faturamento']),
                ],
              ),
          ]),
        ],
      ),
    );

    final bytes = await pdf.save();

    final identificacaoData = fechamentoPorPeriodo
        ? '${dataInicio}_a_$dataFim'
        : data;

    final nomeArquivo =
        'fechamento_${_limparNomeArquivo(identificacaoData)}.pdf';

    final arquivo = XFile.fromData(
      Uint8List.fromList(bytes),
      mimeType: 'application/pdf',
      name: nomeArquivo,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: [arquivo],
        fileNameOverrides: [nomeArquivo],
        subject: 'Fechamento de caixa - $loja',
        text: fechamentoPorPeriodo
            ? 'Fechamento de caixa de $loja: $periodo'
            : 'Fechamento de caixa de $loja - $data',
      ),
    );
  }

  pw.Widget _titulo(String texto) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        texto,
        style: pw.TextStyle(
          fontSize: 13,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _tabela(List<List<String>> dados) {
    return pw.TableHelper.fromTextArray(
      data: dados,
      border: pw.TableBorder.all(
        color: PdfColors.grey400,
        width: 0.5,
      ),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColors.grey300,
      ),
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        fontSize: 9,
      ),
      cellStyle: const pw.TextStyle(
        fontSize: 9,
      ),
      cellAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.all(6),
    );
  }

  List<Map<String, dynamic>> _lista(dynamic valor) {
    if (valor is! List) return [];

    return valor
        .whereType<Map>()
        .map(
          (item) => Map<String, dynamic>.from(item),
        )
        .toList();
  }

  int _inteiro(dynamic valor) {
    return int.tryParse(valor?.toString() ?? '') ?? 0;
  }

  double _numero(dynamic valor) {
    return double.tryParse(valor?.toString() ?? '') ?? 0.0;
  }

  String _moeda(dynamic valor) {
    final numero = _numero(valor);

    return 'R\$ ${numero.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String _limparNomeArquivo(String valor) {
    return valor
        .replaceAll('-', '_')
        .replaceAll('/', '_')
        .replaceAll(' ', '_');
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
}