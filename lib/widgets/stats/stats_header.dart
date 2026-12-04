import 'package:flutter/material.dart';
import 'package:luckez/theme/app_colors.dart';

enum StatsView { frequency, history }

class StatsHeader extends StatelessWidget {
  const StatsHeader({
    super.key,
    required this.selectedView,
    required this.roundRangeLabel,
    required this.includeBonusNumber,
    required this.onViewChanged,
    required this.onBonusChanged,
  });

  final StatsView selectedView;
  final String roundRangeLabel;
  final bool includeBonusNumber;
  final ValueChanged<StatsView> onViewChanged;
  final ValueChanged<bool> onBonusChanged;

  @override
  Widget build(BuildContext context) {
    final isFrequencyView = selectedView == StatsView.frequency;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StatsViewSwitcher(
          selectedView: selectedView,
          onChanged: onViewChanged,
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            roundRangeLabel,
            style: const TextStyle(
              color: greyColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (isFrequencyView) ...[
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.filter_6_outlined),
                label: Text('보너스 제외'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.add_circle_outline),
                label: Text('보너스 포함'),
              ),
            ],
            selected: {includeBonusNumber},
            style: _segmentedButtonStyle,
            onSelectionChanged: (selection) => onBonusChanged(selection.first),
          ),
        ],
      ],
    );
  }

  ButtonStyle get _segmentedButtonStyle {
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? mainColor : whiteColor,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? whiteColor : blackColor,
      ),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected)
              ? mainColor
              : const Color(0xffE6E6E8),
        ),
      ),
    );
  }
}

class _StatsViewSwitcher extends StatelessWidget {
  const _StatsViewSwitcher({
    required this.selectedView,
    required this.onChanged,
  });

  final StatsView selectedView;
  final ValueChanged<StatsView> onChanged;

  @override
  Widget build(BuildContext context) {
    final title = selectedView == StatsView.frequency ? '출현 순위' : '역대 당첨번호';
    final nextView = selectedView == StatsView.frequency
        ? StatsView.history
        : StatsView.frequency;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: () => onChanged(nextView),
          icon: const Icon(Icons.chevron_left),
          color: blackColor,
          iconSize: 30,
        ),
        SizedBox(
          width: 168,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: blackColor,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton(
          onPressed: () => onChanged(nextView),
          icon: const Icon(Icons.chevron_right),
          color: blackColor,
          iconSize: 30,
        ),
      ],
    );
  }
}
