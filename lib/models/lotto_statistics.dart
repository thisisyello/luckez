import 'package:luckez/models/lotto_number_frequency.dart';

class LottoStatistics {
  LottoStatistics({
    required List<LottoNumberFrequency> frequencies,
    required this.roundCount,
    required this.includeBonusNumber,
    required this.averageCount,
    required this.maxCount,
    required this.mostFrequent,
    required this.leastFrequent,
  }) : frequencies = List.unmodifiable(frequencies);

  final List<LottoNumberFrequency> frequencies;
  final int roundCount;
  final bool includeBonusNumber;
  final double averageCount;
  final int maxCount;
  final LottoNumberFrequency? mostFrequent;
  final LottoNumberFrequency? leastFrequent;
}
