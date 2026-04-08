import 'package:flutter_test/flutter_test.dart';
import 'package:kimsa/main.dart';

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KimsaApp());

    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
