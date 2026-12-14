import 'dart:typed_data';
import 'package:excel_ce/excel_ce.dart';
import 'package:share_plus/share_plus.dart';

class ExportacaoExcelService {
  Future<void> exportarFechamento(
    Map<String, dynamic> fechamento,
  ) async {
    final excel = Excel.createExcel();

    excel.rename('Sheet1', 'Fechamento');

    final sheet = excel['Fechamento'];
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

    // Cabeçalho
    sheet.appendRow([
      TextCellValue('FECHAMENTO DE CAIXA'),
    ]);

    sheet.appendRow([
      TextCellValue('Loja'),
      TextCellValue(loja),
    ]);

    if (fechamentoPorPeriodo) {
      sheet.appendRow([
        TextCellValue('Data inicial'),
        TextCellValue(dataInicio),
      ]);

      sheet.appendRow([
        TextCellValue('Data final'),
        TextCellValue(dataFim),
      ]);
    } else {
      sheet.appendRow([
        TextCellValue('Data'),
        TextCellValue(data),
      ]);
    }

    sheet.appendRow([]);

    sheet.appendRow([
      TextCellValue('RESUMO GERAL'),
    ]);

    sheet.appendRow([
      TextCellValue('Quantidade de vendas'),
      IntCellValue(
        _inteiro(fechamento['quantidade_vendas']),
      ),
    ]);

    sheet.appendRow([
      TextCellValue('Unidades vendidas'),
      IntCellValue(
        _inteiro(fechamento['total_unidades_vendidas']),
      ),
    ]);

    sheet.appendRow([
      TextCellValue('Faturamento total'),
      DoubleCellValue(
        _numero(fechamento['faturamento_total']),
      ),
    ]);

    sheet.appendRow([
      TextCellValue('Vendas sem itens'),
      DoubleCellValue(
        _numero(fechamento['faturamento_vendas_sem_itens']),
      ),
    ]);

    sheet.appendRow([]);

    sheet.appendRow([
      TextCellValue('PRODUTOS VENDIDOS'),
    ]);

    sheet.appendRow([
      TextCellValue('Produto'),
      TextCellValue('Quantidade'),
      TextCellValue('Faturamento'),
    ]);

    if (produtos.isEmpty) {
      sheet.appendRow([
        TextCellValue('Nenhum produto vendido'),
      ]);
    } else {
      for (final produto in produtos) {
        sheet.appendRow([
          TextCellValue(
            produto['produto_nome']?.toString() ?? '',
          ),
          IntCellValue(
            _inteiro(produto['quantidade']),
          ),
          DoubleCellValue(
            _numero(produto['faturamento']),
          ),
        ]);
      }
    }

    sheet.appendRow([]);

    sheet.appendRow([
      TextCellValue('FORMAS DE PAGAMENTO'),
    ]);

    sheet.appendRow([
      TextCellValue('Forma de pagamento'),
      TextCellValue('Quantidade de vendas'),
      TextCellValue('Faturamento'),
    ]);

    if (pagamentos.isEmpty) {
      sheet.appendRow([
        TextCellValue('Nenhum pagamento registrado'),
      ]);
    } else {
      for (final pagamento in pagamentos) {
        sheet.appendRow([
          TextCellValue(
            _nomeFormaPagamento(
              pagamento['forma_pagamento']?.toString() ?? '',
            ),
          ),
          IntCellValue(
            _inteiro(pagamento['quantidade_vendas']),
          ),
          DoubleCellValue(
            _numero(pagamento['faturamento']),
          ),
        ]);
      }
    }

    final bytes = excel.save();

    if (bytes == null) {
      throw Exception(
        'Não foi possível gerar a planilha Excel.',
      );
    }

    final identificacaoData = fechamentoPorPeriodo
        ? '${dataInicio}_a_$dataFim'
        : data;

    final nomeArquivo =
        'fechamento_${_limparNomeArquivo(identificacaoData)}.xlsx';

    final arquivo = XFile.fromData(
      Uint8List.fromList(bytes),
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );

    await SharePlus.instance.share(
      ShareParams(
        files: [arquivo],
        fileNameOverrides: [nomeArquivo],
        subject: 'Fechamento de caixa - $loja',
        text: fechamentoPorPeriodo
            ? 'Fechamento de caixa de $loja: $dataInicio até $dataFim'
            : 'Fechamento de caixa de $loja - $data',
      ),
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

  double _numero(dynamic valor) {
    return double.tryParse(
          valor?.toString() ?? '',
        ) ??
        0.0;
  }

  int _inteiro(dynamic valor) {
    return int.tryParse(
          valor?.toString() ?? '',
        ) ??
        0;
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