import 'package:expense_tracker/tour.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A screen with only two of the spots, and a button that starts the tour.
Widget app() => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              const TourTarget(TourSpot.friend, child: Text('friend here')),
              FilledButton(
                onPressed: () => showTour(context, TourTab.home),
                child: const Text('Start tour'),
              ),
            ],
          ),
          floatingActionButton: TourTarget(
            TourSpot.add,
            child: FloatingActionButton(
              onPressed: () {},
              child: const Icon(Icons.add),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('The tour shows only the spots on screen', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Start tour'));
    await tester.pumpAndSettle();

    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('Your friend'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('Add expense'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsNothing);
  });

  testWidgets('Each tab can be picked', (tester) async {
    TourTab? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async => picked = await pickTour(context),
              child: const Text('Pick'),
            ),
          ),
        ),
      ),
    );

    for (final tab in TourTab.values) {
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(tab.label));
      await tester.pumpAndSettle();
      expect(picked, tab);
    }
  });

  testWidgets('Stop ends the tour', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Start tour'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2'), findsNothing);
  });
}
