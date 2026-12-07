import 'package:flutter/material.dart';

import '../models/workout_models.dart';
import '../state/workout_store.dart';
import '../theme/app_theme.dart';
import '../widgets/edit_record_sheet.dart';
import '../widgets/workout_common_widgets.dart';
import '../widgets/workout_dialogs.dart';

enum _HistoryViewMode { byDate, calendar, all }

/// Tab 3: Clean workout log history with date-grouped, monthly calendar, and searchable all-records views.
class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({
    super.key,
    required this.store,
    required this.onNavigateToAdd,
  });

  final WorkoutStore store;
  final VoidCallback onNavigateToAdd;

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  _HistoryViewMode _viewMode = _HistoryViewMode.byDate;
  String _selectedBodyFilter = '전체';
  bool _sortByVolume = false;
  final TextEditingController _searchController = TextEditingController();
  late DateTime _focusedMonth;
  late DateTime _selectedCalendarDate;

  @override
  void initState() {
    super.initState();
    final active = widget.store.activeDate;
    _focusedMonth = DateTime(active.year, active.month, 1);
    _selectedCalendarDate = DateTime(active.year, active.month, active.day);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteRecord(
    BuildContext context,
    WorkoutRecord record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('기록 삭제'),
          content: Text(
            '${record.dateLabel} (${record.bodyPart}) 기록을 삭제할까요?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('취소'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      widget.store.deleteRecord(record.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${record.dateLabel} 기록을 삭제했습니다.'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final records = widget.store.records;
        final query = _searchController.text.trim();
        final personalRecords = widget.store.personalRecords;

        return DarkHeaderPage(
          title: '운동 기록',
          leadingIcon: Icons.bar_chart_rounded,
          onLeadingPressed: () => showStatsSheet(context, widget.store),
          onSettingsPressed: () => showSettingsSheet(context, widget.store),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: _HistorySegmentedControl(
                  mode: _viewMode,
                  onChanged: (mode) => setState(() => _viewMode = mode),
                ),
              ),
              Expanded(
                child: records.isEmpty && _viewMode != _HistoryViewMode.calendar
                    ? _EmptyHistoryState(onAddPressed: widget.onNavigateToAdd)
                    : switch (_viewMode) {
                        _HistoryViewMode.byDate => _DateGroupedList(
                            records: records,
                            onEdit: (record) => showEditRecordSheet(
                              context,
                              widget.store,
                              record,
                            ),
                            onDelete: (record) =>
                                _confirmDeleteRecord(context, record),
                          ),
                        _HistoryViewMode.calendar => _MonthlyCalendarView(
                            store: widget.store,
                            focusedMonth: _focusedMonth,
                            selectedDate: _selectedCalendarDate,
                            onChangeMonth: (month) =>
                                setState(() => _focusedMonth = month),
                            onSelectDate: (date) =>
                                setState(() => _selectedCalendarDate = date),
                            onEditRecord: (record) => showEditRecordSheet(
                              context,
                              widget.store,
                              record,
                            ),
                            onDeleteRecord: (record) =>
                                _confirmDeleteRecord(context, record),
                            onAddForDate: (date) {
                              widget.store.setActiveDate(date);
                              widget.onNavigateToAdd();
                            },
                          ),
                        _HistoryViewMode.all => _AllRecordsList(
                            records: records,
                            personalRecords: personalRecords,
                            selectedFilter: _selectedBodyFilter,
                            searchController: _searchController,
                            searchQuery: query,
                            sortByVolume: _sortByVolume,
                            onSearchChanged: () => setState(() {}),
                            onToggleSort: () => setState(
                              () => _sortByVolume = !_sortByVolume,
                            ),
                            onFilterChanged: (filter) =>
                                setState(() => _selectedBodyFilter = filter),
                            onEditRecord: (record) => showEditRecordSheet(
                              context,
                              widget.store,
                              record,
                            ),
                            onDeleteExercise: (recordId, index) {
                              widget.store.deleteExerciseFromRecord(
                                recordId,
                                index,
                              );
                            },
                          ),
                      },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HistorySegmentedControl extends StatelessWidget {
  const _HistorySegmentedControl({
    required this.mode,
    required this.onChanged,
  });

  final _HistoryViewMode mode;
  final ValueChanged<_HistoryViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segmentedBg,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: '날짜별 기록',
              selected: mode == _HistoryViewMode.byDate,
              onTap: () => onChanged(_HistoryViewMode.byDate),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: '캘린더',
              selected: mode == _HistoryViewMode.calendar,
              onTap: () => onChanged(_HistoryViewMode.calendar),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: '전체 기록',
              selected: mode == _HistoryViewMode.all,
              onTap: () => onChanged(_HistoryViewMode.all),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DateGroupedList extends StatelessWidget {
  const _DateGroupedList({
    required this.records,
    required this.onEdit,
    required this.onDelete,
  });

  final List<WorkoutRecord> records;
  final ValueChanged<WorkoutRecord> onEdit;
  final ValueChanged<WorkoutRecord> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      itemCount: records.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final record = records[index];
        return _RecordCard(
          record: record,
          onEdit: () => onEdit(record),
          onDelete: () => onDelete(record),
        );
      },
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.onEdit,
    required this.onDelete,
  });

  final WorkoutRecord record;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String get _summaryLine {
    final parts = <String>['${record.totalSets}세트'];
    if (record.totalVolume > 0) {
      parts.add('${formatVolume(record.totalVolume)}kg');
    }
    if (record.durationMinutes > 0) {
      parts.add('${record.durationMinutes}분');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return WorkoutSectionCard(
      headerIcon: Icons.calendar_today_outlined,
      headerTitle: record.dateLabel,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              size: 20,
              color: AppColors.textPrimary,
            ),
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: AppColors.textPrimary,
            ),
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.fitness_center,
                  size: 17,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  record.bodyPart,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  _summaryLine,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            if (record.memo.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                record.memo,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.fieldFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < record.exercises.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.border,
                      ),
                    ExerciseRowTile(exercise: record.exercises[i]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyCalendarView extends StatelessWidget {
  const _MonthlyCalendarView({
    required this.store,
    required this.focusedMonth,
    required this.selectedDate,
    required this.onChangeMonth,
    required this.onSelectDate,
    required this.onEditRecord,
    required this.onDeleteRecord,
    required this.onAddForDate,
  });

  final WorkoutStore store;
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onChangeMonth;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<WorkoutRecord> onEditRecord;
  final ValueChanged<WorkoutRecord> onDeleteRecord;
  final ValueChanged<DateTime> onAddForDate;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;
    final firstWeekdaySundayZero =
        DateTime(focusedMonth.year, focusedMonth.month, 1).weekday % 7;
    final byDay = store.recordsByDayInMonth(
      focusedMonth.year,
      focusedMonth.month,
    );

    final monthRecords = byDay.values.expand((list) => list).toList();
    final monthSets = monthRecords.fold(0, (s, r) => s + r.totalSets);
    final monthVolume = monthRecords.fold(0.0, (s, r) => s + r.totalVolume);
    final selectedDayRecords = store.recordsForDate(selectedDate);

    const weekdayHeaders = ['일', '월', '화', '수', '목', '금', '토'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => onChangeMonth(
                      DateTime(focusedMonth.year, focusedMonth.month - 1, 1),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${focusedMonth.year}년 ${focusedMonth.month}월',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => onChangeMonth(
                      DateTime(focusedMonth.year, focusedMonth.month + 1, 1),
                    ),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final label in weekdayHeaders)
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: firstWeekdaySundayZero + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, index) {
                  if (index < firstWeekdaySundayZero) {
                    return const SizedBox.shrink();
                  }
                  final day = index - firstWeekdaySundayZero + 1;
                  final cellDate = DateTime(
                    focusedMonth.year,
                    focusedMonth.month,
                    day,
                  );
                  final hasWorkout = byDay.containsKey(day);
                  final isSelected = selectedDate.year == cellDate.year &&
                      selectedDate.month == cellDate.month &&
                      selectedDate.day == cellDate.day;

                  return InkWell(
                    onTap: () => onSelectDate(cellDate),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : (hasWorkout
                                ? AppColors.mintSoft
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected || hasWorkout
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasWorkout
                                  ? (isSelected
                                      ? Colors.white
                                      : AppColors.primary)
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 10),
              Text(
                '이달 운동 ${byDay.length}일 · $monthSets세트 · ${formatVolume(monthVolume)}kg',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                formatKoreanDate(selectedDate),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => onAddForDate(selectedDate),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('기록 추가'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (selectedDayRecords.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              '선택한 날짜에 저장된 운동 기록이 없습니다.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          )
        else
          for (var i = 0; i < selectedDayRecords.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _RecordCard(
              record: selectedDayRecords[i],
              onEdit: () => onEditRecord(selectedDayRecords[i]),
              onDelete: () => onDeleteRecord(selectedDayRecords[i]),
            ),
          ],
      ],
    );
  }
}

class _AllRecordsList extends StatelessWidget {
  const _AllRecordsList({
    required this.records,
    required this.personalRecords,
    required this.selectedFilter,
    required this.searchController,
    required this.searchQuery,
    required this.sortByVolume,
    required this.onSearchChanged,
    required this.onToggleSort,
    required this.onFilterChanged,
    required this.onEditRecord,
    required this.onDeleteExercise,
  });

  final List<WorkoutRecord> records;
  final Map<String, double> personalRecords;
  final String selectedFilter;
  final TextEditingController searchController;
  final String searchQuery;
  final bool sortByVolume;
  final VoidCallback onSearchChanged;
  final VoidCallback onToggleSort;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<WorkoutRecord> onEditRecord;
  final void Function(String recordId, int exerciseIndex) onDeleteExercise;

  @override
  Widget build(BuildContext context) {
    final filters = ['전체', ...SampleWorkoutData.bodyParts];
    final q = searchQuery.toLowerCase();
    final entries = [
      for (final record in records)
        if (selectedFilter == '전체' || record.bodyPart == selectedFilter)
          for (var i = 0; i < record.exercises.length; i++)
            if (q.isEmpty ||
                record.exercises[i].name.toLowerCase().contains(q) ||
                record.bodyPart.toLowerCase().contains(q) ||
                record.exercises[i].memo.toLowerCase().contains(q))
              (
                record: record,
                exerciseIndex: i,
                exercise: record.exercises[i],
              ),
    ];

    if (sortByVolume) {
      entries.sort(
        (a, b) => b.exercise.totalVolume.compareTo(a.exercise.totalVolume),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
          child: TextField(
            controller: searchController,
            onChanged: (_) => onSearchChanged(),
            decoration: InputDecoration(
              hintText: '종목, 부위, 메모 검색',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 20,
                color: AppColors.textSecondary,
              ),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged();
                      },
                      icon: const Icon(Icons.clear, size: 18),
                    ),
              filled: true,
              fillColor: AppColors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    itemCount: filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final filter = filters[index];
                      final selected = filter == selectedFilter;
                      return ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.textPrimary,
                        ),
                        onSelected: (_) => onFilterChanged(filter),
                      );
                    },
                  ),
                ),
              ),
              ActionChip(
                avatar: Icon(
                  sortByVolume ? Icons.bolt : Icons.schedule,
                  size: 15,
                  color: AppColors.primary,
                ),
                label: Text(
                  sortByVolume ? '볼륨순' : '최신순',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                backgroundColor: AppColors.mintSoft,
                side: const BorderSide(color: AppColors.border),
                onPressed: onToggleSort,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: entries.isEmpty
              ? const Center(
                  child: Text(
                    '선택한 조건의 운동 기록이 없습니다.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = entries[index];
                    final pr = personalRecords[item.exercise.name] ?? 0;
                    final isPr = item.exercise.maxWeight > 0 &&
                        (item.exercise.maxWeight - pr).abs() < 0.01;

                    return InkWell(
                      onTap: () => onEditRecord(item.record),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.exercise.name,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (isPr) ...[
                                        const SizedBox(width: 6),
                                        const InfoPillBadge(
                                          icon: Icons.emoji_events_outlined,
                                          label: 'PR',
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.record.dateLabel} · ${item.record.bodyPart}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  item.exercise.detailSummary,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                if (item.exercise.totalVolume > 0)
                                  Text(
                                    '총 ${formatVolume(item.exercise.totalVolume)}kg',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              onPressed: () => onDeleteExercise(
                                item.record.id,
                                item.exerciseIndex,
                              ),
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.all(4),
                            ),
                          ],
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

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.event_note_outlined,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              '저장된 운동 기록이 없습니다.',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '오늘의 운동을 기록하고 성장 내역을 확인해 보세요.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 180,
              child: ElevatedButton.icon(
                onPressed: onAddPressed,
                icon: const Icon(Icons.add),
                label: const Text('기록 추가하기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
