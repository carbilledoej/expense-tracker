import 'package:expense_tracker/look.dart';
import 'package:expense_tracker/walkthrough.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(() => look.value = const Look());

  testWidgets('Five pages end with a friend and Start', (tester) async {
    var seen = 0;
    Look? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: WalkthroughScreen(
          next: (_) => const Text('Home screen'),
          markSeen: () async => seen++,
          saveChoice: (value) async => saved = value,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 of 5'), findsOneWidget);
    expect(find.text('Back'), findsNothing);

    for (var page = 2; page <= 5; page++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('$page of 5'), findsOneWidget);
    }

    await tester.ensureVisible(find.text('Sirena'));
    await tester.tap(find.text('Sirena'));
    await tester.pumpAndSettle();
    expect(saved?.friend, Friend.sirena);
    expect(seen, 0);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(seen, 1);
    expect(find.text('Home screen'), findsOneWidget);
  });

  testWidgets('Skip closes the walkthrough', (tester) async {
    var seen = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: WalkthroughScreen(
          next: (_) => const Text('Home screen'),
          markSeen: () async => seen++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(seen, 1);
    expect(find.text('Home screen'), findsOneWidget);
  });
}
