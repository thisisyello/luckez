import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/models/saved_lotto_number.dart';
import 'package:luckez/pages/my_numbers_page.dart';
import 'package:luckez/widgets/my_numbers/saved_lotto_number_card.dart';

void main() {
  SavedLottoNumber number(String id, int round) => SavedLottoNumber(
        id: id,
        round: round,
        numbers: [1, 2, 3, 4, 5, 6],
        createdAt: DateTime(2026, 1, 1),
      );

  Future<void> pumpPage(
    WidgetTester tester, {
    int activeRound = 3,
    List<SavedLottoNumber>? numbers,
    ValueChanged<String>? onToggle,
    ValueChanged<String>? onDelete,
  }) =>
      tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MyNumbersPage(
          activeRound: activeRound,
          savedNumbers: numbers ?? [number('first', 1), number('last', 3)],
          onTogglePurchased: (id) async {
            onToggle?.call(id);
            return true;
          },
          onDeleteSavedNumber: (id) async {
            onDelete?.call(id);
            return true;
          },
          onUpdateSavedNumbers: (_, __) async => true,
        )),
      ));

  Future<void> openPicker(WidgetTester tester, int round) async {
    await tester.tap(find.text('$round회'));
    await tester.pumpAndSettle();
  }

  testWidgets('Latest round filters cards and retains newest-first order',
      (tester) async {
    await pumpPage(tester, numbers: [
      number('old-round', 2),
      number('older', 3),
      number('newer', 3),
    ]);
    final cards = tester
        .widgetList<SavedLottoNumberCard>(find.byType(SavedLottoNumberCard));
    expect(cards.map((card) => card.savedNumber.id), ['newer', 'older']);
    expect(
        tester
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.chevron_left))
            .onPressed,
        isNull);
  });

  testWidgets('Arrows retain direction, empty state and round boundaries',
      (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('2회에 저장한 번호가 없습니다'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<SavedLottoNumberCard>(find.byType(SavedLottoNumberCard))
            .savedNumber
            .id,
        'first');
    expect(
        tester
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.chevron_right))
            .onPressed,
        isNull);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.text('2회에 저장한 번호가 없습니다'), findsOneWidget);
  });

  testWidgets('Picker rejects invalid round and accepts direct entry',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpPage(tester);
    await openPicker(tester, 3);
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('이동'));
    await tester.pumpAndSettle();
    expect(find.text('1회부터 3회까지 입력해주세요'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1');
    await tester.tap(find.text('이동'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('1회'), findsOneWidget);
    expect(
        tester
            .widget<SavedLottoNumberCard>(find.byType(SavedLottoNumberCard))
            .savedNumber
            .id,
        'first');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Picker shortcut returns to current round', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await openPicker(tester, 2);
    await tester.tap(find.text('현재 회차로 이동'));
    await tester.pumpAndSettle();
    expect(find.text('3회'), findsOneWidget);
    expect(
        tester
            .widget<SavedLottoNumberCard>(find.byType(SavedLottoNumberCard))
            .savedNumber
            .id,
        'last');
  });

  testWidgets('New active round resets selected round', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await pumpPage(tester, activeRound: 4);
    await tester.pumpAndSettle();
    expect(find.text('4회'), findsOneWidget);
    expect(find.text('4회에 저장한 번호가 없습니다'), findsOneWidget);
  });

  testWidgets('Card forwards purchase action and confirms deletion',
      (tester) async {
    final toggled = <String>[];
    final deleted = <String>[];
    await pumpPage(tester, onToggle: toggled.add, onDelete: deleted.add);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(toggled, ['last']);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(deleted, isEmpty);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(deleted, isEmpty);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(deleted, ['last']);
  });

  testWidgets('Card retains prize details and saved timestamp', (tester) async {
    await pumpPage(tester, numbers: [
      number('won', 3).copyWith(
        resultStatus: LottoResultStatus.second,
        matchCount: 5,
        isBonusMatched: true,
      )
    ]);
    expect(find.text('2등'), findsOneWidget);
    expect(find.text('5개 일치 + 보너스'), findsOneWidget);
    expect(find.text('2026.01.01 00:00 저장'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
