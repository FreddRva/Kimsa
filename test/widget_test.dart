import 'package:flutter_test/flutter_test.dart';
import 'package:kisma/main.dart';

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KismaApp());

    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
