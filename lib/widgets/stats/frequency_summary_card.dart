import 'package:flutter/material.dart';
import 'package:luckez/models/lotto_number_frequency.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';

class FrequencySummaryCard extends StatelessWidget {
  const FrequencySummaryCard({
    super.key,
    required this.frequencies,
    required this.roundCount,
    required this.averageCount,
    required this.includeBonusNumber,
  });

  final List<LottoNumberFrequency> frequencies;
  final int roundCount;
  final double averageCount;
  final bool includeBonusNumber;

  @override
  Widget build(BuildContext context) {
    final mostFrequent = frequencies.first;
    final leastFrequent = frequencies.last;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '출현 요약',
            style: TextStyle(
              color: blackColor,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: '분석 회차',
                  value: '$roundCount회',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryMetric(
                  label: '평균 출현',
                  value: '${averageCount.toStringAsFixed(1)}회',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: '최다 출현',
                  value: '${mostFrequent.number}번 · ${mostFrequent.count}회',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryMetric(
                  label: '최소 출현',
                  value: '${leastFrequent.number}번 · ${leastFrequent.count}회',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: greyColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: blackColor,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
