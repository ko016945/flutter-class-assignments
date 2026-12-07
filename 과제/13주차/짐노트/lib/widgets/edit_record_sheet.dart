import 'package:flutter/material.dart';

import '../models/workout_models.dart';
import '../state/workout_store.dart';
import '../theme/app_theme.dart';
import 'workout_common_widgets.dart';

/// Opens a modal sheet to edit an existing [WorkoutRecord] cleanly.
Future<void> showEditRecordSheet(
  BuildContext context,
  WorkoutStore store,
  WorkoutRecord record,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _EditRecordSheet(store: store, record: record),
  );
}

class _EditRecordSheet extends StatefulWidget {
  const _EditRecordSheet({required this.store, required this.record});

  final WorkoutStore store;
  final WorkoutRecord record;

  @override
  State<_EditRecordSheet> createState() => _EditRecordSheetState();
}

class _EditRecordSheetState extends State<_EditRecordSheet> {
  late DateTime _date;
  late String _bodyPart;
  late List<ExerciseItem> _exercises;
  late TextEditingController _memoController;
  final TextEditingController _newNameController = TextEditingController();
  late int _newSets;

  @override
  void initState() {
    super.initState();
    _date = widget.record.date;
    _bodyPart = SampleWorkoutData.bodyParts.contains(widget.record.bodyPart)
        ? widget.record.bodyPart
        : SampleWorkoutData.bodyParts.first;
    _exercises = List<ExerciseItem>.from(widget.record.exercises);
    _memoController = TextEditingController(text: widget.record.memo);
    _newSets = widget.store.defaultSets;
  }

  @override
  void dispose() {
    _memoController.dispose();
    _newNameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  void _addExercise() {
    final name = _newNameController.text.trim();
    if (name.isEmpty) return;
    final preset = SampleWorkoutData.defaultPresetFor(name);
    setState(() {
      _exercises.add(
        ExerciseItem(
          name: name,
          sets: _newSets,
          isCompleted: true,
          setEntries: List<WorkoutSet>.filled(
            _newSets,
            WorkoutSet(
              weight: preset.weight,
              reps: preset.reps,
              isCompleted: true,
            ),
          ),
        ),
      );
      _newNameController.clear();
      _newSets = widget.store.defaultSets;
    });
  }

  Future<void> _editExerciseDetail(int index) async {
    final item = _exercises[index];
    var weight = item.primaryWeight;
    var reps = item.primaryReps;

    await showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('${item.name} 상세 수정'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '무게 (kg)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  WeightStepperControl(
                    weight: weight,
                    onChanged: (v) => setDialogState(() => weight = v),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '반복 횟수 (회)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
                    final nextEntries = item.entries
                        .map((s) => s.copyWith(weight: weight, reps: reps))
                        .toList();
                    setState(() {
                      _exercises[index] = item.copyWith(
                        setEntries: nextEntries,
                      );
                    });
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
  }

  void _save() {
    widget.store.updateRecord(
      id: widget.record.id,
      date: _date,
      bodyPart: _bodyPart,
      exercises: _exercises,
      memo: _memoController.text.trim(),
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('운동 기록을 수정했습니다.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SizedBox(
        height: 600,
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
                    '운동 기록 수정',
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
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.fieldFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              formatKoreanDate(_date),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.fieldFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _bodyPart,
                      items: SampleWorkoutData.bodyParts
                          .map(
                            (part) => DropdownMenuItem(
                              value: part,
                              child: Text(
                                part,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _bodyPart = value);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _memoController,
              decoration: InputDecoration(
                hintText: '세션 메모 (선택)',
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
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _exercises.isEmpty
                  ? const Center(
                      child: Text(
                        '모든 종목이 삭제되면 기록도 함께 삭제됩니다.',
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
                                        item.detailSummary,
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
                                icon: const Icon(
                                  Icons.tune,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(6),
                              ),
                              SizedBox(
                                width: 108,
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
                    controller: _newNameController,
                    decoration: InputDecoration(
                      hintText: '종목 추가',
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
                    value: _newSets,
                    onDecrement: () {
                      if (_newSets > 1) {
                        setState(() => _newSets--);
                      }
                    },
                    onIncrement: () => setState(() => _newSets++),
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
              onPressed: _save,
              child: const Text('수정 완료'),
            ),
          ],
        ),
      ),
    );
  }
}
