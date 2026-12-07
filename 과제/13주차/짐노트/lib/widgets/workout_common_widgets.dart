import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/workout_models.dart';
import '../theme/app_theme.dart';

/// Prompts for direct numeric input (weight in kg or integer reps/sets) with quick presets.
Future<double?> showNumericInputDialog({
  required BuildContext context,
  required String title,
  required double initialValue,
  required String unit,
  required double min,
  required double max,
  bool allowDecimal = false,
  List<double> presets = const [],
}) async {
  final initialText = initialValue <= 0 && allowDecimal
      ? ''
      : (allowDecimal
          ? formatWeight(initialValue)
          : initialValue.round().toString());
  final controller = TextEditingController(text: initialText);
  controller.selection = TextSelection(
    baseOffset: 0,
    extentOffset: controller.text.length,
  );

  final result = await showDialog<double>(
    context: context,
    useRootNavigator: false,
    builder: (dialogContext) {
      void submitText(String raw) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) {
          Navigator.of(dialogContext).pop(min);
          return;
        }
        final parsed = double.tryParse(trimmed);
        if (parsed == null) return;
        Navigator.of(dialogContext).pop(parsed.clamp(min, max).toDouble());
      }

      return AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: allowDecimal,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  allowDecimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
                ),
              ],
              textInputAction: TextInputAction.done,
              onSubmitted: submitText,
              decoration: InputDecoration(
                suffixText: unit,
                hintText: allowDecimal ? '0 입력 시 맨몸' : '숫자 입력',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (presets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in presets)
                    ActionChip(
                      label: Text(
                        preset == 0 && allowDecimal
                            ? '맨몸'
                            : '${allowDecimal ? formatWeight(preset) : preset.round()}$unit',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      backgroundColor: AppColors.mintSoft,
                      side: const BorderSide(color: AppColors.border),
                      onPressed: () => Navigator.of(dialogContext).pop(preset),
                    ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => submitText(controller.text),
            child: const Text('적용'),
          ),
        ],
      );
    },
  );
  controller.dispose();
  return result;
}

/// Asks the user to confirm an action that overwrites or deletes data.
/// Returns `true` only when the confirm button is pressed.
Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  bool isDestructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    useRootNavigator: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isDestructive
                  ? Theme.of(dialogContext).colorScheme.error
                  : AppColors.primary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Shared page frame with a dark forest-green header and rounded body container.
class DarkHeaderPage extends StatelessWidget {
  const DarkHeaderPage({
    super.key,
    required this.title,
    required this.leadingIcon,
    required this.body,
    this.onLeadingPressed,
    this.onSettingsPressed,
    this.leadingTooltip,
    this.settingsTooltip = '설정',
  });

  final String title;
  final IconData leadingIcon;
  final Widget body;
  final VoidCallback? onLeadingPressed;
  final VoidCallback? onSettingsPressed;
  final String? leadingTooltip;
  final String? settingsTooltip;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primary,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onLeadingPressed,
                      tooltip: leadingTooltip,
                      icon: Icon(leadingIcon, color: Colors.white, size: 24),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onSettingsPressed,
                      tooltip: settingsTooltip,
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                clipBehavior: Clip.antiAlias,
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tinted card container with a mint header bar matching the routine & log cards.
class WorkoutSectionCard extends StatelessWidget {
  const WorkoutSectionCard({
    super.key,
    required this.headerIcon,
    required this.headerTitle,
    required this.child,
    this.trailing,
  });

  final IconData headerIcon;
  final String headerTitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.mintSurface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(headerIcon, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    headerTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Single row showing an exercise name, optional completion check, weight/reps summary, and set count.
class ExerciseRowTile extends StatelessWidget {
  const ExerciseRowTile({
    super.key,
    required this.exercise,
    this.leadingIcon,
    this.showCompletionState = false,
    this.showWeightSummary = true,
    this.onTap,
  });

  final ExerciseItem exercise;
  final IconData? leadingIcon;
  final bool showCompletionState;
  final bool showWeightSummary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final completed = showCompletionState && exercise.isCompleted;
    final hasVolume = exercise.maxWeight > 0;
    final subLabel = showWeightSummary && hasVolume
        ? '${formatWeight(exercise.maxWeight)}kg × ${exercise.primaryReps}회'
        : (exercise.memo.isNotEmpty ? exercise.memo : null);

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          if (showCompletionState) ...[
            Icon(
              completed ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: completed ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
          ] else if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: completed
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (subLabel != null && subLabel.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    exercise.memo.isNotEmpty && hasVolume
                        ? '$subLabel · ${exercise.memo}'
                        : subLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${exercise.sets}세트',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: completed ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

/// Reusable `- | value | +` set stepper control with optional direct numeric entry.
class SetStepperControl extends StatelessWidget {
  const SetStepperControl({
    super.key,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
    this.onValueChanged,
    this.min = 1,
    this.max = 200,
    this.height = 46,
    this.suffix = '',
    this.dialogTitle,
    this.presets = const [],
  });

  final int value;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<int>? onValueChanged;
  final int min;
  final int max;
  final double height;
  final String suffix;
  final String? dialogTitle;
  final List<double> presets;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onDecrement,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 38, minHeight: height),
            icon: const Icon(Icons.remove, size: 18, color: AppColors.primary),
          ),
          Expanded(
            child: InkWell(
              onTap: onValueChanged == null
                  ? null
                  : () async {
                      final entered = await showNumericInputDialog(
                        context: context,
                        title: dialogTitle ?? '값 직접 입력',
                        initialValue: value.toDouble(),
                        unit: suffix,
                        min: min.toDouble(),
                        max: max.toDouble(),
                        presets: presets,
                      );
                      if (entered != null) {
                        onValueChanged!(entered.round().clamp(min, max));
                      }
                    },
              borderRadius: BorderRadius.circular(8),
              child: Center(
                child: Text(
                  suffix.isEmpty ? '$value' : '$value$suffix',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: onIncrement,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 38, minHeight: height),
            icon: const Icon(Icons.add, size: 18, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

/// Compact `- | value kg | +` stepper for decimal weights (2.5 kg steps) with direct input.
class WeightStepperControl extends StatelessWidget {
  const WeightStepperControl({
    super.key,
    required this.weight,
    required this.onChanged,
    this.height = 42,
    this.step = 2.5,
  });

  final double weight;
  final ValueChanged<double> onChanged;
  final double height;
  final double step;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              final next = (weight - step).clamp(0.0, 500.0);
              onChanged(next);
            },
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 38, minHeight: height),
            icon: const Icon(Icons.remove, size: 17, color: AppColors.primary),
          ),
          Expanded(
            child: InkWell(
              onTap: () async {
                final entered = await showNumericInputDialog(
                  context: context,
                  title: '무게 직접 입력',
                  initialValue: weight,
                  unit: 'kg',
                  min: 0,
                  max: 500,
                  allowDecimal: true,
                  presets: const [0, 20, 40, 60, 80, 100],
                );
                if (entered != null) {
                  onChanged(entered);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Center(
                child: Text(
                  weight <= 0 ? '맨몸' : '${formatWeight(weight)}kg',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              final next = (weight + step).clamp(0.0, 500.0);
              onChanged(next);
            },
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 38, minHeight: height),
            icon: const Icon(Icons.add, size: 17, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

/// Small pill badge used to display metadata like volume, duration, or PR.
class InfoPillBadge extends StatelessWidget {
  const InfoPillBadge({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor = AppColors.mintSoft,
    this.foregroundColor = AppColors.primary,
  });

  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
