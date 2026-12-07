import 'package:flutter/material.dart';

import '../state/workout_store.dart';
import '../theme/app_theme.dart';
import 'add_workout_screen.dart';
import 'today_workout_screen.dart';
import 'workout_history_screen.dart';

/// Root navigation shell hosting the three primary workout tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.store});

  final WorkoutStore store;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          TodayWorkoutScreen(
            store: widget.store,
            onNavigateToHistory: () => setState(() => _currentIndex = 2),
          ),
          AddWorkoutScreen(
            store: widget.store,
            onBackPressed: () => setState(() => _currentIndex = 0),
            onRecordSaved: () => setState(() => _currentIndex = 2),
          ),
          WorkoutHistoryScreen(
            store: widget.store,
            onNavigateToAdd: () => setState(() => _currentIndex = 1),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.fitness_center_outlined),
              activeIcon: Icon(Icons.fitness_center),
              label: '오늘의 운동',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.add_circle_outline),
              activeIcon: Icon(Icons.add_circle),
              label: '운동 기록',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined),
              activeIcon: Icon(Icons.event_note),
              label: '기록 목록',
            ),
          ],
        ),
      ),
    );
  }
}
