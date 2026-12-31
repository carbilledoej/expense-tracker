import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// The other side is in MainActivity.kt. The widget itself is in
// ExpenseWidget.kt, which reads the database and the budget file.
const _channel = MethodChannel('alkansaya/widget');

/// Shows the latest total and budget on the home screen widget.
Future<void> refreshHomeWidget() async {
  try {
    await _channel.invokeMethod<void>('refresh');
  } catch (error) {
    debugPrint('Widget update error: $error');
  }
}

/// Calls [onAdd] when the user taps + on the widget, also when that tap
/// started the app.
void listenToHomeWidget(VoidCallback onAdd) {
  Future<void> check() async {
    try {
      if (await _channel.invokeMethod<bool>('takeAdd') ?? false) onAdd();
    } catch (error) {
      debugPrint('Widget error: $error');
    }
  }

  _channel.setMethodCallHandler((_) => check());
  check();
}
