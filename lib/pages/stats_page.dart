import 'package:flutter/material.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/services/lotto_statistics_service.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/stats/stats_header.dart';
import 'package:luckez/widgets/stats/stats_body.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({
    super.key,
    required this.winningRounds,
    required this.isLoading,
    required this.hasError,
    this.statisticsService = const LottoStatisticsService(),
  });

  final List<LottoWinningRound> winningRounds;
  final bool isLoading;
  final bool hasError;
  final LottoStatisticsService statisticsService;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  StatsView selectedView = StatsView.history;
  bool includeBonusNumber = false;

  @override
  Widget build(BuildContext context) {
    final isFrequencyView = selectedView == StatsView.frequency;
    final statistics = isFrequencyView &&
            !widget.isLoading &&
            !widget.hasError &&
            widget.winningRounds.isNotEmpty
        ? widget.statisticsService.calculateStatistics(
            rounds: widget.winningRounds,
            includeBonusNumber: includeBonusNumber,
          )
        : null;

    return ColoredBox(
      color: const Color(0xffF7F7F8),
      child: SafeArea(
        top: false,
        bottom: false,
        child: PageContentWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: StatsHeader(
                    selectedView: selectedView,
                    roundRangeLabel: _roundRangeLabel,
                    includeBonusNumber: includeBonusNumber,
                    onViewChanged: (view) {
                      setState(() => selectedView = view);
                    },
                    onBonusChanged: (includeBonus) {
                      setState(() => includeBonusNumber = includeBonus);
                    },
                  )),
              Expanded(
                child: StatsBody(
                  isLoading: widget.isLoading,
                  hasError: widget.hasError,
                  isFrequencyView: isFrequencyView,
                  statistics: statistics,
                  winningRounds: widget.winningRounds,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _roundRangeLabel {
    if (widget.isLoading) {
      return '당첨번호 불러오는 중';
    }

    if (widget.hasError) {
      return '당첨번호를 불러오지 못했어요';
    }

    if (widget.winningRounds.isEmpty) {
      return '당첨번호 데이터 없음';
    }

    return '${widget.winningRounds.first.round}회 ~ ${widget.winningRounds.last.round}회';
  }
}
