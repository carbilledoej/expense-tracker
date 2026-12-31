import 'package:material_ui/material_ui.dart';

import 'dashboard.dart';
import 'look.dart';
import 'theme.dart';
import 'walkthrough.dart';
import 'welcome.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  look.value = await loadLook();
  runApp(ExpenseTrackerApp(showWelcome: !await welcomeSeen()));
}

class ExpenseTrackerApp extends StatefulWidget {
  const ExpenseTrackerApp({super.key, required this.showWelcome});

  final bool showWelcome;

  @override
  State<ExpenseTrackerApp> createState() => _ExpenseTrackerAppState();
}

class _ExpenseTrackerAppState extends State<ExpenseTrackerApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A new season can start while the app is in the background.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: look,
      builder: (_, value, _) {
        final season = value.seasonOn(DateTime.now());
        return MaterialApp(
          title: 'AlkanSaya',
          debugShowCheckedModeBanner: false,
          // The phone's light or dark setting picks one of these.
          theme: buildTheme(season, Brightness.light),
          darkTheme: buildTheme(season, Brightness.dark),
          home: widget.showWelcome
              ? WelcomeScreen(
                  next: (_) => WalkthroughScreen(
                    next: (_) => const DashboardScreen(),
                  ),
                )
              : const DashboardScreen(),
        );
      },
    );
  }
}
