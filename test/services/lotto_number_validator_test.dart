import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/services/lotto_number_validator.dart';

void main() {
  const validator = LottoNumberValidator();

  test('accepts six unique in-range numbers without sorting or changing input',
      () {
    final numbers = [45, 1, 20, 3, 10, 2];
    expect(validator.validate(numbers), isNull);
    expect(numbers, [45, 1, 20, 3, 10, 2]);
  });

  for (final count in [0, 1, 5, 7]) {
    test('rejects $count numbers', () {
      expect(validator.validate(List.generate(count, (index) => index + 1)),
          LottoNumberValidationError.invalidCount);
    });
  }

  for (final value in <int?>[null, -1, 0, 46]) {
    test('rejects invalid number $value', () {
      expect(validator.validate([1, 2, 3, 4, 5, value]),
          LottoNumberValidationError.outOfRange);
    });
  }

  test('rejects duplicates', () {
    expect(validator.validate([1, 2, 3, 4, 5, 5]),
        LottoNumberValidationError.duplicate);
    expect(validator.validate([1, 1, 1, 1, 1, 1]),
        LottoNumberValidationError.duplicate);
  });

  test('reports count before range and range before duplicates', () {
    expect(validator.validate([0, 0]), LottoNumberValidationError.invalidCount);
    expect(validator.validate([0, 0, 1, 2, 3, 4]),
        LottoNumberValidationError.outOfRange);
  });

  test('accepts valid bonus number at both range boundaries', () {
    expect(validator.validateBonusNumber(1, [2, 3, 4, 5, 6, 7]), isNull);
    expect(validator.validateBonusNumber(45, [1, 2, 3, 4, 5, 6]), isNull);
  });

  for (final value in <int?>[null, -1, 0, 46]) {
    test('rejects invalid bonus number $value', () {
      expect(validator.validateBonusNumber(value, [1, 2, 3, 4, 5, 6]),
          LottoNumberValidationError.invalidBonusNumber);
    });
  }

  test('rejects bonus number contained in main numbers', () {
    expect(validator.validateBonusNumber(3, [1, 2, 3, 4, 5, 6]),
        LottoNumberValidationError.duplicateBonusNumber);
  });
}
