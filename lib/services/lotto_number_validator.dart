enum LottoNumberValidationError {
  invalidCount,
  outOfRange,
  duplicate,
  invalidBonusNumber,
  duplicateBonusNumber,
}

class LottoNumberValidator {
  const LottoNumberValidator();

  static const numberCount = 6;
  static const minNumber = 1;
  static const maxNumber = 45;

  LottoNumberValidationError? validate(List<int?> numbers) {
    if (numbers.length != numberCount) {
      return LottoNumberValidationError.invalidCount;
    }
    if (numbers.any((number) =>
        number == null || number < minNumber || number > maxNumber)) {
      return LottoNumberValidationError.outOfRange;
    }
    if (numbers.toSet().length != numberCount) {
      return LottoNumberValidationError.duplicate;
    }
    return null;
  }

  LottoNumberValidationError? validateBonusNumber(
    int? bonusNumber,
    List<int> numbers,
  ) {
    if (bonusNumber == null ||
        bonusNumber < minNumber ||
        bonusNumber > maxNumber) {
      return LottoNumberValidationError.invalidBonusNumber;
    }
    if (numbers.contains(bonusNumber)) {
      return LottoNumberValidationError.duplicateBonusNumber;
    }
    return null;
  }
}
