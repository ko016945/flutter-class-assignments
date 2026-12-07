/// Formats a [DateTime] as `YYYY.MM.DD (요일)`.
String formatKoreanDate(DateTime date) {
  const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  final weekday = weekdays[date.weekday - 1];
  return '${date.year}.$month.$day ($weekday)';
}

/// Returns the Korean weekday label (`월요일`..`일요일`) for `1..7`.
String weekdayLabel(int weekday) {
  const labels = [
    '월요일',
    '화요일',
    '수요일',
    '목요일',
    '금요일',
    '토요일',
    '일요일',
  ];
  return labels[(weekday - 1).clamp(0, 6)];
}

/// Formats a weight in kg cleanly (e.g. `60` or `62.5`).
String formatWeight(double weight) {
  if (weight <= 0) return '0';
  final rounded = weight.roundToDouble();
  if ((weight - rounded).abs() < 0.01) {
    return rounded.toInt().toString();
  }
  return weight.toStringAsFixed(1);
}

/// Formats a volume number with thousands separators (e.g. `2,400`).
String formatVolume(double volume) {
  final rounded = volume.round();
  final digits = rounded.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final reverseIdx = digits.length - i;
    if (i > 0 && reverseIdx % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Formats seconds as `MM:SS`.
String formatDurationMMSS(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final mins = (clamped ~/ 60).toString().padLeft(2, '0');
  final secs = (clamped % 60).toString().padLeft(2, '0');
  return '$mins:$secs';
}

/// Represents a single set within an exercise (weight in kg, reps, completion).
class WorkoutSet {
  const WorkoutSet({
    this.weight = 0,
    this.reps = 10,
    this.isCompleted = false,
  });

  final double weight;
  final int reps;
  final bool isCompleted;

  double get volume => weight > 0 ? weight * reps : 0;

  WorkoutSet copyWith({
    double? weight,
    int? reps,
    bool? isCompleted,
  }) {
    return WorkoutSet(
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'weight': weight,
        'reps': reps,
        'isCompleted': isCompleted,
      };

  factory WorkoutSet.fromJson(Map<String, dynamic> json) {
    final rawWeight = json['weight'];
    final weight = rawWeight is num ? rawWeight.toDouble() : 0.0;
    return WorkoutSet(
      weight: weight < 0 ? 0.0 : weight,
      reps: (json['reps'] as int? ?? 10).clamp(1, 200),
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }
}

/// Represents a single exercise entry with per-set details, memo, and rest timer.
class ExerciseItem {
  const ExerciseItem({
    required this.name,
    int sets = 1,
    bool isCompleted = false,
    List<WorkoutSet>? setEntries,
    this.memo = '',
    this.restSeconds = 90,
  })  : _sets = sets,
        _isCompleted = isCompleted,
        _setEntries = setEntries;

  final String name;
  final int _sets;
  final bool _isCompleted;
  final List<WorkoutSet>? _setEntries;
  final String memo;
  final int restSeconds;

  /// Per-set breakdown; synthesizes default entries if initialized with legacy [sets].
  List<WorkoutSet> get entries {
    final stored = _setEntries;
    if (stored != null && stored.isNotEmpty) {
      return stored;
    }
    final count = _sets.clamp(1, 30);
    return List<WorkoutSet>.generate(
      count,
      (_) => WorkoutSet(weight: 0, reps: 10, isCompleted: _isCompleted),
    );
  }

  int get sets {
    final stored = _setEntries;
    if (stored != null && stored.isNotEmpty) {
      return stored.length;
    }
    return _sets.clamp(1, 30);
  }

  int get completedSets => entries.where((s) => s.isCompleted).length;

  bool get isCompleted => entries.isNotEmpty && entries.every((s) => s.isCompleted);

  double get totalVolume => entries.fold(0.0, (sum, s) => sum + s.volume);

  double get maxWeight =>
      entries.fold(0.0, (best, s) => s.weight > best ? s.weight : best);

  double get minPositiveWeight {
    double? best;
    for (final s in entries) {
      if (s.weight > 0 && (best == null || s.weight < best)) {
        best = s.weight;
      }
    }
    return best ?? 0.0;
  }

  double get primaryWeight => entries.isEmpty ? 0.0 : entries.first.weight;

  int get primaryReps => entries.isEmpty ? 10 : entries.first.reps;

  /// Compact Korean summary like `60kg × 10회 · 4세트` or `맨몸 10회 · 4세트`.
  String get detailSummary {
    final list = entries;
    if (list.isEmpty) return '$sets세트';
    final maxW = maxWeight;
    final minW = minPositiveWeight;
    final firstReps = list.first.reps;
    final sameReps = list.every((s) => s.reps == firstReps);
    if (maxW <= 0) {
      return sameReps ? '$firstReps회 · $sets세트' : '$sets세트';
    }
    final weightLabel = (minW > 0 && (maxW - minW).abs() >= 0.1)
        ? '${formatWeight(minW)}~${formatWeight(maxW)}kg'
        : '${formatWeight(maxW)}kg';
    return sameReps
        ? '$weightLabel × $firstReps회 · $sets세트'
        : '$weightLabel · $sets세트';
  }

  ExerciseItem copyWith({
    String? name,
    int? sets,
    bool? isCompleted,
    List<WorkoutSet>? setEntries,
    String? memo,
    int? restSeconds,
  }) {
    List<WorkoutSet> nextEntries = setEntries ?? List<WorkoutSet>.from(entries);

    if (setEntries == null && sets != null) {
      final target = sets.clamp(1, 30);
      if (target < nextEntries.length) {
        nextEntries = nextEntries.sublist(0, target);
      } else if (target > nextEntries.length) {
        final template = nextEntries.isNotEmpty
            ? nextEntries.last.copyWith(isCompleted: false)
            : const WorkoutSet(weight: 0, reps: 10);
        nextEntries = [
          ...nextEntries,
          for (var i = nextEntries.length; i < target; i++) template,
        ];
      }
    }

    if (setEntries == null && isCompleted != null) {
      nextEntries = nextEntries
          .map((s) => s.copyWith(isCompleted: isCompleted))
          .toList();
    }

    return ExerciseItem(
      name: name ?? this.name,
      sets: nextEntries.length,
      isCompleted: nextEntries.every((s) => s.isCompleted),
      setEntries: nextEntries,
      memo: memo ?? this.memo,
      restSeconds: restSeconds ?? this.restSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'sets': sets,
        'isCompleted': isCompleted,
        'memo': memo,
        'restSeconds': restSeconds,
        'setEntries': entries.map((e) => e.toJson()).toList(),
      };

  factory ExerciseItem.fromJson(Map<String, dynamic> json) {
    final rawSetEntries = json['setEntries'] as List<dynamic>?;
    final parsedEntries = rawSetEntries
        ?.whereType<Map<String, dynamic>>()
        .map(WorkoutSet.fromJson)
        .toList();

    final legacySets = (json['sets'] as int? ?? 1).clamp(1, 30);
    final legacyCompleted = json['isCompleted'] as bool? ?? false;

    return ExerciseItem(
      name: json['name'] as String? ?? '',
      sets: parsedEntries != null && parsedEntries.isNotEmpty
          ? parsedEntries.length
          : legacySets,
      isCompleted: legacyCompleted,
      setEntries:
          parsedEntries != null && parsedEntries.isNotEmpty ? parsedEntries : null,
      memo: json['memo'] as String? ?? '',
      restSeconds: (json['restSeconds'] as int? ?? 90).clamp(15, 600),
    );
  }
}

/// Represents a daily workout routine grouped by weekday and body part.
class WorkoutRoutine {
  const WorkoutRoutine({
    required this.weekday,
    required this.categoryLabel,
    required this.exercises,
  });

  /// ISO weekday (`1` = Monday .. `7` = Sunday).
  final int weekday;
  final String categoryLabel;
  final List<ExerciseItem> exercises;

  String get dayLabel => weekdayLabel(weekday);

  int get totalSets => exercises.fold(0, (sum, item) => sum + item.sets);

  int get completedSets =>
      exercises.fold(0, (sum, item) => sum + item.completedSets);

  double get totalVolume =>
      exercises.fold(0.0, (sum, item) => sum + item.totalVolume);

  WorkoutRoutine copyWith({
    int? weekday,
    String? categoryLabel,
    List<ExerciseItem>? exercises,
  }) {
    return WorkoutRoutine(
      weekday: weekday ?? this.weekday,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toJson() => {
        'weekday': weekday,
        'categoryLabel': categoryLabel,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };

  factory WorkoutRoutine.fromJson(Map<String, dynamic> json) {
    final rawExercises = json['exercises'] as List<dynamic>? ?? const [];
    return WorkoutRoutine(
      weekday: json['weekday'] as int? ?? DateTime.tuesday,
      categoryLabel: json['categoryLabel'] as String? ?? '상체 (등)',
      exercises: rawExercises
          .whereType<Map<String, dynamic>>()
          .map(ExerciseItem.fromJson)
          .toList(),
    );
  }
}

/// Represents a saved workout session for a specific date and body part.
class WorkoutRecord {
  const WorkoutRecord({
    required this.id,
    required this.date,
    required this.bodyPart,
    required this.exercises,
    this.memo = '',
    this.durationMinutes = 0,
  });

  final String id;
  final DateTime date;
  final String bodyPart;
  final List<ExerciseItem> exercises;
  final String memo;
  final int durationMinutes;

  String get dateLabel => formatKoreanDate(date);

  int get totalSets => exercises.fold(0, (sum, item) => sum + item.sets);

  int get totalReps => exercises.fold(
        0,
        (sum, item) =>
            sum + item.entries.fold(0, (s, setItem) => s + setItem.reps),
      );

  double get totalVolume =>
      exercises.fold(0.0, (sum, item) => sum + item.totalVolume);

  WorkoutRecord copyWith({
    String? id,
    DateTime? date,
    String? bodyPart,
    List<ExerciseItem>? exercises,
    String? memo,
    int? durationMinutes,
  }) {
    return WorkoutRecord(
      id: id ?? this.id,
      date: date ?? this.date,
      bodyPart: bodyPart ?? this.bodyPart,
      exercises: exercises ?? this.exercises,
      memo: memo ?? this.memo,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': DateTime(date.year, date.month, date.day).toIso8601String(),
        'bodyPart': bodyPart,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'memo': memo,
        'durationMinutes': durationMinutes,
      };

  factory WorkoutRecord.fromJson(Map<String, dynamic> json) {
    final rawExercises = json['exercises'] as List<dynamic>? ?? const [];
    final parsedDate = DateTime.tryParse(json['date'] as String? ?? '') ??
        DateTime(2026, 11, 3);
    return WorkoutRecord(
      id: json['id'] as String? ?? '',
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      bodyPart: json['bodyPart'] as String? ?? '등',
      exercises: rawExercises
          .whereType<Map<String, dynamic>>()
          .map(ExerciseItem.fromJson)
          .toList(),
      memo: json['memo'] as String? ?? '',
      durationMinutes: json['durationMinutes'] as int? ?? 0,
    );
  }
}

/// Default exercise metadata, sample routines, and initial records.
abstract final class SampleWorkoutData {
  static const List<String> bodyParts = [
    '등',
    '가슴',
    '하체',
    '어깨',
    '팔',
    '코어',
  ];

  static const Map<String, List<String>> exerciseSuggestions = {
    '등': ['풀업', '바벨로우', '랫풀다운', '시티드로우', '데드리프트'],
    '가슴': ['벤치프레스', '인클라인 프레스', '케이블 플라이', '딥스', '덤벨 플라이'],
    '하체': ['스쿼트', '레그프레스', '레그컬', '런지', '카프레이즈'],
    '어깨': ['오버헤드 프레스', '사이드 레터럴 레이즈', '페이스풀', '덤벨 숄더프레스'],
    '팔': ['바벨 컬', '해머 컬', '트라이셉스 푸시다운', '오버헤드 익스텐션'],
    '코어': ['행잉 레그레이즈', '플랭크', '케이블 크런치', '러시안 트위스트'],
  };

  static const Map<String, ({double weight, int reps, int restSeconds})>
      exerciseDefaults = {
    '풀업': (weight: 0, reps: 10, restSeconds: 90),
    '바벨로우': (weight: 60, reps: 10, restSeconds: 90),
    '랫풀다운': (weight: 55, reps: 12, restSeconds: 75),
    '시티드로우': (weight: 50, reps: 12, restSeconds: 75),
    '데드리프트': (weight: 100, reps: 5, restSeconds: 150),
    '벤치프레스': (weight: 65, reps: 8, restSeconds: 120),
    '인클라인 프레스': (weight: 50, reps: 10, restSeconds: 90),
    '케이블 플라이': (weight: 20, reps: 12, restSeconds: 60),
    '딥스': (weight: 0, reps: 12, restSeconds: 90),
    '덤벨 플라이': (weight: 14, reps: 12, restSeconds: 60),
    '스쿼트': (weight: 85, reps: 8, restSeconds: 120),
    '레그프레스': (weight: 140, reps: 10, restSeconds: 90),
    '레그컬': (weight: 40, reps: 12, restSeconds: 60),
    '런지': (weight: 20, reps: 12, restSeconds: 75),
    '카프레이즈': (weight: 50, reps: 15, restSeconds: 60),
    '오버헤드 프레스': (weight: 45, reps: 8, restSeconds: 120),
    '사이드 레터럴 레이즈': (weight: 10, reps: 15, restSeconds: 60),
    '페이스풀': (weight: 25, reps: 15, restSeconds: 60),
    '덤벨 숄더프레스': (weight: 18, reps: 10, restSeconds: 90),
    '바벨 컬': (weight: 30, reps: 10, restSeconds: 60),
    '해머 컬': (weight: 14, reps: 12, restSeconds: 60),
    '트라이셉스 푸시다운': (weight: 25, reps: 12, restSeconds: 60),
    '오버헤드 익스텐션': (weight: 20, reps: 12, restSeconds: 60),
    '행잉 레그레이즈': (weight: 0, reps: 15, restSeconds: 60),
    '플랭크': (weight: 0, reps: 60, restSeconds: 60),
    '케이블 크런치': (weight: 30, reps: 15, restSeconds: 60),
    '러시안 트위스트': (weight: 10, reps: 20, restSeconds: 45),
  };

  static ({double weight, int reps, int restSeconds}) defaultPresetFor(
    String exerciseName,
  ) {
    return exerciseDefaults[exerciseName.trim()] ??
        (weight: 40, reps: 10, restSeconds: 90);
  }

  static List<WorkoutSet> _makeSets(int count, double weight, int reps) {
    return List<WorkoutSet>.filled(
      count,
      WorkoutSet(weight: weight, reps: reps),
    );
  }

  static Map<int, WorkoutRoutine> createDefaultRoutines() => {
        DateTime.monday: WorkoutRoutine(
          weekday: DateTime.monday,
          categoryLabel: '상체 (가슴)',
          exercises: [
            ExerciseItem(
              name: '벤치프레스',
              sets: 4,
              restSeconds: 120,
              memo: '견갑 고정 유지',
              setEntries: _makeSets(4, 65, 8),
            ),
            ExerciseItem(
              name: '인클라인 프레스',
              sets: 3,
              restSeconds: 90,
              setEntries: _makeSets(3, 50, 10),
            ),
            ExerciseItem(
              name: '케이블 플라이',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 20, 12),
            ),
            ExerciseItem(
              name: '딥스',
              sets: 3,
              restSeconds: 90,
              setEntries: _makeSets(3, 0, 12),
            ),
          ],
        ),
        DateTime.tuesday: WorkoutRoutine(
          weekday: DateTime.tuesday,
          categoryLabel: '상체 (등)',
          exercises: [
            ExerciseItem(
              name: '풀업',
              sets: 4,
              restSeconds: 90,
              memo: '이완 끝까지',
              setEntries: _makeSets(4, 0, 10),
            ),
            ExerciseItem(
              name: '바벨로우',
              sets: 4,
              restSeconds: 90,
              setEntries: _makeSets(4, 60, 10),
            ),
            ExerciseItem(
              name: '랫풀다운',
              sets: 3,
              restSeconds: 75,
              setEntries: _makeSets(3, 55, 12),
            ),
            ExerciseItem(
              name: '시티드로우',
              sets: 3,
              restSeconds: 75,
              setEntries: _makeSets(3, 50, 12),
            ),
          ],
        ),
        DateTime.wednesday: WorkoutRoutine(
          weekday: DateTime.wednesday,
          categoryLabel: '하체',
          exercises: [
            ExerciseItem(
              name: '스쿼트',
              sets: 4,
              restSeconds: 120,
              memo: '코어 복압 유지',
              setEntries: _makeSets(4, 85, 8),
            ),
            ExerciseItem(
              name: '레그프레스',
              sets: 4,
              restSeconds: 90,
              setEntries: _makeSets(4, 140, 10),
            ),
            ExerciseItem(
              name: '레그컬',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 40, 12),
            ),
            ExerciseItem(
              name: '카프레이즈',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 50, 15),
            ),
          ],
        ),
        DateTime.thursday: WorkoutRoutine(
          weekday: DateTime.thursday,
          categoryLabel: '상체 (어깨)',
          exercises: [
            ExerciseItem(
              name: '오버헤드 프레스',
              sets: 4,
              restSeconds: 120,
              setEntries: _makeSets(4, 45, 8),
            ),
            ExerciseItem(
              name: '사이드 레터럴 레이즈',
              sets: 4,
              restSeconds: 60,
              setEntries: _makeSets(4, 10, 15),
            ),
            ExerciseItem(
              name: '페이스풀',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 25, 15),
            ),
          ],
        ),
        DateTime.friday: WorkoutRoutine(
          weekday: DateTime.friday,
          categoryLabel: '팔 · 코어',
          exercises: [
            ExerciseItem(
              name: '바벨 컬',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 30, 10),
            ),
            ExerciseItem(
              name: '트라이셉스 푸시다운',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 25, 12),
            ),
            ExerciseItem(
              name: '행잉 레그레이즈',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 0, 15),
            ),
          ],
        ),
        DateTime.saturday: WorkoutRoutine(
          weekday: DateTime.saturday,
          categoryLabel: '전신 보강',
          exercises: [
            ExerciseItem(
              name: '데드리프트',
              sets: 3,
              restSeconds: 150,
              setEntries: _makeSets(3, 100, 5),
            ),
            ExerciseItem(
              name: '덤벨 숄더프레스',
              sets: 3,
              restSeconds: 90,
              setEntries: _makeSets(3, 18, 10),
            ),
            ExerciseItem(
              name: '플랭크',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 0, 60),
            ),
          ],
        ),
        DateTime.sunday: WorkoutRoutine(
          weekday: DateTime.sunday,
          categoryLabel: '회복 · 코어',
          exercises: [
            ExerciseItem(
              name: '플랭크',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 0, 60),
            ),
            ExerciseItem(
              name: '케이블 크런치',
              sets: 3,
              restSeconds: 60,
              setEntries: _makeSets(3, 30, 15),
            ),
          ],
        ),
      };

  static List<WorkoutRecord> createDefaultRecords() => [
        WorkoutRecord(
          id: 'rec-20261103-back',
          date: DateTime(2026, 11, 3),
          bodyPart: '등',
          durationMinutes: 48,
          memo: '광배 수축 집중',
          exercises: [
            ExerciseItem(
              name: '바벨로우',
              sets: 4,
              setEntries: _makeSets(4, 60, 10),
            ),
            ExerciseItem(
              name: '랫풀다운',
              sets: 3,
              setEntries: _makeSets(3, 55, 12),
            ),
            ExerciseItem(
              name: '시티드로우',
              sets: 3,
              setEntries: _makeSets(3, 50, 12),
            ),
          ],
        ),
        WorkoutRecord(
          id: 'rec-20261101-chest',
          date: DateTime(2026, 11, 1),
          bodyPart: '가슴',
          durationMinutes: 45,
          exercises: [
            ExerciseItem(
              name: '벤치프레스',
              sets: 4,
              setEntries: _makeSets(4, 65, 8),
            ),
            ExerciseItem(
              name: '인클라인 프레스',
              sets: 3,
              setEntries: _makeSets(3, 50, 10),
            ),
            ExerciseItem(
              name: '케이블 플라이',
              sets: 3,
              setEntries: _makeSets(3, 20, 12),
            ),
          ],
        ),
        WorkoutRecord(
          id: 'rec-20261030-legs',
          date: DateTime(2026, 10, 30),
          bodyPart: '하체',
          durationMinutes: 55,
          memo: '스쿼트 중량 상승',
          exercises: [
            ExerciseItem(
              name: '스쿼트',
              sets: 4,
              setEntries: _makeSets(4, 85, 8),
            ),
            ExerciseItem(
              name: '레그프레스',
              sets: 4,
              setEntries: _makeSets(4, 140, 10),
            ),
            ExerciseItem(
              name: '레그컬',
              sets: 3,
              setEntries: _makeSets(3, 40, 12),
            ),
          ],
        ),
        WorkoutRecord(
          id: 'rec-20261028-shoulder',
          date: DateTime(2026, 10, 28),
          bodyPart: '어깨',
          durationMinutes: 40,
          exercises: [
            ExerciseItem(
              name: '오버헤드 프레스',
              sets: 4,
              setEntries: _makeSets(4, 45, 8),
            ),
            ExerciseItem(
              name: '사이드 레터럴 레이즈',
              sets: 4,
              setEntries: _makeSets(4, 10, 15),
            ),
            ExerciseItem(
              name: '페이스풀',
              sets: 3,
              setEntries: _makeSets(3, 25, 15),
            ),
          ],
        ),
        WorkoutRecord(
          id: 'rec-20261025-back',
          date: DateTime(2026, 10, 25),
          bodyPart: '등',
          durationMinutes: 50,
          exercises: [
            ExerciseItem(
              name: '데드리프트',
              sets: 3,
              setEntries: _makeSets(3, 100, 5),
            ),
            ExerciseItem(
              name: '풀업',
              sets: 4,
              setEntries: _makeSets(4, 0, 10),
            ),
          ],
        ),
      ];
}
