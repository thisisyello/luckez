import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/saved_lotto_number.dart';
import 'package:luckez/pages/lotto_draw_page.dart';
import 'package:luckez/widgets/lotto_ball.dart';
import 'package:luckez/widgets/my_numbers/edit_saved_numbers_dialog.dart';
import 'package:luckez/widgets/my_numbers/saved_lotto_number_card.dart';

void main() {
  Widget home(Future<bool> Function(List<int>) save) => MaterialApp(
        home: Scaffold(
            body: LottoDrawPage(savedNumbersCount: 0, onSaveNumbers: save)),
      );

  SavedLottoNumberCard card({
    String id = 'saved',
    Future<bool> Function()? toggle,
    Future<bool> Function(List<int>)? update,
    Future<bool> Function()? delete,
  }) =>
      SavedLottoNumberCard(
        key: ValueKey(id),
        savedNumber: SavedLottoNumber(
          id: id,
          numbers: [1, 2, 3, 4, 5, 6],
          round: 100,
          createdAt: DateTime(2026, 1, 1),
        ),
        onTogglePurchased: toggle ?? () async => true,
        onUpdateNumbers: update ?? (_) async => true,
        onDelete: delete ?? () async => true,
      );

  Future<void> pumpCard(WidgetTester tester, SavedLottoNumberCard child) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

  void expectLocked(WidgetTester tester, Finder parent) {
    expect(find.descendant(of: parent, matching: find.byType(Checkbox)),
        findsNothing);
    for (final button in tester.widgetList<IconButton>(
      find.descendant(of: parent, matching: find.byType(IconButton)),
    )) {
      expect(button.onPressed, isNull);
    }
  }

  for (final success in [true, false]) {
    testWidgets('Home blocks duplicate save and redraw until result $success',
        (tester) async {
      final pending = Completer<bool>();
      var calls = 0;
      await tester.pumpWidget(home((numbers) {
        calls++;
        return pending.future;
      }));
      final before = tester
          .widgetList<LottoBall>(find.byType(LottoBall))
          .map((ball) => ball.number)
          .toList();
      final submit = tester
          .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '저장하기'))
          .onPressed!;
      submit();
      submit();
      await tester.pump();
      expect(calls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
          tester
              .widget<OutlinedButton>(
                  find.widgetWithText(OutlinedButton, '다시 뽑기'))
              .onPressed,
          isNull);
      expect(
          tester
              .widgetList<LottoBall>(find.byType(LottoBall))
              .map((ball) => ball.number),
          before);
      pending.complete(success);
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
          tester
              .widget<ElevatedButton>(
                  find.widgetWithText(ElevatedButton, '저장하기'))
              .onPressed,
          isNotNull);
    });
  }

  testWidgets('Unexpected save failure restores controls and reports error',
      (tester) async {
    await tester.pumpWidget(home((_) async => throw StateError('save failed')));
    await tester.tap(find.text('저장하기'));
    await tester.pumpAndSettle();
    expect(find.text('번호 저장에 실패했어요'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Purchase action locks only its own card and ignores duplicate calls',
      (tester) async {
    final pending = Completer<bool>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: [
      card(toggle: () {
        calls++;
        return pending.future;
      }),
      card(id: 'other'),
    ]))));
    final first = find.byKey(const ValueKey('saved'));
    final toggle = tester
        .widget<Checkbox>(
            find.descendant(of: first, matching: find.byType(Checkbox)))
        .onChanged!;
    toggle(true);
    toggle(true);
    await tester.pump();
    expect(calls, 1);
    expectLocked(tester, first);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('other')),
            matching: find.byType(Checkbox)),
        findsOneWidget);
    pending.complete(false);
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Purchase exception releases card lock', (tester) async {
    await pumpCard(
        tester, card(toggle: () async => throw StateError('failed')));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('요청 처리에 실패했어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Edit retains values on failure and closes only after successful retry',
      (tester) async {
    final first = Completer<bool>();
    final second = Completer<bool>();
    var calls = 0;
    List<int>? submitted;
    await pumpCard(tester, card(update: (numbers) {
      submitted = numbers;
      calls++;
      return calls == 1 ? first.future : second.future;
    }));
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '45');
    final submit = tester
        .widget<TextButton>(find.widgetWithText(TextButton, '저장'))
        .onPressed!;
    submit();
    submit();
    await tester.pump();
    expect(calls, 1);
    expect(submitted, [2, 3, 4, 5, 6, 45]);
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.enabled, isFalse);
    }
    expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '취소'))
            .onPressed,
        isNull);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(EditSavedNumbersDialog), findsOneWidget);
    first.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('번호 수정에 실패했어요. 다시 시도해주세요'), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '45');
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.text('저장'));
    await tester.pump();
    expect(calls, 2);
    second.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(Checkbox), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Edit callback exception displays one inline error',
      (tester) async {
    await pumpCard(
        tester, card(update: (_) async => throw StateError('failed')));
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('번호 수정에 실패했어요. 다시 시도해주세요'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Delete locks card until completion and releases it after failure',
      (tester) async {
    final pending = Completer<bool>();
    var calls = 0;
    await pumpCard(tester, card(delete: () {
      calls++;
      return pending.future;
    }));
    final showDelete = tester
        .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.delete_outline))
        .onPressed!;
    showDelete();
    showDelete();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('삭제'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(calls, 1);
    expectLocked(tester, find.byType(SavedLottoNumberCard));
    pending.complete(false);
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsOneWidget);
    expect(
        tester
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.delete_outline))
            .onPressed,
        isNotNull);
  });

  testWidgets('Home safely ignores a request completed after disposal',
      (tester) async {
    final pending = Completer<bool>();
    await tester.pumpWidget(home((_) => pending.future));
    await tester.tap(find.text('저장하기'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Edit safely ignores a request completed after disposal',
      (tester) async {
    final pending = Completer<bool>();
    await pumpCard(tester, card(update: (_) => pending.future));
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
