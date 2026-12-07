import 'package:flutter/material.dart';

import 'screens/main_shell.dart';
import 'state/workout_store.dart';
import 'theme/app_theme.dart';
import 'widgets/iphone_preview_frame.dart';

void main() {
  final store = WorkoutStore(enablePersistence: true)..initialize();
  runApp(HealthFlutterApp(store: store));
}

/// Root widget for the workout tracking application.
class HealthFlutterApp extends StatefulWidget {
  const HealthFlutterApp({super.key, this.store});

  final WorkoutStore? store;

  @override
  State<HealthFlutterApp> createState() => _HealthFlutterAppState();
}

class _HealthFlutterAppState extends State<HealthFlutterApp> {
  late final WorkoutStore _ownedStore;

  WorkoutStore get _store => widget.store ?? _ownedStore;

  @override
  void initState() {
    super.initState();
    _ownedStore = WorkoutStore();
  }

  @override
  void dispose() {
    if (widget.store == null) {
      _ownedStore.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '오늘의 운동',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return IPhone17ProFrame(child: child);
      },
      home: MainShell(store: _store),
    );
  }
}
