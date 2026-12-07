import 'dart:io';

File? _resolveStorageFile() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return null;
  }

  final String? baseDir;
  if (Platform.isWindows) {
    baseDir = Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['APPDATA'];
  } else if (Platform.isMacOS || Platform.isLinux) {
    baseDir = Platform.environment['HOME'];
  } else {
    baseDir = null;
  }

  if (baseDir == null || baseDir.isEmpty) {
    return null;
  }

  final separator = Platform.pathSeparator;
  final folder = Platform.isWindows
      ? '$baseDir${separator}health_flutter'
      : '$baseDir$separator.health_flutter';
  return File('$folder${separator}workout_data.json');
}

Future<String?> readWorkoutJson() async {
  try {
    final file = _resolveStorageFile();
    if (file == null || !await file.exists()) return null;
    return await file.readAsString();
  } catch (_) {
    return null;
  }
}

Future<void> writeWorkoutJson(String json) async {
  try {
    final file = _resolveStorageFile();
    if (file == null) return;
    await file.parent.create(recursive: true);
    await file.writeAsString(json);
  } catch (_) {
    // Ignore filesystem errors gracefully.
  }
}
