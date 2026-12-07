import 'package:flutter/material.dart';

import '../models/workout_models.dart';
import '../state/workout_store.dart';
import '../theme/app_theme.dart';
import 'workout_common_widgets.dart';

/// Opens a modal sheet for editing weekday workout routines with weight, reps, and memo.
Future<void> showRoutineManagerSheet(
  BuildContext context,
  WorkoutStore store,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _RoutineManagerSheet(store: store),
  );
}

class _RoutineManagerSheet extends StatefulWidget {
  const _RoutineManagerSheet({required this.store});

  final WorkoutStore store;

  @override
  State<_RoutineManagerSheet> createState() => _RoutineManagerSheetState();
}

class _RoutineManagerSheetState extends State<_RoutineManagerSheet> {
  late int _selectedWeekday;
  late TextEditingController _categoryController;
  final TextEditingController _newExerciseController = TextEditingController();
  late int _newExerciseSets;
  double _newExerciseWeight = 40;
  int _newExerciseReps = 10;
  late List<ExerciseItem> _exercises;

  @override
  void initState() {
    super.initState();
    _selectedWeekday = widget.store.activeWeekday;
    _newExerciseSets = widget.store.defaultSets;
    _categoryController = TextEditingController();
    _loadWeekday(_selectedWeekday);
  }

  void _loadWeekday(int weekday) {
    final routine = widget.store.allRoutines.firstWhere(
      (r) => r.weekday == weekday,
      orElse: () => WorkoutRoutine(
        weekday: weekday,
        categoryLabel: '자유 운동',
        exercises: const [],
      ),
    );
    _selectedWeekday = weekday;
    _categoryController.text = routine.categoryLabel;
    _exercises = List<ExerciseItem>.from(routine.exercises);
  }

  @override
  void dispose() {
    _categoryController.dispose();
    _newExerciseController.dispose();
    super.dispose();
  }

  void _addExercise() {
    final name = _newExerciseController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('추가할 운동 종목 이름을 입력해 주세요.'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    final preset = SampleWorkoutData.defaultPresetFor(name);
    final weight = _newExerciseWeight == 40 ? preset.weight : _newExerciseWeight;
    final reps = _newExerciseReps == 10 ? preset.reps : _newExerciseReps;

    setState(() {
      _exercises.add(
        ExerciseItem(
          name: name,
          sets: _newExerciseSets,
          restSeconds: preset.restSeconds,
          setEntries: List<WorkoutSet>.filled(
            _newExerciseSets,
            WorkoutSet(weight: weight, reps: reps),
          ),
        ),
      );
      _newExerciseController.clear();
      _newExerciseSets = widget.store.defaultSets;
      _newExerciseWeight = 40;
      _newExerciseReps = 10;
    });
  }

  void _updateAllSetsForExercise(
    int index, {
    double? weight,
    int? reps,
    int? restSeconds,
    String? memo,
  }) {
    final current = _exercises[index];
    final nextEntries = current.entries
        .map(
          (s) => s.copyWith(
            weight: weight ?? s.weight,
            reps: reps ?? s.reps,
          ),
        )
        .toList();
    setState(() {
      _exercises[index] = current.copyWith(
        setEntries: nextEntries,
        restSeconds: restSeconds,
        memo: memo,
      );
    });
  }

  Future<void> _editExerciseDetail(int index) async {
    final item = _exercises[index];
    double weight = item.primaryWeight;
    int reps = item.primaryReps;
    int rest = item.restSeconds;
    final memoController = TextEditingController(text: item.memo);

    await showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('${item.name} 상세 설정'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '목표 중량 (kg)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    WeightStepperControl(
                      weight: weight,
                      onChanged: (v) => setDialogState(() => weight = v),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '목표 횟수 (회)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SetStepperControl(
                      height: 42,
                      value: reps,
                      suffix: '회',
                      onDecrement: () {
                        if (reps > 1) setDialogState(() => reps--);
                      },
                      onIncrement: () {
                        if (reps < 200) setDialogState(() => reps++);
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '휴식 시간 (초)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final sec in [60, 75, 90, 120, 150])
                          ChoiceChip(
                            label: Text('$sec초'),
                            selected: rest == sec,
                            showCheckmark: false,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: rest == sec
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                            onSelected: (_) =>
                                setDialogState(() => rest = sec),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: memoController,
                      decoration: const InputDecoration(
                        labelText: '운동 메모 (선택)',
                        hintText: '예: 견갑 고정, 드롭세트',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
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
                    _updateAllSetsForExercise(
                      index,
                      weight: weight,
                      reps: reps,
                      restSeconds: rest,
                      memo: memoController.text.trim(),
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('적용'),
                ),
              ],
            );
          },
        );
      },
    );
    memoController.dispose();
  }

  void _saveRoutine() {
    widget.store.updateRoutine(
      weekday: _selectedWeekday,
      categoryLabel: _categoryController.text,
      exercises: _exercises,
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${weekdayLabel(_selectedWeekday)} 루틴이 저장되었습니다.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const shortDays = ['월', '화', '수', '목', '금', '토', '일'];
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SizedBox(
        height: 640,
        child: Column(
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
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '루틴 관리',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var day = 1; day <= 7; day++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        label: Text(shortDays[day - 1]),
                        selected: _selectedWeekday == day,
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.fieldFill,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _selectedWeekday == day
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                        side: const BorderSide(color: AppColors.border),
                        padding: EdgeInsets.zero,
                        onSelected: (_) => setState(() => _loadWeekday(day)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _categoryController,
              decoration: InputDecoration(
                labelText: '${weekdayLabel(_selectedWeekday)} 루틴 부위/제목',
                filled: true,
                fillColor: AppColors.fieldFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _exercises.isEmpty
                  ? const Center(
                      child: Text(
                        '등록된 운동이 없습니다. 아래에서 종목을 추가해 보세요.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _exercises.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = _exercises[index];
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.fieldFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => _editExerciseDetail(index),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.primaryWeight > 0 ? '${formatWeight(item.primaryWeight)}kg' : '맨몸'} · ${item.primaryReps}회 · 휴식 ${item.restSeconds}초',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => _editExerciseDetail(index),
                                tooltip: '무게/횟수 상세 설정',
                                icon: const Icon(
                                  Icons.tune,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(6),
                              ),
                              SizedBox(
                                width: 112,
                                child: SetStepperControl(
                                  height: 36,
                                  value: item.sets,
                                  onDecrement: () {
                                    if (item.sets <= 1) return;
                                    setState(() {
                                      _exercises[index] = item.copyWith(
                                        sets: item.sets - 1,
                                      );
                                    });
                                  },
                                  onIncrement: () {
                                    setState(() {
                                      _exercises[index] = item.copyWith(
                                        sets: item.sets + 1,
                                      );
                                    });
                                  },
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    setState(() => _exercises.removeAt(index)),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newExerciseController,
                    decoration: InputDecoration(
                      hintText: '새 운동 종목 입력',
                      filled: true,
                      fillColor: AppColors.fieldFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 112,
                  child: SetStepperControl(
                    height: 44,
                    value: _newExerciseSets,
                    onDecrement: () {
                      if (_newExerciseSets > 1) {
                        setState(() => _newExerciseSets--);
                      }
                    },
                    onIncrement: () => setState(() => _newExerciseSets++),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: _addExercise,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.mintSurface,
                    foregroundColor: AppColors.primary,
                  ),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _saveRoutine,
              child: const Text('루틴 저장'),
            ),
          ],
        ),
      ),
    );
  }
}
