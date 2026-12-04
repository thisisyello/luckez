class LottoNumberFrequency {
  const LottoNumberFrequency({
    required this.number,
    required this.count,
    required this.rank,
    required this.occurrencePercent,
    required this.relativeFrequency,
    required this.averageDiff,
  });

  final int number;
  final int count;
  final int rank;
  // Percentage of analyzed rounds, not a prediction of winning probability.
  final double occurrencePercent;
  final double relativeFrequency;
  final double averageDiff;
}
