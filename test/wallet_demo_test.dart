import 'package:expense_tracker/wallet_demo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    Size size,
    void Function(bool?) onClosed,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async => onClosed(
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const WalletDemo()),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('The story can be tried and leads to the check', (tester) async {
    bool? go;
    await open(tester, const Size(412, 1000), (result) => go = result);

    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    expect(find.text('₱500'), findsOneWidget);
    await tap('Lunch');
    await tap('Jeep');
    await tap('Fishball');
    await tap('Fishball'); // a second tap spends nothing
    expect(find.text('₱330'), findsOneWidget);
    expect(find.text('Naku, nakalimutang i-record!'), findsOneWidget);

    await tap('Next');
    expect(find.text('Magkaiba ng'), findsOneWidget);
    // Back goes to the page before, not out of the demo.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('₱330'), findsOneWidget);
    await tap('Next');

    await tap('Next');
    expect(find.text('₱150'), findsOneWidget);
    await tap('Save as Untracked');
    expect(find.text('₱170'), findsOneWidget);

    await tap('Next');
    await tap('Subukan sa wallet ko');
    expect(go, isTrue);
  });

  testWidgets('Skip goes straight to the check', (tester) async {
    bool? go;
    await open(tester, const Size(412, 1000), (result) => go = result);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(go, isTrue);
  });

  testWidgets('Every page fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, const Size(320, 640), (_) {});

    for (var page = 0; page < 3; page++) {
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Paano gamitin?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
