import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/services/lotto_number_validator.dart';

enum WinningRoundInputError {
  invalidRound,
  invalidNumberCount,
  invalidNumberFormat,
  numberOutOfRange,
  duplicateNumbers,
  invalidBonusNumber,
  duplicateBonusNumber,
  invalidDrawDate,
}

class WinningRoundInputException implements Exception {
  const WinningRoundInputException(this.error);

  final WinningRoundInputError error;
}

class WinningRoundInputParser {
  const WinningRoundInputParser();

  static const _numberValidator = LottoNumberValidator();

  LottoWinningRound parse({
    required String roundText,
    required String numbersText,
    required String bonusNumberText,
    required String drawDateText,
  }) {
    final round = int.tryParse(roundText.trim(), radix: 10);
    if (round == null || round <= 0) {
      throw const WinningRoundInputException(
          WinningRoundInputError.invalidRound);
    }

    final parts = numbersText
        .trim()
        .split(RegExp(r'[\s,]+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length != LottoNumberValidator.numberCount) {
      throw const WinningRoundInputException(
          WinningRoundInputError.invalidNumberCount);
    }
    final parsed = parts.map((part) => int.tryParse(part, radix: 10)).toList();
    if (parsed.any((number) => number == null)) {
      throw const WinningRoundInputException(
          WinningRoundInputError.invalidNumberFormat);
    }
    final numbers = parsed.map((number) => number!).toList();
    final numberError = _numberValidator.validate(numbers);
    if (numberError != null) {
      throw WinningRoundInputException(switch (numberError) {
        LottoNumberValidationError.invalidCount =>
          WinningRoundInputError.invalidNumberCount,
        LottoNumberValidationError.outOfRange =>
          WinningRoundInputError.numberOutOfRange,
        LottoNumberValidationError.duplicate =>
          WinningRoundInputError.duplicateNumbers,
        _ => throw StateError('Unexpected main number validation error.'),
      });
    }

    final bonusNumber = int.tryParse(bonusNumberText.trim(), radix: 10);
    final bonusError =
        _numberValidator.validateBonusNumber(bonusNumber, numbers);
    if (bonusError != null) {
      throw WinningRoundInputException(switch (bonusError) {
        LottoNumberValidationError.invalidBonusNumber =>
          WinningRoundInputError.invalidBonusNumber,
        LottoNumberValidationError.duplicateBonusNumber =>
          WinningRoundInputError.duplicateBonusNumber,
        _ => throw StateError('Unexpected bonus number validation error.'),
      });
    }

    final drawDate = _parseDate(drawDateText.trim());
    if (drawDate == null) {
      throw const WinningRoundInputException(
          WinningRoundInputError.invalidDrawDate);
    }

    return LottoWinningRound(
      round: round,
      numbers: numbers..sort(),
      bonusNumber: bonusNumber!,
      drawDate: drawDate,
    );
  }

  DateTime? _parseDate(String value) {
    final match =
        RegExp(r'^(\d{4})([-.])(\d{1,2})\2(\d{1,2})$').firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(3)!);
    final day = int.parse(match.group(4)!);
    if (year < 1) return null;
    final date = DateTime(year, month, day);
    // DateTime이 잘못된 월·일을 자동 보정했는지 원래 입력과 비교합니다.
    return date.year == year && date.month == month && date.day == day
        ? date
        : null;
  }
}
