import 'package:luckez/models/lotto_number_frequency.dart';
import 'package:luckez/models/lotto_statistics.dart';
import 'package:luckez/models/lotto_winning_round.dart';

class LottoStatisticsService {
  const LottoStatisticsService();

  LottoStatistics calculateStatistics({
    required List<LottoWinningRound> rounds,
    required bool includeBonusNumber,
  }) {
    final counts = <int, int>{
      for (var number = 1; number <= 45; number++) number: 0,
    };

    for (final round in rounds) {
      for (final number in round.numbers) {
        counts[number] = counts[number]! + 1;
      }

      if (includeBonusNumber) {
        counts[round.bonusNumber] = counts[round.bonusNumber]! + 1;
      }
    }

    final sortedEntries = counts.entries.toList()
      ..sort((a, b) {
        final countCompare = b.value.compareTo(a.value);
        if (countCompare != 0) {
          return countCompare;
        }

        return a.key.compareTo(b.key);
      });

    final roundCount = rounds.length;
    final maxCount = sortedEntries.first.value;
    final averageCount =
        counts.values.fold<int>(0, (sum, count) => sum + count) / counts.length;
    final frequencies = [
      for (var index = 0; index < sortedEntries.length; index++)
        LottoNumberFrequency(
          number: sortedEntries[index].key,
          count: sortedEntries[index].value,
          rank: index + 1,
          occurrencePercent: roundCount == 0
              ? 0.0
              : sortedEntries[index].value / roundCount * 100,
          relativeFrequency:
              maxCount == 0 ? 0.0 : sortedEntries[index].value / maxCount,
          averageDiff: sortedEntries[index].value - averageCount,
        ),
    ];
    return LottoStatistics(
      frequencies: frequencies,
      roundCount: roundCount,
      includeBonusNumber: includeBonusNumber,
      averageCount: averageCount,
      maxCount: maxCount,
      mostFrequent: roundCount == 0 ? null : frequencies.first,
      leastFrequent: roundCount == 0 ? null : frequencies.last,
    );
  }
}
