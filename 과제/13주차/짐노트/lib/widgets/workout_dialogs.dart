import 'package:flutter/material.dart';

import '../models/workout_models.dart';
import '../state/workout_store.dart';
import '../theme/app_theme.dart';
import 'workout_common_widgets.dart';

/// Shows a bottom sheet for app settings (default sets, rest timer, weekly goal, and reset).
Future<void> showSettingsSheet(BuildContext context, WorkoutStore store) {
  const restPresets = [60, 90, 120, 180];

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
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
                const Text(
                  '설정',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '기본 세트 수',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '새 운동 추가 시 기본으로 표시되는 세트 수',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 132,
                      child: SetStepperControl(
                        height: 40,
                        value: store.defaultSets,
                        onDecrement: () =>
                            store.setDefaultSets(store.defaultSets - 1),
                        onIncrement: () =>
                            store.setDefaultSets(store.defaultSets + 1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '주간 운동 목표',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '일주일 동안 목표로 하는 운동 일수',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 132,
                      child: SetStepperControl(
                        height: 40,
                        value: store.weeklyGoalDays,
                        suffix: '일',
                        onDecrement: () =>
                            store.setWeeklyGoalDays(store.weeklyGoalDays - 1),
                        onIncrement: () =>
                            store.setWeeklyGoalDays(store.weeklyGoalDays + 1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  '기본 휴식 타이머',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '세트 완료 체크 시 자동 시작되는 휴식 시간',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final sec in restPresets)
                      ChoiceChip(
                        label: Text('$sec초'),
                        selected: store.defaultRestSeconds == sec,
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.fieldFill,
                        side: const BorderSide(color: AppColors.border),
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: store.defaultRestSeconds == sec
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) => store.setDefaultRestSeconds(sec),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      context: sheetContext,
                      title: '샘플 데이터로 초기화',
                      message:
                          '지금까지 저장한 모든 운동 기록과 루틴이 삭제되고 '
                          '샘플 데이터로 바뀝니다.\n되돌릴 수 없습니다. 계속할까요?',
                      confirmLabel: '초기화',
                      isDestructive: true,
                    );
                    if (!confirmed || !sheetContext.mounted) return;
                    store.resetToSampleData();
                    Navigator.of(sheetContext).pop();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('루틴과 기록을 기본 샘플 데이터로 초기화했습니다.'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.restore),
                  label: const Text('샘플 데이터로 초기화'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Shows a detailed bottom sheet summarizing volume, weekly activity, body-part breakdown, and PRs.
Future<void> showStatsSheet(BuildContext context, WorkoutStore store) {
  final breakdown = store.setsByBodyPart.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final volumeByPart = store.volumeByBodyPart;
  final totalSets = store.totalRecordedSets;
  final totalVolume = store.totalRecordedVolume;
  final weeklyDone = store.activeWeekWorkoutWeekdays.length;
  final sevenDays = store.recentSevenDaysSummary;
  final maxDailySets = sevenDays.fold<int>(
    1,
    (best, d) => d.sets > best ? d.sets : best,
  );
  final prList = store.personalRecords.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  const shortWeekdays = ['월', '화', '수', '목', '금', '토', '일'];

  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '운동 통계',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatSummaryBox(
                      label: '총 기록 세션',
                      value: '${store.totalWorkouts}회',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatSummaryBox(
                      label: '누적 볼륨',
                      value: '${formatVolume(totalVolume)}kg',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatSummaryBox(
                      label: '누적 세트 수',
                      value: '$totalSets세트',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatSummaryBox(
                      label: '이번 주 달성',
                      value: '$weeklyDone / ${store.weeklyGoalDays}일',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                '최근 7일 세트 추이',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                decoration: BoxDecoration(
                  color: AppColors.fieldFill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final day in sevenDays)
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              day.sets > 0 ? '${day.sets}' : '',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 68,
                              alignment: Alignment.bottomCenter,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: 18,
                                height: day.sets == 0
                                    ? 6
                                    : (12 + 56 * (day.sets / maxDailySets))
                                        .clamp(12, 68),
                                decoration: BoxDecoration(
                                  color: day.sets > 0
                                      ? AppColors.primary
                                      : AppColors.border,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              shortWeekdays[day.date.weekday - 1],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: day.sets > 0
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: day.sets > 0
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '부위별 세트 비중',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (breakdown.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    '아직 기록된 운동이 없습니다.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                for (final entry in breakdown) ...[
                  Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            minHeight: 10,
                            value: totalSets == 0 ? 0 : entry.value / totalSets,
                            backgroundColor: AppColors.segmentedBg,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 106,
                        child: Text(
                          '${entry.value}세트 · ${formatVolume(volumeByPart[entry.key] ?? 0)}kg',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              if (prList.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  '종목별 최고 중량 (PR)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.fieldFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < prList.take(5).length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.emoji_events_outlined,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  prList[i].key,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                '${formatWeight(prList[i].value)} kg',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      );
    },
  );
}

class _StatSummaryBox extends StatelessWidget {
  const _StatSummaryBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows a bottom sheet to switch the active date/weekday on the Today screen.
Future<void> showWeekdayPickerSheet(BuildContext context, WorkoutStore store) {
  return showModalBottomSheet<void>(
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
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '요일별 루틴 보기',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: sheetContext,
                      useRootNavigator: false,
                      initialDate: store.activeDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null && sheetContext.mounted) {
                      store.setActiveDate(picked);
                      Navigator.of(sheetContext).pop();
                    }
                  },
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: const Text('날짜 선택'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final routine in store.allRoutines)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: Icon(
                  routine.weekday == store.activeWeekday
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: routine.weekday == store.activeWeekday
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                title: Text(
                  '${routine.dayLabel} · ${routine.categoryLabel}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: routine.exercises.isEmpty
                    ? null
                    : Text(
                        '${routine.totalSets}세트 · 예상 ${formatVolume(routine.totalVolume)}kg',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                trailing: Text(
                  '${routine.exercises.length}종목',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                onTap: () {
                  final diff = routine.weekday - store.activeDate.weekday;
                  store.setActiveDate(
                    store.activeDate.add(Duration(days: diff)),
                  );
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
        ),
      );
    },
  );
}
