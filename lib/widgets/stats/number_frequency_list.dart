import 'package:flutter/material.dart';
import 'package:luckez/models/lotto_number_frequency.dart';
import 'package:luckez/models/lotto_statistics.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';
import 'package:luckez/widgets/stats/frequency_summary_card.dart';

class NumberFrequencyList extends StatelessWidget {
  const NumberFrequencyList({
    super.key,
    required this.statistics,
  });

  final LottoStatistics statistics;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
      itemCount: statistics.frequencies.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return FrequencySummaryCard(statistics: statistics);
        }

        return _NumberFrequencyCard(
          frequency: statistics.frequencies[index - 1],
        );
      },
    );
  }
}

class _NumberFrequencyCard extends StatelessWidget {
  const _NumberFrequencyCard({
    required this.frequency,
  });

  final LottoNumberFrequency frequency;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${frequency.rank}',
              style: const TextStyle(
                color: greyColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _NumberBadge(number: frequency.number),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${frequency.number}번',
                      style: const TextStyle(
                        color: blackColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${frequency.count}회 · ${frequency.occurrencePercent.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: blackColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: frequency.relativeFrequency,
                    minHeight: 7,
                    backgroundColor: const Color(0xffEFEFF1),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      getTextColor(frequency.number),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _averageDiffLabel(frequency.averageDiff),
                  style: const TextStyle(
                    color: greyColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _averageDiffLabel(double diff) {
    if (diff.abs() < 0.05) {
      return '평균과 비슷해요';
    }

    final sign = diff > 0 ? '+' : '-';
    return '평균보다 $sign${diff.abs().toStringAsFixed(1)}회';
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: getTextColor(number),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: const TextStyle(
          color: whiteColor,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
