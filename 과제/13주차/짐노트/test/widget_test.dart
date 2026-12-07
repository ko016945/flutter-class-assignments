import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:health_flutter/main.dart';
import 'package:health_flutter/models/workout_models.dart';
import 'package:health_flutter/screens/main_shell.dart';
import 'package:health_flutter/state/workout_store.dart';

void main() {
  test('Supports legacy and detailed JSON serialization round-trips', () {
    final legacyItem = ExerciseItem.fromJson({
      'name': '풀업',
      'sets': 3,
      'isCompleted': true,
    });
    expect(legacyItem.sets, 3);
    expect(legacyItem.isCompleted, isTrue);
    expect(legacyItem.entries.length, 3);

    final detailedItem = ExerciseItem(
      name: '벤치프레스',
      sets: 2,
      memo: '견갑 고정',
      restSeconds: 120,
      setEntries: const [
        WorkoutSet(weight: 60, reps: 10, isCompleted: true),
        WorkoutSet(weight: 70, reps: 8, isCompleted: false),
      ],
    );
    final decoded = ExerciseItem.fromJson(detailedItem.toJson());
    expect(decoded.name, '벤치프레스');
    expect(decoded.sets, 2);
    expect(decoded.completedSets, 1);
    expect(decoded.totalVolume, 60 * 10 + 70 * 8);
    expect(decoded.memo, '견갑 고정');
    expect(decoded.restSeconds, 120);
  });

  testWidgets(
    'Supports live set tracking, rest timer, detailed add, calendar, and stats',
    (WidgetTester tester) async {
      final store = WorkoutStore(initialDate: DateTime(2026, 11, 3));
      await tester.pumpWidget(HealthFlutterApp(store: store));

      // Verify iPhone 17 Pro logical dimensions
      expect(tester.getSize(find.byType(MainShell)), const Size(402, 874));

      // Tab 1: Today's workout starts collapsed cleanly; tap 풀업 to expand sets
      expect(find.text('화요일 운동 루틴'), findsOneWidget);
      expect(find.text('상체 (등)'), findsOneWidget);

      await tester.tap(find.text('풀업'));
      await tester.pumpAndSettle();
      expect(find.text('1세트'), findsOneWidget);

      // Tap first set checkmark icon -> starts rest timer & updates progress
      await tester.tap(find.byIcon(Icons.check).first);
      await tester.pump();
      expect(find.text('1/4'), findsOneWidget);
      expect(find.text('휴식 중 · 풀업'), findsOneWidget);

      // Dismiss rest timer cleanly
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pump();
      expect(find.text('휴식 중 · 풀업'), findsNothing);

      // Switch weekday via quick strip to 월요일 and back to 화요일
      await tester.tap(find.text('월').first);
      await tester.pumpAndSettle();
      expect(find.text('월요일 운동 루틴'), findsOneWidget);
      await tester.tap(find.text('화').first);
      await tester.pumpAndSettle();
      expect(find.text('화요일 운동 루틴'), findsOneWidget);

      // Load Monday routine into Tuesday
      await tester.tap(find.text('루틴 불러오기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('월요일 · 상체 (가슴)'));
      await tester.pumpAndSettle();
      // Overwriting a non-empty routine asks for confirmation first
      expect(find.text('루틴 바꾸기'), findsOneWidget);
      expect(find.textContaining('체크한 1세트의 진행 상황도 사라집니다.'), findsOneWidget);
      await tester.tap(find.text('바꾸기'));
      await tester.pumpAndSettle();
      expect(find.text('상체 (가슴)'), findsOneWidget);
      expect(find.text('벤치프레스'), findsOneWidget);

      // Tab 2: Add detailed workout log
      await tester.tap(find.text('운동 기록').last);
      await tester.pumpAndSettle();
      expect(find.text('운동 기록 추가'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, '운동 종목 입력'),
        '데드리프트',
      );
      await tester.tap(find.text('메모 추가'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, '메모 입력 (예: 마지막 세트 드롭)'),
        '허리 중립',
      );
      // Let earlier SnackBars expire so they don't cover the save button
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('기록 저장'));
      await tester.pumpAndSettle();

      // Automatically navigates to Tab 3 (기록 목록) and shows the saved entry
      expect(find.text('날짜별 기록'), findsOneWidget);
      expect(find.text('데드리프트'), findsOneWidget);
      expect(find.textContaining('허리 중립'), findsOneWidget);

      // Switch to 캘린더 view
      await tester.tap(find.text('캘린더'));
      await tester.pumpAndSettle();
      expect(find.text('2026년 11월'), findsOneWidget);

      // Open stats sheet
      await tester.tap(find.byIcon(Icons.bar_chart_rounded));
      await tester.pumpAndSettle();
      expect(find.text('운동 통계'), findsOneWidget);
      expect(find.text('누적 볼륨'), findsOneWidget);
      expect(find.text('최근 7일 세트 추이'), findsOneWidget);

      // Close stats sheet and switch to 전체 기록
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      await tester.tap(find.text('전체 기록'));
      await tester.pumpAndSettle();
      // Newest entries come first; later ones may be beyond the lazy list viewport
      expect(find.text('바벨로우'), findsOneWidget);

      // Filter by 가슴
      await tester.tap(find.widgetWithText(ChoiceChip, '가슴'));
      await tester.pumpAndSettle();
      expect(find.text('인클라인 프레스'), findsOneWidget);
      expect(find.text('데드리프트'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  test('Saving the same day routine twice does not duplicate records', () {
    final store = WorkoutStore(initialDate: DateTime(2026, 11, 3));
    final before = store.recordsForDate(DateTime(2026, 11, 3));
    final exercisesBefore =
        before.fold(0, (sum, r) => sum + r.exercises.length);
    expect(store.isRoutineSavedOnActiveDate, isFalse);

    store.toggleTodaySetCompletion(0, 0);
    expect(store.saveActiveRoutineAsRecord(), isTrue);
    expect(store.isRoutineSavedOnActiveDate, isTrue);

    int exerciseCount() => store
        .recordsForDate(DateTime(2026, 11, 3))
        .fold(0, (sum, r) => sum + r.exercises.length);
    final afterFirstSave = exerciseCount();
    expect(afterFirstSave, exercisesBefore + 1);

    expect(store.saveActiveRoutineAsRecord(), isFalse);
    expect(exerciseCount(), afterFirstSave);

    // Deleting every record on that day allows saving again
    for (final record in store.recordsForDate(DateTime(2026, 11, 3))) {
      store.deleteRecord(record.id);
    }
    expect(store.isRoutineSavedOnActiveDate, isFalse);
    expect(store.saveActiveRoutineAsRecord(), isTrue);
    expect(exerciseCount(), 1);
  });

  test('Only completed sets are saved; nothing is saved with no completed sets',
      () {
    final store = WorkoutStore(initialDate: DateTime(2026, 11, 3));
    final recordsBefore = store.records.length;
    final volumeBefore = store.totalRecordedVolume;

    // No completed sets -> nothing is recorded
    expect(store.saveActiveRoutineAsRecord(), isFalse);
    expect(store.records.length, recordsBefore);
    expect(store.totalRecordedVolume, volumeBefore);
    expect(store.isRoutineSavedOnActiveDate, isFalse);

    // Tuesday routine: 바벨로우 4 x 60kg x 10. Complete 2 of its sets only.
    store.toggleTodaySetCompletion(1, 0);
    store.toggleTodaySetCompletion(1, 1);
    expect(store.saveActiveRoutineAsRecord(), isTrue);

    final saved = store
        .recordsForDate(DateTime(2026, 11, 3))
        .expand((r) => r.exercises)
        .last;
    expect(saved.name, '바벨로우');
    expect(saved.sets, 2);
    expect(store.totalRecordedVolume, volumeBefore + 2 * 60 * 10);
  });

  testWidgets(
    'Single save button is disabled after saving the routine',
    (WidgetTester tester) async {
      final store = WorkoutStore(initialDate: DateTime(2026, 11, 3));
      await tester.pumpWidget(HealthFlutterApp(store: store));

      // With no completed sets, saving shows guidance and records nothing
      final recordsBefore = store.records.length;
      await tester.scrollUntilVisible(
        find.text('기록 저장'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('체크한 세트만 기록에 저장돼요.'), findsOneWidget);
      await tester.tap(find.text('기록 저장'));
      await tester.pump();
      expect(find.textContaining('아직 완료한 세트가 없습니다.'), findsOneWidget);
      expect(store.records.length, recordsBefore);
      expect(store.isRoutineSavedOnActiveDate, isFalse);
      // Clear the guidance SnackBar so it doesn't cover the rest timer banner
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      await tester.scrollUntilVisible(
        find.text('풀업'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('풀업'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check).first);
      await tester.pump();
      expect(find.text('휴식 중 · 풀업'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pump();
      expect(find.text('휴식 중 · 풀업'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('완료한 1세트 기록 저장'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('완료한 1세트 기록 저장'), findsOneWidget);
      await tester.tap(find.text('완료한 1세트 기록 저장'));
      await tester.pump();

      expect(find.text('오늘 운동 기록 저장 완료'), findsOneWidget);
      expect(find.text('완료한 1세트 기록 저장'), findsNothing);
      final button = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('오늘 운동 기록 저장 완료'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(button.onPressed, isNull);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'Reset to sample data asks for confirmation',
    (WidgetTester tester) async {
      final store = WorkoutStore(initialDate: DateTime(2026, 11, 3));
      store.deleteRecord(store.records.first.id);
      final countBefore = store.records.length;
      await tester.pumpWidget(HealthFlutterApp(store: store));

      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('샘플 데이터로 초기화'));
      await tester.tap(find.text('샘플 데이터로 초기화'));
      await tester.pumpAndSettle();

      // Cancel keeps data untouched
      expect(find.textContaining('되돌릴 수 없습니다'), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(store.records.length, countBefore);

      // Confirm resets
      await tester.tap(find.text('샘플 데이터로 초기화'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('초기화'));
      await tester.pumpAndSettle();
      expect(store.records.length, countBefore + 1);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'Supports routine management and record edit/delete',
    (WidgetTester tester) async {
      final store = WorkoutStore(initialDate: DateTime(2026, 11, 3));
      await tester.pumpWidget(HealthFlutterApp(store: store));

      // Open 루틴 관리 and add an exercise to Tuesday routine
      await tester.ensureVisible(find.text('루틴 관리', skipOffstage: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('루틴 관리'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, '새 운동 종목 입력'),
        '페이스풀',
      );
      await tester.tap(find.byIcon(Icons.add).last);
      await tester.pump();
      await tester.tap(find.text('루틴 저장'));
      await tester.pumpAndSettle();

      expect(find.text('페이스풀'), findsOneWidget);

      // Navigate to Tab 3 (기록 목록) and edit then delete a record
      await tester.tap(find.text('기록 목록'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('운동 기록 수정'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, '종목 추가'),
        '케이블 로우',
      );
      await tester.tap(find.byIcon(Icons.add).last);
      await tester.pump();
      await tester.tap(find.text('수정 완료'));
      await tester.pumpAndSettle();
      expect(find.text('케이블 로우'), findsOneWidget);

      // Delete first record
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(find.text('기록 삭제'), findsOneWidget);
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();
      expect(find.text('2026.11.03 (화)'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
