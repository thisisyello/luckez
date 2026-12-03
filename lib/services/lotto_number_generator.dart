import 'dart:math';

import 'package:luckez/services/lotto_number_validator.dart';

class LottoNumberGenerator {
  LottoNumberGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  List<int> generate() {
    final numbers = <int>{};
    while (numbers.length < LottoNumberValidator.numberCount) {
      numbers.add(_random.nextInt(
            LottoNumberValidator.maxNumber - LottoNumberValidator.minNumber + 1,
          ) +
          LottoNumberValidator.minNumber);
    }
    return numbers.toList()..sort();
  }
}
