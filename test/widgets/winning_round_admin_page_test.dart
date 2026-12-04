import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/pages/winning_round_admin_page.dart';

void main() {
  Future<void> openPage(
    WidgetTester tester, {
    bool registered = false,
    required Future<void> Function(LottoWinningRound) onSubmit,
  }) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => WinningRoundAdminPage(
                        initialRound: 100,
                        isRoundRegistered: (_) => registered,
                        onSubmit: onSubmit,
                      ),
                    )),
                    child: const Text('open'),
                  ),
                ))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '6, 5, 4, 3, 2, 1');
    await tester.enterText(find.byType(TextField).at(2), '7');
    await tester.enterText(find.byType(TextField).at(3), '2026.08.22');
    await tester.ensureVisible(find.text('등록하기'));
  }

  for (final input in [
    (index: 1, value: '-1 2 3 4 5 6', error: '번호는 1부터 45까지만 입력할 수 있어요'),
    (index: 1, value: '1.5 2 3 4 5 6', error: '당첨번호는 쉼표나 공백으로 구분한 정수로 입력해주세요'),
    (
      index: 3,
      value: '2026.02.30',
      error: '실제 존재하는 추첨일을 2026.08.22 형식으로 입력해주세요'
    ),
  ]) {
    testWidgets('Invalid input is reported without submitting: ${input.value}',
        (tester) async {
      var calls = 0;
      await openPage(tester, onSubmit: (_) async {
        calls++;
      });
      await tester.enterText(
          find.byType(TextField).at(input.index), input.value);
      await tester.tap(find.text('등록하기'));
      await tester.pumpAndSettle();
      expect(find.text(input.error), findsOneWidget);
      expect(calls, 0);
      expect(
          tester
              .widget<TextField>(find.byType(TextField).at(input.index))
              .controller!
              .text,
          input.value);
    });
  }

  testWidgets('Valid new round submits sorted model and closes page',
      (tester) async {
    LottoWinningRound? saved;
    await openPage(tester, onSubmit: (round) async {
      saved = round;
    });
    await tester.tap(find.text('등록하기'));
    await tester.pumpAndSettle();
    expect(saved?.round, 100);
    expect(saved?.numbers, [1, 2, 3, 4, 5, 6]);
    expect(saved?.drawDate, DateTime(2026, 8, 22));
    expect(find.byType(WinningRoundAdminPage), findsNothing);
  });

  testWidgets(
      'Existing round asks once, allows cancel, then submits on confirmation',
      (tester) async {
    var calls = 0;
    await openPage(tester, registered: true, onSubmit: (_) async {
      calls++;
    });
    final submit = tester
        .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '등록하기'))
        .onPressed!;
    submit();
    submit();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('100회는 이미 등록되어 있어요'), findsOneWidget);
    expect(calls, 0);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(find.byType(WinningRoundAdminPage), findsOneWidget);
    await tester.tap(find.text('등록하기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('수정하기'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.byType(WinningRoundAdminPage), findsNothing);
  });

  testWidgets(
      'Submission locks inputs and permits retry with preserved values on failure',
      (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await openPage(tester, onSubmit: (_) {
      calls++;
      return calls == 1 ? pending.future : Future<void>.value();
    });
    final submit = tester
        .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '등록하기'))
        .onPressed!;
    submit();
    submit();
    await tester.pump();
    expect(calls, 1);
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.enabled, isFalse);
    }
    pending.completeError(StateError('failed'));
    await tester.pumpAndSettle();
    expect(find.text('당첨번호 등록에 실패했어요'), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        '6, 5, 4, 3, 2, 1');
    await tester.tap(find.text('등록하기'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(WinningRoundAdminPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Late completion after leaving page does not update disposed state',
      (tester) async {
    final pending = Completer<void>();
    await openPage(tester, onSubmit: (_) => pending.future);
    await tester.tap(find.text('등록하기'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
