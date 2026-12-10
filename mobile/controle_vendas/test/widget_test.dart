import 'package:flutter_test/flutter_test.dart';
import 'package:controle_vendas/main.dart';

void main() {
  testWidgets('Aplicativo Controle de Vendas inicia', (WidgetTester tester) async {
    await tester.pumpWidget(const ControleVendasApp());

    expect(find.text('Controle de Vendas'), findsOneWidget);
    expect(find.text('Acesse sua conta'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}