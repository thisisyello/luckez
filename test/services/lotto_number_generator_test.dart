import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/services/lotto_number_generator.dart';
import 'package:luckez/services/lotto_number_validator.dart';

void main() {
  test('Generates six sorted unique numbers within the valid range', () {
    final generator = LottoNumberGenerator(random: Random(42));
    const validator = LottoNumberValidator();
    for (var i = 0; i < 200; i++) {
      final numbers = generator.generate();
      expect(validator.validate(numbers), isNull);
      expect(numbers, List<int>.of(numbers)..sort());
    }
  });

  test('Retries duplicates and includes both range boundaries', () {
    final random = _SequenceRandom([44, 0, 44, 1, 0, 2, 3, 4]);
    final generator = LottoNumberGenerator(random: random);
    expect(generator.generate(), [1, 2, 3, 4, 5, 45]);
    expect(random.calls, 8);
  });

  test('Returns a new list and does not change previous results', () {
    final generator = LottoNumberGenerator(
      random: _SequenceRandom([5, 4, 3, 2, 1, 0, 11, 10, 9, 8, 7, 6]),
    );
    final first = generator.generate();
    final second = generator.generate();
    expect(first, [1, 2, 3, 4, 5, 6]);
    expect(second, [7, 8, 9, 10, 11, 12]);
    expect(identical(first, second), isFalse);
    first.clear();
    expect(second, [7, 8, 9, 10, 11, 12]);
  });

  test('Injected seeded random makes generation reproducible', () {
    final first = LottoNumberGenerator(random: Random(100));
    final second = LottoNumberGenerator(random: Random(100));
    for (var i = 0; i < 10; i++) {
      expect(first.generate(), second.generate());
    }
  });

  test('Can generate using the default random source', () {
    const validator = LottoNumberValidator();
    expect(validator.validate(LottoNumberGenerator().generate()), isNull);
  });
}

class _SequenceRandom implements Random {
  _SequenceRandom(this.values);

  final List<int> values;
  int calls = 0;

  @override
  int nextInt(int max) {
    expect(max, 45);
    return values[calls++];
  }

  @override
  bool nextBool() => throw UnsupportedError('Only nextInt is expected.');

  @override
  double nextDouble() => throw UnsupportedError('Only nextInt is expected.');
}
