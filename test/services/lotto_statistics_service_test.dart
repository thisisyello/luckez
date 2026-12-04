import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/services/lotto_statistics_service.dart';

void main() {
  const service = LottoStatisticsService();
  const rounds = [
    LottoWinningRound(round: 1, numbers: [1, 2, 3, 4, 5, 6], bonusNumber: 7),
    LottoWinningRound(round: 2, numbers: [1, 2, 8, 9, 10, 45], bonusNumber: 3),
  ];

  for (final includeBonus in [false, true]) {
    test('Summary uses all 45 numbers (bonus: $includeBonus)', () {
      final result = service.calculateStatistics(
        rounds: rounds,
        includeBonusNumber: includeBonus,
      );
      expect(result.roundCount, 2);
      expect(result.includeBonusNumber, includeBonus);
      expect(result.maxCount, 2);
      expect(
          result.averageCount, closeTo((includeBonus ? 14 : 12) / 45, 1e-10));
      expect(result.mostFrequent?.number, 1);
      expect(result.mostFrequent?.count, 2);
      expect(result.leastFrequent?.number, 44);
      expect(result.leastFrequent?.count, 0);
      expect(() => result.frequencies.clear(), throwsUnsupportedError);
    });

    test('Empty summary and metrics are safe (bonus: $includeBonus)', () {
      final result = service.calculateStatistics(
        rounds: [],
        includeBonusNumber: includeBonus,
      );
      expect(result.roundCount, 0);
      expect(result.averageCount, 0);
      expect(result.maxCount, 0);
      expect(result.mostFrequent, isNull);
      expect(result.leastFrequent, isNull);
      expect(result.frequencies, hasLength(45));
      for (final entry in result.frequencies) {
        expect(entry.occurrencePercent, 0);
        expect(entry.relativeFrequency, 0);
        expect(entry.averageDiff, 0);
      }
    });
  }

  test('Per-number metrics use distinct percentage and bar denominators', () {
    final result =
        service.calculateStatistics(rounds: rounds, includeBonusNumber: false);
    final highest = result.frequencies.first;
    final partial = result.frequencies.singleWhere((item) => item.number == 3);
    final absent = result.frequencies.singleWhere((item) => item.number == 7);
    expect(highest.occurrencePercent, 100);
    expect(highest.relativeFrequency, 1);
    expect(highest.averageDiff, closeTo(2 - 12 / 45, 1e-10));
    expect(partial.occurrencePercent, 50);
    expect(partial.relativeFrequency, 0.5);
    expect(partial.averageDiff, closeTo(1 - 12 / 45, 1e-10));
    expect(absent.occurrencePercent, 0);
    expect(absent.relativeFrequency, 0);
    expect(absent.averageDiff, closeTo(-12 / 45, 1e-10));
  });

  test('Bonus changes both per-number count and average difference', () {
    final result =
        service.calculateStatistics(rounds: rounds, includeBonusNumber: true);
    final bonus = result.frequencies.singleWhere((item) => item.number == 3);
    expect(bonus.count, 2);
    expect(bonus.occurrencePercent, 100);
    expect(bonus.relativeFrequency, 1);
    expect(bonus.averageDiff, closeTo(2 - 14 / 45, 1e-10));
  });

  test(
      'Tied counts retain number ordering and produce zero average differences',
      () {
    final balancedRounds = List.generate(
        45,
        (index) => LottoWinningRound(
              round: index + 1,
              numbers: List.generate(6, (offset) => (index + offset) % 45 + 1),
              bonusNumber: (index + 6) % 45 + 1,
            ));
    final result = service.calculateStatistics(
        rounds: balancedRounds, includeBonusNumber: false);
    expect(result.averageCount, 6);
    expect(result.mostFrequent?.number, 1);
    expect(result.leastFrequent?.number, 45);
    for (final entry in result.frequencies) {
      expect(entry.count, 6);
      expect(entry.averageDiff, 0);
      expect(entry.relativeFrequency, 1);
      expect(entry.occurrencePercent, closeTo(6 / 45 * 100, 1e-10));
    }
  });

  test('Excludes bonus and counts all 45 numbers', () {
    final result = service
        .calculateStatistics(
          rounds: rounds,
          includeBonusNumber: false,
        )
        .frequencies;
    final counts = {for (final entry in result) entry.number: entry.count};
    expect(result.length, 45);
    expect(counts.keys, containsAll(List.generate(45, (i) => i + 1)));
    expect(counts[1], 2);
    expect(counts[2], 2);
    expect(counts[3], 1);
    expect(counts[7], 0);
    expect(counts[45], 1);
    expect(counts[44], 0);
    expect(result.fold<int>(0, (total, entry) => total + entry.count), 12);
  });

  test('Includes bonus once per round and updates ranking', () {
    final result = service
        .calculateStatistics(
          rounds: rounds,
          includeBonusNumber: true,
        )
        .frequencies;
    final counts = {for (final entry in result) entry.number: entry.count};
    expect(counts[3], 2);
    expect(counts[7], 1);
    expect(counts[1], 2);
    expect(result.take(3).map((entry) => entry.number), [1, 2, 3]);
    expect(result.fold<int>(0, (total, entry) => total + entry.count), 14);
  });

  test('Sorts by count descending then number ascending with sequential ranks',
      () {
    final result = service
        .calculateStatistics(
          rounds: rounds,
          includeBonusNumber: false,
        )
        .frequencies;
    expect(result.take(11).map((entry) => entry.number),
        [1, 2, 3, 4, 5, 6, 8, 9, 10, 45, 7]);
    expect(result.map((entry) => entry.rank), List.generate(45, (i) => i + 1));
  });

  for (final includeBonus in [false, true]) {
    test('Empty rounds return zero counts (bonus: $includeBonus)', () {
      final result = service.calculateStatistics(
        rounds: [],
        includeBonusNumber: includeBonus,
      ).frequencies;
      expect(result.length, 45);
      expect(
          result.map((entry) => entry.number), List.generate(45, (i) => i + 1));
      expect(result.every((entry) => entry.count == 0), isTrue);
      expect(
          result.map((entry) => entry.rank), List.generate(45, (i) => i + 1));
    });
  }

  test('Round order does not change frequency results', () {
    final forward = service
        .calculateStatistics(
          rounds: rounds,
          includeBonusNumber: true,
        )
        .frequencies;
    final reverse = service
        .calculateStatistics(
          rounds: rounds.reversed.toList(),
          includeBonusNumber: true,
        )
        .frequencies;
    expect(reverse.map((entry) => (entry.number, entry.count, entry.rank)),
        forward.map((entry) => (entry.number, entry.count, entry.rank)));
  });
}
