import 'package:flutter/material.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/models/lotto_number_frequency.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';
import 'package:luckez/widgets/winning_history_view.dart';
import 'package:luckez/widgets/stats/number_frequency_list.dart';

class StatsBody extends StatelessWidget {
  const StatsBody({
    super.key,
    required this.isLoading,
    required this.hasError,
    required this.isFrequencyView,
    required this.frequencies,
    required this.maxCount,
    required this.winningRounds,
    required this.includeBonusNumber,
  });

  final bool isLoading;
  final bool hasError;
  final bool isFrequencyView;
  final List<LottoNumberFrequency> frequencies;
  final int maxCount;
  final List<LottoWinningRound> winningRounds;
  final bool includeBonusNumber;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _StatsSkeletonList();
    }

    if (hasError) {
      return const _StatsStateMessage(
        icon: Icons.cloud_off_outlined,
        message: '당첨번호를 불러오지 못했어요',
      );
    }

    if (winningRounds.isEmpty) {
      return const _StatsStateMessage(
        icon: Icons.info_outline,
        message: '당첨번호 데이터가 없어요',
      );
    }

    if (isFrequencyView) {
      return NumberFrequencyList(
        frequencies: frequencies,
        maxCount: maxCount,
        roundCount: winningRounds.length,
        includeBonusNumber: includeBonusNumber,
      );
    }

    return WinningHistoryView(winningRounds: winningRounds);
  }
}

class _StatsStateMessage extends StatelessWidget {
  const _StatsStateMessage({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: greyColor,
            size: 34,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              color: greyColor,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsSkeletonList extends StatelessWidget {
  const _StatsSkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
      itemCount: 8,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) => const _StatsSkeletonCard(),
    );
  }
}

class _StatsSkeletonCard extends StatelessWidget {
  const _StatsSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            _SkeletonBlock(width: 28, height: 14),
            SizedBox(width: 14),
            _SkeletonCircle(size: 38),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SkeletonBlock(height: 14),
                  SizedBox(height: 10),
                  _SkeletonBlock(height: 7),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCircle extends StatelessWidget {
  const _SkeletonCircle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xffECECEF),
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    this.width,
    required this.height,
  });

  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xffECECEF),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}
