import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/workout_models.dart';
import 'workout_persistence_stub.dart'
    if (dart.library.io) 'workout_persistence_io.dart';

/// Centralized state holder for daily routines, workout records, and settings.
class WorkoutStore extends ChangeNotifier {
  WorkoutStore({
    DateTime? initialDate,
    this.enablePersistence = false,
  })  : _todayDate = _normalizeDate(initialDate ?? DateTime.now()),
        _activeDate = _normalizeDate(initialDate ?? DateTime.now()) {
    _routines = SampleWorkoutData.createDefaultRoutines();
    _records = SampleWorkoutData.createDefaultRecords();
    _sortRecords();
  }

  final bool enablePersistence;

  late Map<int, WorkoutRoutine> _routines;
  late List<WorkoutRecord> _records;
  final DateTime _todayDate;
  DateTime _activeDate;
  int _defaultSets = 4;
  int _defaultRestSeconds = 90;
  int _weeklyGoalDays = 4;
  int _idSeed = 0;

  /// Dates on which the day's routine was saved via [saveActiveRoutineAsRecord].
  final Set<DateTime> _routineSavedDates = {};

  static DateTime _normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime get todayDate => _todayDate;
  DateTime get activeDate => _activeDate;
  bool get isActiveDateToday => _activeDate == _todayDate;
  int get activeWeekday => _activeDate.weekday;
  int get defaultSets => _defaultSets;
  int get defaultRestSeconds => _defaultRestSeconds;
  int get weeklyGoalDays => _weeklyGoalDays;

  WorkoutRoutine get activeRoutine =>
      _routines[activeWeekday] ??
      WorkoutRoutine(
        weekday: activeWeekday,
        categoryLabel: '자유 운동',
        exercises: const [],
      );

  List<WorkoutRoutine> get allRoutines {
    return [
      for (var day = DateTime.monday; day <= DateTime.sunday; day++)
        _routines[day] ??
            WorkoutRoutine(
              weekday: day,
              categoryLabel: '자유 운동',
              exercises: const [],
            ),
    ];
  }

  List<WorkoutRecord> get records => List.unmodifiable(_records);

  int get totalWorkouts => _records.length;

  int get totalRecordedSets =>
      _records.fold(0, (sum, record) => sum + record.totalSets);

  double get totalRecordedVolume =>
      _records.fold(0.0, (sum, record) => sum + record.totalVolume);

  Map<String, int> get setsByBodyPart {
    final totals = <String, int>{};
    for (final record in _records) {
      totals[record.bodyPart] =
          (totals[record.bodyPart] ?? 0) + record.totalSets;
    }
    return totals;
  }

  Map<String, double> get volumeByBodyPart {
    final totals = <String, double>{};
    for (final record in _records) {
      totals[record.bodyPart] =
          (totals[record.bodyPart] ?? 0.0) + record.totalVolume;
    }
    return totals;
  }

  /// Max weight achieved per exercise across all records.
  Map<String, double> get personalRecords {
    final best = <String, double>{};
    for (final record in _records) {
      for (final exercise in record.exercises) {
        final maxW = exercise.maxWeight;
        if (maxW > 0) {
          final current = best[exercise.name] ?? 0.0;
          if (maxW > current) {
            best[exercise.name] = maxW;
          }
        }
      }
    }
    return best;
  }

  /// Set of ISO weekdays (`1..7`) that have a recorded workout in [activeDate]'s week.
  Set<int> get activeWeekWorkoutWeekdays {
    final monday = _activeDate.subtract(Duration(days: _activeDate.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final days = <int>{};
    for (final record in _records) {
      if (!record.date.isBefore(monday) && !record.date.isAfter(sunday)) {
        days.add(record.date.weekday);
      }
    }
    return days;
  }

  /// Whether [activeDate] already has at least one saved workout record.
  bool get hasRecordOnActiveDate => recordsForDate(_activeDate).isNotEmpty;

  /// Whether [activeDate]'s routine has already been saved as a record.
  /// Becomes false again if every record on that date is deleted.
  bool get isRoutineSavedOnActiveDate =>
      _routineSavedDates.contains(_activeDate) && hasRecordOnActiveDate;

  /// Consecutive workout days ending on [todayDate] (or yesterday if today has no record yet).
  int get currentStreakDays {
    if (_records.isEmpty) return 0;
    final recordedDates = _records.map((r) => _normalizeDate(r.date)).toSet();
    var cursor = _todayDate;
    if (!recordedDates.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!recordedDates.contains(cursor)) {
        return 0;
      }
    }
    var streak = 0;
    while (recordedDates.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Returns all records on [date].
  List<WorkoutRecord> recordsForDate(DateTime date) {
    final target = _normalizeDate(date);
    return _records
        .where(
          (r) =>
              r.date.year == target.year &&
              r.date.month == target.month &&
              r.date.day == target.day,
        )
        .toList();
  }

  /// Groups records in a specific [year]/[month] by day of month (`1..31`).
  Map<int, List<WorkoutRecord>> recordsByDayInMonth(int year, int month) {
    final map = <int, List<WorkoutRecord>>{};
    for (final record in _records) {
      if (record.date.year == year && record.date.month == month) {
        map.putIfAbsent(record.date.day, () => []).add(record);
      }
    }
    return map;
  }

  /// Returns daily recorded set counts for the 7-day window ending on [activeDate].
  List<({DateTime date, int sets, double volume})> get recentSevenDaysSummary {
    final result = <({DateTime date, int sets, double volume})>[];
    for (var offset = 6; offset >= 0; offset--) {
      final date = _activeDate.subtract(Duration(days: offset));
      final dayRecords = recordsForDate(date);
      final sets = dayRecords.fold(0, (s, r) => s + r.totalSets);
      final volume = dayRecords.fold(0.0, (s, r) => s + r.totalVolume);
      result.add((date: date, sets: sets, volume: volume));
    }
    return result;
  }

  /// Finds the most recent saved [ExerciseItem] with matching [exerciseName].
  ExerciseItem? latestExerciseRecord(String exerciseName) {
    final trimmed = exerciseName.trim();
    if (trimmed.isEmpty) return null;
    for (final record in _records) {
      for (final exercise in record.exercises) {
        if (exercise.name == trimmed) {
          return exercise;
        }
      }
    }
    return null;
  }

  /// Loads persisted routines and records from local storage when enabled.
  Future<void> initialize() async {
    if (!enablePersistence) return;
    final raw = await readWorkoutJson();
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final rawRoutines = decoded['routines'] as List<dynamic>?;
      final rawRecords = decoded['records'] as List<dynamic>?;

      if (rawRoutines != null && rawRoutines.isNotEmpty) {
        final loadedRoutines = <int, WorkoutRoutine>{};
        for (final entry in rawRoutines.whereType<Map<String, dynamic>>()) {
          final routine = WorkoutRoutine.fromJson(entry);
          loadedRoutines[routine.weekday] = routine;
        }
        if (loadedRoutines.isNotEmpty) {
          _routines = {..._routines, ...loadedRoutines};
        }
      }

      if (rawRecords != null) {
        _records = rawRecords
            .whereType<Map<String, dynamic>>()
            .map(WorkoutRecord.fromJson)
            .toList();
        _sortRecords();
      }

      final savedDefaultSets = decoded['defaultSets'] as int?;
      if (savedDefaultSets != null && savedDefaultSets >= 1) {
        _defaultSets = savedDefaultSets.clamp(1, 30);
      }

      final savedDefaultRest = decoded['defaultRestSeconds'] as int?;
      if (savedDefaultRest != null && savedDefaultRest >= 15) {
        _defaultRestSeconds = savedDefaultRest.clamp(15, 600);
      }

      final savedWeeklyGoal = decoded['weeklyGoalDays'] as int?;
      if (savedWeeklyGoal != null && savedWeeklyGoal >= 1) {
        _weeklyGoalDays = savedWeeklyGoal.clamp(1, 7);
      }

      final rawSavedDates = decoded['routineSavedDates'] as List<dynamic>?;
      if (rawSavedDates != null) {
        _routineSavedDates
          ..clear()
          ..addAll(
            rawSavedDates
                .whereType<String>()
                .map(DateTime.tryParse)
                .whereType<DateTime>()
                .map(_normalizeDate),
          );
      }

      notifyListeners();
    } catch (_) {
      // Keep default in-memory state if persisted data is malformed.
    }
  }

  Future<void> _persist() async {
    if (!enablePersistence) return;
    final payload = jsonEncode({
      'defaultSets': _defaultSets,
      'defaultRestSeconds': _defaultRestSeconds,
      'weeklyGoalDays': _weeklyGoalDays,
      'routineSavedDates':
          _routineSavedDates.map((d) => d.toIso8601String()).toList(),
      'routines': allRoutines.map((r) => r.toJson()).toList(),
      'records': _records.map((r) => r.toJson()).toList(),
    });
    await writeWorkoutJson(payload);
  }

  void setActiveDate(DateTime date) {
    final normalized = _normalizeDate(date);
    if (_activeDate == normalized) return;
    _activeDate = normalized;
    notifyListeners();
  }

  void resetToToday() => setActiveDate(_todayDate);

  void setDefaultSets(int sets) {
    _defaultSets = sets.clamp(1, 30);
    notifyListeners();
    _persist();
  }

  void setDefaultRestSeconds(int seconds) {
    _defaultRestSeconds = seconds.clamp(15, 600);
    notifyListeners();
    _persist();
  }

  void setWeeklyGoalDays(int days) {
    _weeklyGoalDays = days.clamp(1, 7);
    notifyListeners();
    _persist();
  }

  /// Toggles completion state for all sets of an exercise in today's routine.
  void toggleTodayExerciseCompletion(int index) {
    final routine = activeRoutine;
    if (index < 0 || index >= routine.exercises.length) return;

    final updated = List<ExerciseItem>.from(routine.exercises);
    final current = updated[index];
    updated[index] = current.copyWith(isCompleted: !current.isCompleted);
    _routines[routine.weekday] = routine.copyWith(exercises: updated);
    notifyListeners();
    _persist();
  }

  /// Toggles completion state for a specific set inside an exercise.
  void toggleTodaySetCompletion(int exerciseIndex, int setIndex) {
    final routine = activeRoutine;
    if (exerciseIndex < 0 || exerciseIndex >= routine.exercises.length) return;

    final exercise = routine.exercises[exerciseIndex];
    final entries = List<WorkoutSet>.from(exercise.entries);
    if (setIndex < 0 || setIndex >= entries.length) return;

    entries[setIndex] = entries[setIndex].copyWith(
      isCompleted: !entries[setIndex].isCompleted,
    );
    final updatedExercises = List<ExerciseItem>.from(routine.exercises);
    updatedExercises[exerciseIndex] = exercise.copyWith(setEntries: entries);
    _routines[routine.weekday] = routine.copyWith(exercises: updatedExercises);
    notifyListeners();
    _persist();
  }

  /// Updates weight, reps, or completion for a specific set in today's routine.
  void updateTodaySetEntry(
    int exerciseIndex,
    int setIndex, {
    double? weight,
    int? reps,
    bool? isCompleted,
  }) {
    final routine = activeRoutine;
    if (exerciseIndex < 0 || exerciseIndex >= routine.exercises.length) return;

    final exercise = routine.exercises[exerciseIndex];
    final entries = List<WorkoutSet>.from(exercise.entries);
    if (setIndex < 0 || setIndex >= entries.length) return;

    final current = entries[setIndex];
    entries[setIndex] = current.copyWith(
      weight: weight == null ? null : (weight < 0 ? 0.0 : weight),
      reps: reps?.clamp(1, 200),
      isCompleted: isCompleted,
    );
    final updatedExercises = List<ExerciseItem>.from(routine.exercises);
    updatedExercises[exerciseIndex] = exercise.copyWith(setEntries: entries);
    _routines[routine.weekday] = routine.copyWith(exercises: updatedExercises);
    notifyListeners();
    _persist();
  }

  /// Appends a new set to an exercise in today's routine.
  void addSetToTodayExercise(int exerciseIndex) {
    final routine = activeRoutine;
    if (exerciseIndex < 0 || exerciseIndex >= routine.exercises.length) return;

    final exercise = routine.exercises[exerciseIndex];
    if (exercise.sets >= 30) return;

    final updatedExercises = List<ExerciseItem>.from(routine.exercises);
    updatedExercises[exerciseIndex] = exercise.copyWith(sets: exercise.sets + 1);
    _routines[routine.weekday] = routine.copyWith(exercises: updatedExercises);
    notifyListeners();
    _persist();
  }

  /// Removes a set from an exercise in today's routine (keeps at least 1 set).
  void removeSetFromTodayExercise(int exerciseIndex, int setIndex) {
    final routine = activeRoutine;
    if (exerciseIndex < 0 || exerciseIndex >= routine.exercises.length) return;

    final exercise = routine.exercises[exerciseIndex];
    final entries = List<WorkoutSet>.from(exercise.entries);
    if (entries.length <= 1 || setIndex < 0 || setIndex >= entries.length) {
      return;
    }

    entries.removeAt(setIndex);
    final updatedExercises = List<ExerciseItem>.from(routine.exercises);
    updatedExercises[exerciseIndex] = exercise.copyWith(setEntries: entries);
    _routines[routine.weekday] = routine.copyWith(exercises: updatedExercises);
    notifyListeners();
    _persist();
  }

  /// Updates the memo or rest seconds on an exercise in today's routine.
  void updateTodayExerciseMeta(
    int exerciseIndex, {
    String? memo,
    int? restSeconds,
  }) {
    final routine = activeRoutine;
    if (exerciseIndex < 0 || exerciseIndex >= routine.exercises.length) return;

    final updatedExercises = List<ExerciseItem>.from(routine.exercises);
    updatedExercises[exerciseIndex] = updatedExercises[exerciseIndex].copyWith(
      memo: memo,
      restSeconds: restSeconds?.clamp(15, 600),
    );
    _routines[routine.weekday] = routine.copyWith(exercises: updatedExercises);
    notifyListeners();
    _persist();
  }

  /// Resets all set checkmarks in today's active routine.
  void resetTodayCompletions() {
    final routine = activeRoutine;
    if (routine.exercises.isEmpty) return;
    _routines[routine.weekday] = routine.copyWith(
      exercises: routine.exercises
          .map((e) => e.copyWith(isCompleted: false))
          .toList(),
    );
    notifyListeners();
    _persist();
  }

  /// Copies another weekday's saved routine into the active weekday.
  void loadRoutineIntoActiveDay(int sourceWeekday) {
    final source = _routines[sourceWeekday];
    if (source == null) return;

    _routines[activeWeekday] = WorkoutRoutine(
      weekday: activeWeekday,
      categoryLabel: source.categoryLabel,
      exercises: source.exercises
          .map(
            (e) => ExerciseItem(
              name: e.name,
              sets: e.sets,
              memo: e.memo,
              restSeconds: e.restSeconds,
              setEntries: e.entries
                  .map((s) => s.copyWith(isCompleted: false))
                  .toList(),
            ),
          )
          .toList(),
    );
    notifyListeners();
    _persist();
  }

  /// Saves edits to a specific weekday routine.
  void updateRoutine({
    required int weekday,
    required String categoryLabel,
    required List<ExerciseItem> exercises,
  }) {
    final trimmedCategory = categoryLabel.trim();
    _routines[weekday] = WorkoutRoutine(
      weekday: weekday,
      categoryLabel: trimmedCategory.isEmpty ? '자유 운동' : trimmedCategory,
      exercises: exercises,
    );
    notifyListeners();
    _persist();
  }

  /// Logs only the completed sets of the active routine as a workout record
  /// for [activeDate], so sets that were never done are not recorded.
  ///
  /// Returns `false` and saves nothing when no set is completed or the
  /// routine was already saved on [activeDate].
  bool saveActiveRoutineAsRecord({
    int durationMinutes = 0,
    String memo = '',
  }) {
    final routine = activeRoutine;
    if (routine.exercises.isEmpty ||
        isRoutineSavedOnActiveDate ||
        routine.completedSets == 0) {
      return false;
    }

    final bodyPart = _inferBodyPart(routine.categoryLabel);

    for (final exercise in routine.exercises) {
      final targetEntries =
          exercise.entries.where((s) => s.isCompleted).toList();
      if (targetEntries.isEmpty) continue;

      _upsertExercise(
        date: _activeDate,
        bodyPart: bodyPart,
        memo: memo,
        durationMinutes: durationMinutes,
        exercise: ExerciseItem(
          name: exercise.name,
          sets: targetEntries.length,
          memo: exercise.memo,
          restSeconds: exercise.restSeconds,
          setEntries: targetEntries
              .map((s) => s.copyWith(isCompleted: true))
              .toList(),
        ),
      );
    }
    _routineSavedDates.add(_activeDate);
    _sortRecords();
    notifyListeners();
    _persist();
    return true;
  }

  String _inferBodyPart(String categoryLabel) {
    for (final part in SampleWorkoutData.bodyParts) {
      if (categoryLabel.contains(part)) return part;
    }
    return SampleWorkoutData.bodyParts.first;
  }

  /// Adds a single exercise entry to [date] + [bodyPart], grouping with any matching session.
  void addRecord({
    required DateTime date,
    required String bodyPart,
    required String exerciseName,
    int? sets,
    double weight = 0,
    int reps = 10,
    List<WorkoutSet>? setEntries,
    String memo = '',
    int restSeconds = 90,
    int durationMinutes = 0,
  }) {
    final normalizedDate = _normalizeDate(date);
    final trimmedName = exerciseName.trim();
    if (trimmedName.isEmpty) return;

    final resolvedEntries = (setEntries != null && setEntries.isNotEmpty)
        ? setEntries
        : List<WorkoutSet>.generate(
            (sets ?? _defaultSets).clamp(1, 30),
            (_) => WorkoutSet(
              weight: weight < 0 ? 0 : weight,
              reps: reps.clamp(1, 200),
              isCompleted: true,
            ),
          );

    _upsertExercise(
      date: normalizedDate,
      bodyPart: bodyPart,
      durationMinutes: durationMinutes,
      exercise: ExerciseItem(
        name: trimmedName,
        sets: resolvedEntries.length,
        isCompleted: true,
        setEntries: resolvedEntries,
        memo: memo.trim(),
        restSeconds: restSeconds.clamp(15, 600),
      ),
    );
    _sortRecords();
    notifyListeners();
    _persist();
  }

  void _upsertExercise({
    required DateTime date,
    required String bodyPart,
    required ExerciseItem exercise,
    String memo = '',
    int durationMinutes = 0,
  }) {
    final existingIndex = _records.indexWhere(
      (r) =>
          r.date.year == date.year &&
          r.date.month == date.month &&
          r.date.day == date.day &&
          r.bodyPart == bodyPart,
    );

    if (existingIndex != -1) {
      final existing = _records[existingIndex];
      _records[existingIndex] = existing.copyWith(
        exercises: [...existing.exercises, exercise],
        memo: memo.isNotEmpty ? memo : existing.memo,
        durationMinutes: durationMinutes > 0
            ? durationMinutes
            : existing.durationMinutes,
      );
      return;
    }

    _idSeed++;
    _records.insert(
      0,
      WorkoutRecord(
        id: 'rec-${date.millisecondsSinceEpoch}-$_idSeed',
        date: date,
        bodyPart: bodyPart,
        exercises: [exercise],
        memo: memo,
        durationMinutes: durationMinutes,
      ),
    );
  }

  /// Updates an existing workout record by ID.
  void updateRecord({
    required String id,
    required DateTime date,
    required String bodyPart,
    required List<ExerciseItem> exercises,
    String? memo,
    int? durationMinutes,
  }) {
    final index = _records.indexWhere((r) => r.id == id);
    if (index == -1) return;

    final cleaned =
        exercises.where((e) => e.name.trim().isNotEmpty).toList();
    if (cleaned.isEmpty) {
      _records.removeAt(index);
    } else {
      _records[index] = _records[index].copyWith(
        date: _normalizeDate(date),
        bodyPart: bodyPart,
        exercises: cleaned,
        memo: memo,
        durationMinutes: durationMinutes,
      );
    }
    _sortRecords();
    notifyListeners();
    _persist();
  }

  /// Deletes a workout record by ID.
  void deleteRecord(String id) {
    _records.removeWhere((r) => r.id == id);
    notifyListeners();
    _persist();
  }

  /// Deletes a single exercise from a record, removing the record if empty.
  void deleteExerciseFromRecord(String recordId, int exerciseIndex) {
    final index = _records.indexWhere((r) => r.id == recordId);
    if (index == -1) return;

    final record = _records[index];
    if (exerciseIndex < 0 || exerciseIndex >= record.exercises.length) return;

    final updated = List<ExerciseItem>.from(record.exercises)
      ..removeAt(exerciseIndex);
    if (updated.isEmpty) {
      _records.removeAt(index);
    } else {
      _records[index] = record.copyWith(exercises: updated);
    }
    notifyListeners();
    _persist();
  }

  /// Restores sample routines and records.
  void resetToSampleData() {
    _routines = SampleWorkoutData.createDefaultRoutines();
    _records = SampleWorkoutData.createDefaultRecords();
    _defaultSets = 4;
    _defaultRestSeconds = 90;
    _weeklyGoalDays = 4;
    _routineSavedDates.clear();
    _sortRecords();
    notifyListeners();
    _persist();
  }

  void _sortRecords() {
    _records.sort((a, b) => b.date.compareTo(a.date));
  }
}
