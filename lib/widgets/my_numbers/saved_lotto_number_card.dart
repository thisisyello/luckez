import 'package:flutter/material.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/models/saved_lotto_number.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';
import 'package:luckez/widgets/lotto_ball.dart';
import 'package:luckez/widgets/my_numbers/edit_saved_numbers_dialog.dart';

class SavedLottoNumberCard extends StatelessWidget {
  const SavedLottoNumberCard({
    super.key,
    required this.savedNumber,
    required this.onTogglePurchased,
    required this.onUpdateNumbers,
    required this.onDelete,
  });

  final SavedLottoNumber savedNumber;
  final VoidCallback onTogglePurchased;
  final ValueChanged<List<int>> onUpdateNumbers;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      isSelected: savedNumber.isPurchased,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: savedNumber.isPurchased,
                  activeColor: mainColor,
                  onChanged: (_) => onTogglePurchased(),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '구매 완료',
                style: TextStyle(
                  color: blackColor,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _showEditDialog(context),
                icon: const Icon(Icons.edit_outlined),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: () => _confirmDelete(context),
                icon: const Icon(Icons.delete_outline),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: savedNumber.numbers
                .map(
                  (number) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: LottoBall(number: number),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          _ResultSummary(savedNumber: savedNumber),
        ],
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
  ) async {
    final updatedNumbers = await showDialog<List<int>>(
      context: context,
      builder: (context) {
        return EditSavedNumbersDialog(numbers: savedNumber.numbers);
      },
    );

    if (!context.mounted || updatedNumbers == null) {
      return;
    }

    onUpdateNumbers(updatedNumbers);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('저장한 번호 삭제'),
          content: const Text('이 번호를 삭제할까요?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (context.mounted && shouldDelete == true) {
      onDelete();
    }
  }
}

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.savedNumber});

  final SavedLottoNumber savedNumber;

  @override
  Widget build(BuildContext context) {
    final resultColor = _resultStatusColor(savedNumber.resultStatus);
    final detailText = _resultDetailText(savedNumber);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: resultColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: resultColor.withValues(alpha: 0.28)),
              ),
              child: Text(
                _resultStatusLabel(savedNumber.resultStatus),
                style: TextStyle(
                  color: resultColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (detailText != null) ...[
              const SizedBox(width: 8),
              Text(
                detailText,
                style: const TextStyle(
                  color: greyColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _formatCreatedAt(savedNumber.createdAt),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: greyColor,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  String? _resultDetailText(SavedLottoNumber savedNumber) {
    if (savedNumber.resultStatus == LottoResultStatus.pending ||
        savedNumber.matchCount == null) {
      return null;
    }

    final bonusText = savedNumber.isBonusMatched == true ? ' + 보너스' : '';
    return '${savedNumber.matchCount}개 일치$bonusText';
  }

  Color _resultStatusColor(LottoResultStatus status) {
    switch (status) {
      case LottoResultStatus.pending:
        return greyColor;
      case LottoResultStatus.notWon:
        return const Color(0xff6B7280);
      case LottoResultStatus.fifth:
      case LottoResultStatus.fourth:
        return const Color(0xff2563EB);
      case LottoResultStatus.third:
      case LottoResultStatus.second:
        return const Color(0xff7C3AED);
      case LottoResultStatus.first:
        return mainColor;
    }
  }

  String _resultStatusLabel(LottoResultStatus status) {
    switch (status) {
      case LottoResultStatus.pending:
        return '추첨 전';
      case LottoResultStatus.notWon:
        return '낙첨';
      case LottoResultStatus.fifth:
        return '5등';
      case LottoResultStatus.fourth:
        return '4등';
      case LottoResultStatus.third:
        return '3등';
      case LottoResultStatus.second:
        return '2등';
      case LottoResultStatus.first:
        return '1등';
    }
  }

  String _formatCreatedAt(DateTime createdAt) {
    final year = createdAt.year.toString();
    final month = createdAt.month.toString().padLeft(2, '0');
    final day = createdAt.day.toString().padLeft(2, '0');
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');

    return '$year.$month.$day $hour:$minute 저장';
  }
}
