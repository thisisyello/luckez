import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/services/winning_round_input_parser.dart';

void main() {
  const parser = WinningRoundInputParser();

  LottoWinningRound parse({
    String round = '100',
    String numbers = '1,2,3,4,5,6',
    String bonus = '7',
    String date = '2026.08.22',
  }) =>
      parser.parse(
        roundText: round,
        numbersText: numbers,
        bonusNumberText: bonus,
        drawDateText: date,
      );

  Matcher failsWith(WinningRoundInputError error) => throwsA(
        isA<WinningRoundInputException>()
            .having((exception) => exception.error, 'error', error),
      );

  for (final numbers in [
    '45, 1, 20, 3, 10, 2',
    '45 1 20 3 10 2',
    ' 45,1\t20\n3,10 2 ',
  ]) {
    test('Accepts supported separators and produces sorted model: $numbers',
        () {
      final result = parse(
          round: ' 100 ', numbers: numbers, bonus: ' 7 ', date: ' 2026.08.22 ');
      expect(result.round, 100);
      expect(result.numbers, [1, 2, 3, 10, 20, 45]);
      expect(result.bonusNumber, 7);
      expect(result.drawDate, DateTime(2026, 8, 22));
    });
  }

  for (final round in ['', '0', '-1', 'abc', '1.5', '0x10']) {
    test('Rejects invalid round "$round"', () {
      expect(() => parse(round: round),
          failsWith(WinningRoundInputError.invalidRound));
    });
  }

  for (final numbers in ['', '1 2 3 4 5', '1 2 3 4 5 6 7']) {
    test('Rejects incorrect number count "$numbers"', () {
      expect(() => parse(numbers: numbers),
          failsWith(WinningRoundInputError.invalidNumberCount));
    });
  }

  for (final numbers in [
    '1.5 2 3 4 5 6',
    'a1 2 3 4 5 6',
    '1/2 2 3 4 5 6',
    '0x10 2 3 4 5 6',
    '99999999999999999999999999999999999999999 2 3 4 5 6'
  ]) {
    test('Rejects malformed numbers without removing characters: $numbers', () {
      expect(() => parse(numbers: numbers),
          failsWith(WinningRoundInputError.invalidNumberFormat));
    });
  }

  for (final numbers in ['-1 2 3 4 5 6', '0 2 3 4 5 6', '46 2 3 4 5 6']) {
    test('Rejects out-of-range numbers including negatives: $numbers', () {
      expect(() => parse(numbers: numbers),
          failsWith(WinningRoundInputError.numberOutOfRange));
    });
  }

  test('Rejects duplicate main numbers', () {
    expect(() => parse(numbers: '1 2 3 4 5 5'),
        failsWith(WinningRoundInputError.duplicateNumbers));
  });

  for (final bonus in ['', '0', '-1', '46', 'a', '1.5', '0x10']) {
    test('Rejects invalid bonus "$bonus"', () {
      expect(() => parse(bonus: bonus),
          failsWith(WinningRoundInputError.invalidBonusNumber));
    });
  }

  test('Rejects bonus contained in main numbers', () {
    expect(() => parse(bonus: '3'),
        failsWith(WinningRoundInputError.duplicateBonusNumber));
  });

  for (final date in [
    '',
    '2026.02.30',
    '2026.02.29',
    '1900.02.29',
    '2026.13.01',
    '2026.00.01',
    '2026.01.00',
    '2026.04.31',
    '0000.01.01',
    '2026/08/22',
    '2026.08-22',
    '2026.08.22abc'
  ]) {
    test('Rejects invalid date "$date" instead of normalizing it', () {
      expect(() => parse(date: date),
          failsWith(WinningRoundInputError.invalidDrawDate));
    });
  }

  for (final date in ['2024.02.29', '2000-02-29']) {
    test('Accepts valid leap date $date', () {
      expect(parse(date: date).drawDate?.month, 2);
      expect(parse(date: date).drawDate?.day, 29);
    });
  }

  test('Accepts one-digit month and day in supported formats', () {
    expect(parse(date: '2026.8.2').drawDate, DateTime(2026, 8, 2));
    expect(parse(date: '2026-8-2').drawDate, DateTime(2026, 8, 2));
  });

  test('Returns independent models for subsequent calls', () {
    final first = parse();
    final second = parse(numbers: '8 9 10 11 12 13', bonus: '14');
    expect(first.numbers, [1, 2, 3, 4, 5, 6]);
    expect(second.numbers, [8, 9, 10, 11, 12, 13]);
    expect(identical(first.numbers, second.numbers), isFalse);
  });
}
