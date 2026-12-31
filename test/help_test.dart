import 'package:expense_tracker/help.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Help explains the buttons with their icons', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HelpScreen()));
    await tester.pumpAndSettle();

    for (final section in [
      'Sa taas ng screen',
      'Sa loob ng More',
      'Sa baba ng screen',
      'Paano ba...?',
    ]) {
      expect(find.text(section), findsOneWidget);
    }
    expect(find.byIcon(Icons.savings), findsOneWidget);
    expect(find.text('Wallet check'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
