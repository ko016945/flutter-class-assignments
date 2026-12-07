import 'dart:async';

import 'package:flutter/material.dart';

import '../models/workout_models.dart';
import '../state/workout_store.dart';
import '../theme/app_theme.dart';
import '../widgets/routine_manager_sheet.dart';
import '../widgets/workout_common_widgets.dart';
import '../widgets/workout_dialogs.dart';

/// Tab 1: Clean daily workout screen with quick weekday strip, expandable per-set tracking, and rest timer.
class TodayWorkoutScreen extends StatefulWidget {
  const TodayWorkoutScreen({
    super.key,
    required this.store,
    this.onNavigateToHistory,
  });

  final WorkoutStore store;
  final VoidCallback? onNavigateToHistory;

  @override
  State<TodayWorkoutScreen> createState() => _TodayWorkoutScreenState();
}

class _TodayWorkoutScreenState extends State<TodayWorkoutScreen> {
  int? _expandedIndex;

  Timer? _sessionTimer;
  bool _isSessionRunning = false;
  int _sessionSeconds = 0;

  Timer? _restTimer;
  bool _showRestBar = false;
  bool _isRestPaused = false;
  int _restRemaining = 0;
  int _restTotal = 90;
  String _restExerciseName = '';

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }

  void _toggleSessionTimer() {
    if (_isSessionRunning) {
      _sessionTimer?.cancel();
      setState(() => _isSessionRunning = false);
      return;
    }

    _sessionTimer?.cancel();
    setState(() => _isSessionRunning = true);
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _sessionSeconds++);
    });
  }

  void _startRestTimer(int seconds, String exerciseName) {
    final target = seconds.clamp(15, 600);
    _restTimer?.cancel();
    setState(() {
      _showRestBar = true;
      _isRestPaused = false;
      _restRemaining = target;
      _restTotal = target;
      _restExerciseName = exerciseName;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isRestPaused) return;
      if (_restRemaining <= 1) {
        _restTimer?.cancel();
        setState(() {
          _restRemaining = 0;
          _showRestBar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('휴식 종료! 다음 세트를 진행하세요.'),
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        setState(() => _restRemaining--);
      }
    });
  }

  void _adjustRestTimer(int deltaSeconds) {
    setState(() {
      _restRemaining = (_restRemaining + deltaSeconds).clamp(5, 600);
      if (_restRemaining > _restTotal) {
        _restTotal = _restRemaining;
      }
    });
  }

  void _dismissRestTimer() {
    _restTimer?.cancel();
    setState(() {
      _showRestBar = false;
      _isRestPaused = false;
      _restRemaining = 0;
    });
  }

  Future<void> _showLoadRoutineSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: false,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${widget.store.activeRoutine.dayLabel}에 불러올 루틴 선택',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              for (final routine in widget.store.allRoutines)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  leading: const Icon(
                    Icons.fitness_center,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    '${routine.dayLabel} · ${routine.categoryLabel}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    routine.exercises.isEmpty
                        ? '등록된 종목 없음'
                        : '${routine.exercises.map((e) => e.name).join(', ')} (${routine.totalSets}세트)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  onTap: () async {
                    final current = widget.store.activeRoutine;
                    if (current.exercises.isNotEmpty) {
                      final completed = current.completedSets;
                      final confirmed = await showConfirmDialog(
                        context: sheetContext,
                        title: '루틴 바꾸기',
                        message:
                            '${current.dayLabel} 루틴(${current.categoryLabel})을 '
                            '${routine.dayLabel} 루틴(${routine.categoryLabel})으로 바꿀까요?'
                            '${completed > 0 ? '\n체크한 $completed세트의 진행 상황도 사라집니다.' : ''}',
                        confirmLabel: '바꾸기',
                      );
                      if (!confirmed || !sheetContext.mounted) return;
                    }
                    widget.store.loadRoutineIntoActiveDay(routine.weekday);
                    setState(() => _expandedIndex = null);
                    Navigator.of(sheetContext).pop();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${routine.dayLabel} 루틴(${routine.categoryLabel})을 불러왔습니다.',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editExerciseMetaDialog(
    BuildContext context,
    int exerciseIndex,
    ExerciseItem exercise,
  ) async {
    final memoController = TextEditingController(text: exercise.memo);
    var restSeconds = exercise.restSeconds;

    await showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('${exercise.name} 설정'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: memoController,
                    decoration: const InputDecoration(
                      labelText: '운동 메모',
                      hintText: '예: 마지막 세트 드롭',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '휴식 타이머',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final sec in [60, 75, 90, 120, 150])
                        ChoiceChip(
                          label: Text('$sec초'),
                          selected: restSeconds == sec,
                          showCheckmark: false,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            color: restSeconds == sec
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                          onSelected: (_) =>
                              setDialogState(() => restSeconds = sec),
                        ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('취소'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  onPressed: () {
                    widget.store.updateTodayExerciseMeta(
                      exerciseIndex,
                      memo: memoController.text.trim(),
                      restSeconds: restSeconds,
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('저장'),
                ),
              ],
            );
          },
        );
      },
    );
    memoController.dispose();
  }

  void _saveRoutineToHistory(BuildContext context, WorkoutRoutine routine) {
    if (widget.store.isRoutineSavedOnActiveDate) return;
    if (routine.exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('저장할 운동 종목이 없습니다.')),
      );
      return;
    }

    if (routine.completedSets == 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              '아직 완료한 세트가 없습니다.\n세트를 마칠 때마다 체크 버튼을 누른 뒤 저장해 주세요.',
            ),
            duration: Duration(seconds: 3),
          ),
        );
      return;
    }

    final durationMins = _sessionSeconds > 0
        ? (_sessionSeconds / 60).ceil().clamp(1, 300)
        : 0;

    final saved = widget.store.saveActiveRoutineAsRecord(
      durationMinutes: durationMins,
    );
    if (!saved) return;

    if (_isSessionRunning) {
      _sessionTimer?.cancel();
      setState(() {
        _isSessionRunning = false;
        _sessionSeconds = 0;
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('완료한 ${routine.completedSets}세트를 기록에 저장했습니다.'),
        // SnackBars with an action persist by default; close this one on its own.
        persist: false,
        duration: const Duration(seconds: 4),
        action: widget.onNavigateToHistory == null
            ? null
            : SnackBarAction(
                label: '기록 보기',
                onPressed: widget.onNavigateToHistory!,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final routine = store.activeRoutine;
        final completedSets = routine.completedSets;
        final totalSets = routine.totalSets;
        final recordedWeekdays = store.activeWeekWorkoutWeekdays;
        final isToday = store.isActiveDateToday;
        final streakDays = store.currentStreakDays;
        final hasRecordOnDay = store.hasRecordOnActiveDate;
        final isRoutineSaved = store.isRoutineSavedOnActiveDate;

        return DarkHeaderPage(
          title: '오늘의 운동',
          leadingIcon: Icons.calendar_today_outlined,
          leadingTooltip: '날짜 및 요일 선택',
          onLeadingPressed: () => showWeekdayPickerSheet(context, store),
          onSettingsPressed: () => showSettingsSheet(context, store),
          body: Stack(
            children: [
              ListView(
                padding: EdgeInsets.fromLTRB(
                  18,
                  14,
                  18,
                  _showRestBar ? 104 : 24,
                ),
                children: [
                  _WeekdayStrip(
                    activeDate: store.activeDate,
                    todayDate: store.todayDate,
                    recordedWeekdays: recordedWeekdays,
                    onSelectWeekday: (day) {
                      final diff = day - store.activeDate.weekday;
                      store.setActiveDate(
                        store.activeDate.add(Duration(days: diff)),
                      );
                      setState(() => _expandedIndex = null);
                    },
                  ),
                  const SizedBox(height: 12),
                  _TodayHeroCard(
                    activeDate: store.activeDate,
                    isToday: isToday,
                    dayLabel: routine.dayLabel,
                    completedSets: completedSets,
                    totalSets: totalSets,
                    totalVolume: routine.totalVolume,
                    weeklyDoneDays: recordedWeekdays.length,
                    weeklyGoalDays: store.weeklyGoalDays,
                    streakDays: streakDays,
                    hasRecordOnDay: hasRecordOnDay,
                    isSessionRunning: _isSessionRunning,
                    sessionSeconds: _sessionSeconds,
                    onToggleSession: _toggleSessionTimer,
                    onResetToToday: isToday
                        ? null
                        : () {
                            store.resetToToday();
                            setState(() => _expandedIndex = null);
                          },
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${routine.dayLabel} 운동 루틴',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      _LoadRoutineChip(
                        onTap: () => _showLoadRoutineSheet(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (routine.exercises.isNotEmpty)
                    _RoutineProgressCard(
                      completedSets: completedSets,
                      totalSets: totalSets,
                      hasRecordOnDay: hasRecordOnDay,
                    ),
                  const SizedBox(height: 10),
                  WorkoutSectionCard(
                    headerIcon: Icons.fitness_center,
                    headerTitle: routine.categoryLabel,
                    trailing: routine.exercises.isEmpty || completedSets == 0
                        ? null
                        : TextButton(
                            onPressed: store.resetTodayCompletions,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              minimumSize: const Size(40, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              '초기화',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                    child: routine.exercises.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                const Text(
                                  '등록된 운동이 없습니다.\n루틴을 추가하거나 다른 요일 루틴을 불러오세요.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: () =>
                                          showRoutineManagerSheet(context, store),
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('첫 운동 루틴 추가하기'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => _showLoadRoutineSheet(context),
                                      icon: const Icon(Icons.sync, size: 16),
                                      label: const Text('다른 요일 루틴'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0;
                                  i < routine.exercises.length;
                                  i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: AppColors.border,
                                  ),
                                _ExpandableExerciseCard(
                                  exercise: routine.exercises[i],
                                  isExpanded: _expandedIndex == i,
                                  onToggleExpand: () {
                                    setState(() {
                                      _expandedIndex =
                                          _expandedIndex == i ? null : i;
                                    });
                                  },
                                  onToggleAllSets: () {
                                    final willComplete =
                                        !routine.exercises[i].isCompleted;
                                    store.toggleTodayExerciseCompletion(i);
                                    if (willComplete) {
                                      if (!_isSessionRunning) {
                                        _toggleSessionTimer();
                                      }
                                      _startRestTimer(
                                        routine.exercises[i].restSeconds,
                                        routine.exercises[i].name,
                                      );
                                    }
                                  },
                                  onToggleSet: (setIdx) {
                                    final wasCompleted = routine
                                        .exercises[i].entries[setIdx].isCompleted;
                                    store.toggleTodaySetCompletion(i, setIdx);
                                    if (!wasCompleted) {
                                      if (!_isSessionRunning) {
                                        _toggleSessionTimer();
                                      }
                                      _startRestTimer(
                                        routine.exercises[i].restSeconds,
                                        routine.exercises[i].name,
                                      );
                                    }
                                  },
                                  onUpdateSet: (setIdx, {weight, reps}) {
                                    store.updateTodaySetEntry(
                                      i,
                                      setIdx,
                                      weight: weight,
                                      reps: reps,
                                    );
                                  },
                                  onAddSet: () =>
                                      store.addSetToTodayExercise(i),
                                  onRemoveLastSet:
                                      routine.exercises[i].entries.length > 1
                                          ? () =>
                                              store.removeSetFromTodayExercise(
                                                i,
                                                routine.exercises[i].entries
                                                        .length -
                                                    1,
                                              )
                                          : null,
                                  onEditMeta: () => _editExerciseMetaDialog(
                                    context,
                                    i,
                                    routine.exercises[i],
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  if (routine.exercises.isNotEmpty) ...[
                    ElevatedButton.icon(
                      onPressed: isRoutineSaved
                          ? null
                          : () => _saveRoutineToHistory(context, routine),
                      icon: Icon(
                        isRoutineSaved ? Icons.check_circle : Icons.task_alt,
                        size: 20,
                      ),
                      label: Text(
                        isRoutineSaved
                            ? '오늘 운동 기록 저장 완료'
                            : completedSets == 0
                                ? '기록 저장'
                                : completedSets >= totalSets
                                    ? '오늘 운동 완료! 기록 저장하기'
                                    : '완료한 $completedSets세트 기록 저장',
                      ),
                    ),
                    if (isRoutineSaved || completedSets == 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        isRoutineSaved
                            ? '저장한 기록은 기록 목록 탭에서 수정할 수 있어요.'
                            : '체크한 세트만 기록에 저장돼요.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => showRoutineManagerSheet(context, store),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.tune, size: 19),
                      label: const Text(
                        '루틴 관리',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ] else
                    ElevatedButton.icon(
                      onPressed: () => showRoutineManagerSheet(context, store),
                      icon: const Icon(Icons.tune, size: 20),
                      label: const Text('루틴 관리'),
                    ),
                ],
              ),
              if (_showRestBar)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: _RestTimerBanner(
                    exerciseName: _restExerciseName,
                    remainingSeconds: _restRemaining,
                    totalSeconds: _restTotal,
                    isPaused: _isRestPaused,
                    onTogglePause: () =>
                        setState(() => _isRestPaused = !_isRestPaused),
                    onMinus15: () => _adjustRestTimer(-15),
                    onPlus15: () => _adjustRestTimer(15),
                    onDismiss: _dismissRestTimer,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RoutineProgressCard extends StatelessWidget {
  const _RoutineProgressCard({
    required this.completedSets,
    required this.totalSets,
    required this.hasRecordOnDay,
  });

  final int completedSets;
  final int totalSets;
  final bool hasRecordOnDay;

  @override
  Widget build(BuildContext context) {
    final progress = totalSets == 0 ? 0.0 : completedSets / totalSets;
    final isComplete = completedSets >= totalSets && totalSets > 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isComplete ? Icons.check_circle : Icons.flag_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  hasRecordOnDay
                      ? '오늘 운동을 기록했어요'
                      : totalSets == 0
                          ? '오늘의 운동을 시작해 보세요'
                          : '오늘 $totalSets세트 중 $completedSets세트 완료',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: AppColors.mintSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekdayStrip extends StatelessWidget {
  const _WeekdayStrip({
    required this.activeDate,
    required this.todayDate,
    required this.recordedWeekdays,
    required this.onSelectWeekday,
  });

  final DateTime activeDate;
  final DateTime todayDate;
  final Set<int> recordedWeekdays;
  final ValueChanged<int> onSelectWeekday;

  @override
  Widget build(BuildContext context) {
    const labels = ['월', '화', '수', '목', '금', '토', '일'];
    final monday = activeDate.subtract(Duration(days: activeDate.weekday - 1));

    return Row(
      children: [
        for (var day = 1; day <= 7; day++)
          Expanded(
            child: Builder(
              builder: (context) {
                final cellDate = monday.add(Duration(days: day - 1));
                final isSelected = day == activeDate.weekday;
                final isToday = cellDate.year == todayDate.year &&
                    cellDate.month == todayDate.month &&
                    cellDate.day == todayDate.day;
                final isRecorded = recordedWeekdays.contains(day);

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: GestureDetector(
                    onTap: () => onSelectWeekday(day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : (isToday
                                ? AppColors.mintSoft
                                : AppColors.surface),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected || isToday
                              ? AppColors.primary
                              : AppColors.border,
                          width: isToday && !isSelected ? 1.4 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            labels[day - 1],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : (isToday
                                      ? AppColors.primary
                                      : AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${cellDate.day}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isRecorded
                                  ? (isSelected
                                      ? Colors.white
                                      : AppColors.primary)
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _TodayHeroCard extends StatelessWidget {
  const _TodayHeroCard({
    required this.activeDate,
    required this.isToday,
    required this.dayLabel,
    required this.completedSets,
    required this.totalSets,
    required this.totalVolume,
    required this.weeklyDoneDays,
    required this.weeklyGoalDays,
    required this.streakDays,
    required this.hasRecordOnDay,
    required this.isSessionRunning,
    required this.sessionSeconds,
    required this.onToggleSession,
    this.onResetToToday,
  });

  final DateTime activeDate;
  final bool isToday;
  final String dayLabel;
  final int completedSets;
  final int totalSets;
  final double totalVolume;
  final int weeklyDoneDays;
  final int weeklyGoalDays;
  final int streakDays;
  final bool hasRecordOnDay;
  final bool isSessionRunning;
  final int sessionSeconds;
  final VoidCallback onToggleSession;
  final VoidCallback? onResetToToday;

  @override
  Widget build(BuildContext context) {
    final progress = totalSets == 0 ? 0.0 : completedSets / totalSets;
    final volumeText =
        totalVolume > 0 ? ' · 예상 ${formatVolume(totalVolume)}kg' : '';
    final goalReached = weeklyDoneDays >= weeklyGoalDays;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, AppColors.mintSoft],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            formatKoreanDate(activeDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (isToday)
                          const InfoPillBadge(label: '오늘')
                        else if (onResetToToday != null)
                          InkWell(
                            onTap: onResetToToday,
                            borderRadius: BorderRadius.circular(14),
                            child: const InfoPillBadge(
                              icon: Icons.today,
                              label: '오늘로',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dayLabel,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onToggleSession,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isSessionRunning
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSessionRunning
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSessionRunning
                            ? Icons.pause_circle_outline
                            : Icons.play_arrow_rounded,
                        size: 18,
                        color: isSessionRunning
                            ? Colors.white
                            : AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isSessionRunning || sessionSeconds > 0
                            ? formatDurationMMSS(sessionSeconds)
                            : '운동 시작',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isSessionRunning
                              ? Colors.white
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              InfoPillBadge(
                icon: goalReached ? Icons.verified : Icons.flag_outlined,
                label: goalReached
                    ? '주간 목표 달성 ($weeklyDoneDays/$weeklyGoalDays일)'
                    : '주간 목표 $weeklyDoneDays/$weeklyGoalDays일',
                backgroundColor:
                    goalReached ? AppColors.primary : AppColors.surface,
                foregroundColor:
                    goalReached ? Colors.white : AppColors.primary,
              ),
              if (streakDays > 0)
                InfoPillBadge(
                  icon: Icons.local_fire_department_outlined,
                  label: '연속 $streakDays일',
                  backgroundColor: AppColors.surface,
                ),
              if (hasRecordOnDay)
                const InfoPillBadge(
                  icon: Icons.check_circle_outline,
                  label: '기록 저장됨',
                  backgroundColor: AppColors.mintSurface,
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: progress,
              backgroundColor: AppColors.segmentedBg,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            completedSets > 0
                ? '$completedSets / $totalSets 세트 완료$volumeText'
                : '총 $totalSets세트$volumeText · 종목을 눌러 세트를 체크하세요',
            style: TextStyle(
              fontSize: 12,
              fontWeight: completedSets > 0 ? FontWeight.w600 : FontWeight.w500,
              color: completedSets > 0
                  ? AppColors.primary
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableExerciseCard extends StatelessWidget {
  const _ExpandableExerciseCard({
    required this.exercise,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onToggleAllSets,
    required this.onToggleSet,
    required this.onUpdateSet,
    required this.onAddSet,
    required this.onEditMeta,
    this.onRemoveLastSet,
  });

  final ExerciseItem exercise;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onToggleAllSets;
  final ValueChanged<int> onToggleSet;
  final void Function(int setIndex, {double? weight, int? reps}) onUpdateSet;
  final VoidCallback onAddSet;
  final VoidCallback onEditMeta;
  final VoidCallback? onRemoveLastSet;

  @override
  Widget build(BuildContext context) {
    final completed = exercise.isCompleted;
    final entries = exercise.entries;

    return Column(
      children: [
        InkWell(
          onTap: onToggleExpand,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                InkWell(
                  onTap: onToggleAllSets,
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      completed
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 23,
                      color: completed
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: completed
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          decoration:
                              completed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        exercise.memo.isEmpty
                            ? exercise.detailSummary
                            : '${exercise.detailSummary} · ${exercise.memo}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${exercise.completedSets}/${exercise.sets}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: exercise.completedSets > 0
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          Container(
            color: AppColors.fieldFill,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Column(
              children: [
                for (var s = 0; s < entries.length; s++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 38,
                          child: Text(
                            '${s + 1}세트',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: entries[s].isCompleted
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: _CompactSetAdjuster(
                            label: entries[s].weight <= 0
                                ? '맨몸'
                                : '${formatWeight(entries[s].weight)}kg',
                            onMinus: () => onUpdateSet(
                              s,
                              weight: (entries[s].weight - 2.5).clamp(0, 500),
                            ),
                            onPlus: () => onUpdateSet(
                              s,
                              weight: (entries[s].weight + 2.5).clamp(0, 500),
                            ),
                            onTapLabel: () async {
                              final entered = await showNumericInputDialog(
                                context: context,
                                title: '${exercise.name} ${s + 1}세트 무게',
                                initialValue: entries[s].weight,
                                unit: 'kg',
                                min: 0,
                                max: 500,
                                allowDecimal: true,
                                presets: const [0, 20, 40, 60, 80, 100],
                              );
                              if (entered != null) {
                                onUpdateSet(s, weight: entered);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          flex: 3,
                          child: _CompactSetAdjuster(
                            label: '${entries[s].reps}회',
                            onMinus: () => onUpdateSet(
                              s,
                              reps: (entries[s].reps - 1).clamp(1, 200),
                            ),
                            onPlus: () => onUpdateSet(
                              s,
                              reps: (entries[s].reps + 1).clamp(1, 200),
                            ),
                            onTapLabel: () async {
                              final entered = await showNumericInputDialog(
                                context: context,
                                title: '${exercise.name} ${s + 1}세트 횟수',
                                initialValue: entries[s].reps.toDouble(),
                                unit: '회',
                                min: 1,
                                max: 200,
                                presets: const [5, 8, 10, 12, 15, 20],
                              );
                              if (entered != null) {
                                onUpdateSet(s, reps: entered.round());
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => onToggleSet(s),
                          borderRadius: BorderRadius.circular(10),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: entries[s].isCompleted
                                  ? AppColors.primary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: entries[s].isCompleted
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: Icon(
                              Icons.check,
                              size: 19,
                              color: entries[s].isCompleted
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: onAddSet,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.add, size: 15),
                      label: const Text(
                        '세트 추가',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (onRemoveLastSet != null)
                      TextButton.icon(
                        onPressed: onRemoveLastSet,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.remove, size: 15),
                        label: const Text(
                          '세트 삭제',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onEditMeta,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.timer_outlined, size: 15),
                          label: Text(
                            '메모 · 휴식 ${exercise.restSeconds}초',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CompactSetAdjuster extends StatelessWidget {
  const _CompactSetAdjuster({
    required this.label,
    required this.onMinus,
    required this.onPlus,
    this.onTapLabel,
  });

  final String label;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback? onTapLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onMinus,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(10),
            ),
            child: const SizedBox(
              width: 30,
              height: 38,
              child: Icon(Icons.remove, size: 15, color: AppColors.primary),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onTapLabel,
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          InkWell(
            onTap: onPlus,
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(10),
            ),
            child: const SizedBox(
              width: 30,
              height: 38,
              child: Icon(Icons.add, size: 15, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _RestTimerBanner extends StatelessWidget {
  const _RestTimerBanner({
    required this.exerciseName,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.isPaused,
    required this.onTogglePause,
    required this.onMinus15,
    required this.onPlus15,
    required this.onDismiss,
  });

  final String exerciseName;
  final int remainingSeconds;
  final int totalSeconds;
  final bool isPaused;
  final VoidCallback onTogglePause;
  final VoidCallback onMinus15;
  final VoidCallback onPlus15;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final progress = totalSeconds == 0 ? 0.0 : remainingSeconds / totalSeconds;

    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(18),
      color: AppColors.primaryDark,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.timer, color: AppColors.mintSurface, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '휴식 중 · $exerciseName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.mintSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        formatDurationMMSS(remainingSeconds),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                _TimerChipButton(label: '-15s', onTap: onMinus15),
                const SizedBox(width: 4),
                _TimerChipButton(label: '+15s', onTap: onPlus15),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onTogglePause,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                  icon: Icon(
                    isPaused ? Icons.play_arrow : Icons.pause,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                IconButton(
                  onPressed: onDismiss,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                  icon: const Icon(
                    Icons.close,
                    color: AppColors.mintSurface,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 4,
                value: progress.clamp(0.0, 1.0),
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.mintSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerChipButton extends StatelessWidget {
  const _TimerChipButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white12,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _LoadRoutineChip extends StatelessWidget {
  const _LoadRoutineChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.mintSurface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sync, size: 16, color: AppColors.primary),
              SizedBox(width: 4),
              Text(
                '루틴 불러오기',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
