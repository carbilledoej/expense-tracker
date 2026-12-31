import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'mascot.dart';
import 'theme.dart';

const slogan = 'Bawat piso, may plano.';

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'welcome.txt'));

/// Whether the welcome screen was already shown on this phone.
Future<bool> welcomeSeen() async {
  try {
    return await (await _file).exists();
  } catch (error) {
    // Never keep the user away from the app because of this.
    debugPrint('Welcome loading error: $error');
    return true;
  }
}

Future<void> _saveSeen() async {
  try {
    final file = await _file;
    await file.create(recursive: true);
  } catch (error) {
    debugPrint('Welcome saving error: $error');
  }
}

/// Shown the first time the app opens.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.next});

  /// Builds the screen that opens after this one.
  final WidgetBuilder next;

  void _start(BuildContext context) {
    _saveSeen();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    TextStyle style(double size, [FontWeight weight = FontWeight.w800]) =>
        TextStyle(
          fontSize: size,
          height: 1.3,
          fontWeight: weight,
          color: colors.onHeader,
        );

    return Scaffold(
      backgroundColor: colors.goals,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text("Hi, I'm Tarsave!", style: style(18)),
                      ),
                      const SizedBox(height: 16),
                      const Mascot(Mood.happy, size: 220, bob: true),
                      const SizedBox(height: 20),
                      Text(
                        'Expense Tracker',
                        textAlign: TextAlign.center,
                        style: style(34),
                      ),
                      Text(
                        slogan,
                        textAlign: TextAlign.center,
                        style: style(21),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Record what you spend, set a budget '
                        'and reach your goals.',
                        textAlign: TextAlign.center,
                        style: style(16, FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: FilledButton(
                onPressed: () => _start(context),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: colors.save,
                  foregroundColor: colors.onSave,
                  textStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                child: const Text('Get started'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
