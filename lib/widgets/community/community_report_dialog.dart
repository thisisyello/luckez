import 'package:flutter/material.dart';
import 'package:luckez/models/community_report.dart';
import 'package:luckez/theme/app_colors.dart';

class CommunityReportDialogResult {
  const CommunityReportDialogResult({
    required this.reason,
    required this.description,
  });

  final CommunityReportReason reason;
  final String description;
}

class CommunityReportDialog extends StatefulWidget {
  const CommunityReportDialog({super.key});

  @override
  State<CommunityReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<CommunityReportDialog> {
  final descriptionController = TextEditingController();
  var selectedReason = CommunityReportReason.spam;

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('신고할까요?'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '허위 신고나 남용은 서비스 이용에 제한이 있을 수 있어요.',
              style: TextStyle(
                color: redColor,
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<CommunityReportReason>(
              initialValue: selectedReason,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: '신고 사유',
              ),
              items: CommunityReportReason.values
                  .map(
                    (reason) => DropdownMenuItem(
                      value: reason,
                      child: Text(
                        reason.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (reason) {
                if (reason == null) {
                  return;
                }

                setState(() {
                  selectedReason = reason;
                });
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '추가 설명',
                hintText: '선택 입력',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(
            CommunityReportDialogResult(
              reason: selectedReason,
              description: descriptionController.text,
            ),
          ),
          child: const Text('신고'),
        ),
      ],
    );
  }
}
