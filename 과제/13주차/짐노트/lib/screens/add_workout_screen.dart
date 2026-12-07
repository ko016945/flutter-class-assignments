import 'package:flutter/material.dart';

import '../models/workout_models.dart';
import '../state/workout_store.dart';
import '../theme/app_theme.dart';
import '../widgets/workout_common_widgets.dart';

/// Tab 2: Clean, compact form for logging a workout with optional per-set details and memo.
class AddWorkoutScreen extends StatefulWidget {
  const AddWorkoutScreen({
    super.key,
    required this.store,
    required this.onBackPressed,
    required this.onRecordSaved,
  });

  final WorkoutStore store;
  final VoidCallback onBackPressed;
  final VoidCallback onRecordSaved;

  @override
  State<AddWorkoutScreen> createState() => _AddWorkoutScreenState();
}

class _AddWorkoutScreenState extends State<AddWorkoutScreen> {
  final TextEditingController _exerciseController =
      TextEditingController(text: '바벨로우');
  final TextEditingController _memoController = TextEditingController();

  late DateTime _selectedDate;
  String _selectedBodyPart = SampleWorkoutData.bodyParts.first;
  late int _sets;
  double _weight = 60;
  int _reps = 10;
  bool _customizePerSet = false;
  bool _showMemoField = false;
  late List<WorkoutSet> _customSets;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.store.activeDate;
    _sets = widget.store.defaultSets;
    _customSets = List<WorkoutSet>.filled(
      _sets,
      WorkoutSet(weight: _weight, reps: _reps, isCompleted: true),
    );
    _exerciseController.addListener(_onExerciseNameChanged);
  }

  void _onExerciseNameChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _exerciseController.removeListener(_onExerciseNameChanged);
    _exerciseController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _updateSetCount(int nextSets) {
    final clamped = nextSets.clamp(1, 30);
    setState(() {
      _sets = clamped;
      if (_customSets.length < clamped) {
        final template = _customSets.isNotEmpty
            ? _customSets.last
            : WorkoutSet(weight: _weight, reps: _reps, isCompleted: true);
        _customSets = [
          ..._customSets,
          for (var i = _customSets.length; i < clamped; i++) template,
        ];
      } else if (_customSets.length > clamped) {
        _customSets = _customSets.sublist(0, clamped);
      }
    });
  }

  void _applyUniformValues({double? weight, int? reps}) {
    setState(() {
      if (weight != null) _weight = weight.clamp(0.0, 500.0);
      if (reps != null) _reps = reps.clamp(1, 200);
      if (!_customizePerSet) {
        _customSets = List<WorkoutSet>.filled(
          _sets,
          WorkoutSet(weight: _weight, reps: _reps, isCompleted: true),
        );
      }
    });
  }

  void _selectExercisePreset(String name) {
    final latest = widget.store.latestExerciseRecord(name);
    final preset = SampleWorkoutData.defaultPresetFor(name);
    _exerciseController.text = name;
    final targetWeight = latest?.primaryWeight ?? preset.weight;
    final targetReps = latest?.primaryReps ?? preset.reps;
    final targetSets = latest?.sets ?? widget.store.defaultSets;
    setState(() {
      _sets = targetSets.clamp(1, 30);
      _weight = targetWeight;
      _reps = targetReps;
      _customSets = List<WorkoutSet>.filled(
        _sets,
        WorkoutSet(weight: _weight, reps: _reps, isCompleted: true),
      );
    });
  }

  double get _estimatedVolume {
    if (_customizePerSet) {
      return _customSets.fold(0.0, (sum, s) => sum + s.volume);
    }
    return _weight > 0 ? _weight * _reps * _sets : 0.0;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _submitRecord() {
    final exerciseName = _exerciseController.text.trim();
    if (exerciseName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('운동 종목을 입력해 주세요.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final entries = _customizePerSet
        ? _customSets.map((s) => s.copyWith(isCompleted: true)).toList()
        : List<WorkoutSet>.filled(
            _sets,
            WorkoutSet(weight: _weight, reps: _reps, isCompleted: true),
          );

    widget.store.addRecord(
      date: _selectedDate,
      bodyPart: _selectedBodyPart,
      exerciseName: exerciseName,
      sets: entries.length,
      weight: _weight,
      reps: _reps,
      setEntries: entries,
      memo: _memoController.text.trim(),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$exerciseName ${_weight > 0 ? '${formatWeight(_weight)}kg · ' : ''}${entries.length}세트가 기록되었습니다.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    _exerciseController.clear();
    _memoController.clear();
    setState(() {
      _sets = widget.store.defaultSets;
      _customizePerSet = false;
      _showMemoField = false;
      _customSets = List<WorkoutSet>.filled(
        _sets,
        WorkoutSet(weight: _weight, reps: _reps, isCompleted: true),
      );
    });
    widget.onRecordSaved();
  }

  @override
  Widget build(BuildContext context) {
    final suggestions =
        SampleWorkoutData.exerciseSuggestions[_selectedBodyPart] ?? const [];
    final latest = widget.store.latestExerciseRecord(_exerciseController.text);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        leading: IconButton(
          onPressed: widget.onBackPressed,
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
        ),
        title: const Text(
          '운동 기록 추가',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _InputBox(
                                onTap: _pickDate,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        formatKoreanDate(_selectedDate),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: _InputBox(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedBodyPart,
                                    isExpanded: true,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                                    items: SampleWorkoutData.bodyParts
                                        .map(
                                          (part) => DropdownMenuItem(
                                            value: part,
                                            child: Text(
                                              part,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(
                                          () => _selectedBodyPart = value,
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _InputBox(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.sports_gymnastics,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _exerciseController,
                                  textInputAction: TextInputAction.done,
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding:
                                        EdgeInsets.symmetric(vertical: 12),
                                    hintText: '운동 종목 입력',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (latest != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: InkWell(
                              onTap: () => _selectExercisePreset(latest.name),
                              borderRadius: BorderRadius.circular(14),
                              child: InfoPillBadge(
                                icon: Icons.history,
                                label: '최근: ${latest.detailSummary} · 불러오기',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (suggestions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: suggestions.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final name = suggestions[index];
                          return ActionChip(
                            label: Text(name),
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.border),
                            labelStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                            onPressed: () => _selectExercisePreset(name),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _SectionBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _LabeledControl(
                                label: '무게',
                                child: WeightStepperControl(
                                  height: 44,
                                  weight: _weight,
                                  onChanged: (w) =>
                                      _applyUniformValues(weight: w),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _LabeledControl(
                                label: '반복 횟수',
                                child: SetStepperControl(
                                  height: 44,
                                  value: _reps,
                                  suffix: '회',
                                  onDecrement: () =>
                                      _applyUniformValues(reps: _reps - 1),
                                  onIncrement: () =>
                                      _applyUniformValues(reps: _reps + 1),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _LabeledControl(
                          label: '세트 수',
                          child: SetStepperControl(
                            height: 44,
                            value: _sets,
                            suffix: '세트',
                            onDecrement: () => _updateSetCount(_sets - 1),
                            onIncrement: () => _updateSetCount(_sets + 1),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _OptionToggleChip(
                              icon: Icons.tune,
                              label: '세트별 입력',
                              selected: _customizePerSet,
                              onTap: () {
                                setState(() {
                                  _customizePerSet = !_customizePerSet;
                                  if (_customizePerSet) {
                                    _customSets = List<WorkoutSet>.filled(
                                      _sets,
                                      WorkoutSet(
                                        weight: _weight,
                                        reps: _reps,
                                        isCompleted: true,
                                      ),
                                    );
                                  }
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            _OptionToggleChip(
                              icon: Icons.notes_outlined,
                              label: '메모 추가',
                              selected: _showMemoField,
                              onTap: () => setState(
                                () => _showMemoField = !_showMemoField,
                              ),
                            ),
                          ],
                        ),
                        if (_customizePerSet) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.fieldFill,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < _customSets.length; i++)
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 42,
                                          child: Text(
                                            '${i + 1}세트',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 4,
                                          child: WeightStepperControl(
                                            height: 36,
                                            weight: _customSets[i].weight,
                                            onChanged: (w) {
                                              setState(() {
                                                _customSets[i] = _customSets[i]
                                                    .copyWith(weight: w);
                                              });
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          flex: 3,
                                          child: SetStepperControl(
                                            height: 36,
                                            value: _customSets[i].reps,
                                            suffix: '회',
                                            onDecrement: () {
                                              if (_customSets[i].reps <= 1) {
                                                return;
                                              }
                                              setState(() {
                                                _customSets[i] =
                                                    _customSets[i].copyWith(
                                                  reps:
                                                      _customSets[i].reps - 1,
                                                );
                                              });
                                            },
                                            onIncrement: () {
                                              setState(() {
                                                _customSets[i] =
                                                    _customSets[i].copyWith(
                                                  reps:
                                                      _customSets[i].reps + 1,
                                                );
                                              });
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        if (_showMemoField) ...[
                          const SizedBox(height: 12),
                          _InputBox(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: TextField(
                              controller: _memoController,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 12),
                                hintText: '메모 입력 (예: 마지막 세트 드롭)',
                              ),
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
            child: ElevatedButton.icon(
              onPressed: _submitRecord,
              icon: const Icon(Icons.check, size: 20),
              label: Text(
                _estimatedVolume > 0
                    ? '기록 저장 (${formatVolume(_estimatedVolume)}kg)'
                    : '기록 저장',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionBox extends StatelessWidget {
  const _SectionBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _LabeledControl extends StatelessWidget {
  const _LabeledControl({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _OptionToggleChip extends StatelessWidget {
  const _OptionToggleChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.mintSurface : AppColors.fieldFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InputBox extends StatelessWidget {
  const _InputBox({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fieldFill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
