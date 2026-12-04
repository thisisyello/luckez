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
  // 분석 회차 중 해당 번호가 출현한 비율이며, 당첨 확률을 예측하는 값은 아닙니다.
  final double occurrencePercent;
  final double relativeFrequency;
  final double averageDiff;
}
