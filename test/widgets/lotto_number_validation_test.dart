import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/saved_lotto_number.dart';
import 'package:luckez/pages/my_numbers_page.dart';
import 'package:luckez/pages/winning_round_admin_page.dart';

void main() {
  Future<void> openEdit(
    WidgetTester tester, {
    required void Function(String, List<int>) onUpdate,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: MyNumbersPage(
        savedNumbers: [
          SavedLottoNumber(
            id: 'saved',
            numbers: [1, 2, 3, 4, 5, 6],
            createdAt: DateTime(2026, 1, 1),
            round: 100,
          )
        ],
        activeRound: 100,
        onTogglePurchased: (_) async => true,
        onDeleteSavedNumber: (_) async => true,
        onUpdateSavedNumbers: (id, numbers) async {
          onUpdate(id, numbers);
          return true;
        },
      )),
    ));
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
  }

  for (final invalid in ['', '0', '46', '2']) {
    testWidgets('Edit rejects "$invalid" and retains existing error guidance',
        (tester) async {
      var writes = 0;
      await openEdit(tester, onUpdate: (_, __) => writes++);
      await tester.enterText(find.byType(TextField).first, invalid);
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();
      expect(
          find.text(
              invalid == '2' ? '중복되지 않는 번호 6개를 입력해주세요' : '번호는 1부터 45까지 입력해주세요'),
          findsOneWidget);
      expect(writes, 0);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  }

  testWidgets('Valid edited numbers are returned sorted', (tester) async {
    List<int>? saved;
    await openEdit(tester, onUpdate: (id, numbers) {
      expect(id, 'saved');
      saved = numbers;
    });
    final inputs = [45, 1, 20, 3, 10, 2];
    for (var i = 0; i < inputs.length; i++) {
      await tester.enterText(find.byType(TextField).at(i), '${inputs[i]}');
    }
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(saved, [1, 2, 3, 10, 20, 45]);
    expect(find.byType(AlertDialog), findsNothing);
  });

  for (final data in [
    (numbers: '1,2,3,4,5', bonus: '7', error: '당첨번호는 6개를 입력해주세요'),
    (numbers: '0,2,3,4,5,6', bonus: '7', error: '번호는 1부터 45까지만 입력할 수 있어요'),
    (numbers: '1,2,3,4,5,5', bonus: '7', error: '당첨번호에 중복이 있어요'),
    (numbers: '1,2,3,4,5,6', bonus: '46', error: '보너스 번호를 확인해주세요'),
    (numbers: '1,2,3,4,5,6', bonus: '3', error: '보너스 번호가 당첨번호와 중복돼요'),
  ]) {
    testWidgets('Admin validation preserves message: ${data.error}',
        (tester) async {
      var writes = 0;
      await tester.pumpWidget(MaterialApp(
        home: WinningRoundAdminPage(
          initialRound: 100,
          isRoundRegistered: (_) => false,
          onSubmit: (_) async {
            writes++;
          },
        ),
      ));
      await tester.enterText(find.byType(TextField).at(1), data.numbers);
      await tester.enterText(find.byType(TextField).at(2), data.bonus);
      await tester.ensureVisible(find.text('등록하기'));
      await tester.tap(find.text('등록하기'));
      await tester.pumpAndSettle();
      expect(find.text(data.error), findsOneWidget);
      expect(writes, 0);
    });
  }
}
