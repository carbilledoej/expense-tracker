import 'dart:io';

// Writes wait for each other, so two quick changes cannot mix.
Future<void> _last = Future.value();

/// Replaces the text of [file]. The new text goes to a second file first,
/// so when the app stops halfway, the old text is still complete.
Future<void> writeSafely(File file, String text) {
  final result = _last.then((_) async {
    final draft = File('${file.path}.new');
    await draft.writeAsString(text, flush: true);
    await draft.rename(file.path);
  });
  // A failed write is reported to its caller and does not stop the next one.
  _last = result.then((_) {}, onError: (_) {});
  return result;
}

/// Keeps a copy of a file that cannot be read, before it is replaced.
Future<void> keepDamaged(File file) async {
  await file.copy('${file.path}.damaged');
}
