import 'package:material_ui/material_ui.dart';

import 'dashboard.dart';
import 'theme.dart';
import 'welcome.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ExpenseTrackerApp(showWelcome: !await welcomeSeen()));
}

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key, required this.showWelcome});

  final bool showWelcome;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker',
      debugShowCheckedModeBanner: false,
      // The phone's light or dark setting picks one of these.
      theme: buildTheme(AppColors.light, Brightness.light),
      darkTheme: buildTheme(AppColors.dark, Brightness.dark),
      home: showWelcome
          ? WelcomeScreen(next: (_) => const DashboardScreen())
          : const DashboardScreen(),
    );
  }
}
