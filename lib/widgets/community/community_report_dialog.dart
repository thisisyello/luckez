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
  const CommunityReportDialog({super.key, this.onSubmit});

  final Future<void> Function(CommunityReportDialogResult report)? onSubmit;

  @override
  State<CommunityReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<CommunityReportDialog> {
  final descriptionController = TextEditingController();
  var selectedReason = CommunityReportReason.spam;
  bool isSubmitting = false;
  String? errorText;

  Future<void> _submit() async {
    if (isSubmitting) return;
    final report = CommunityReportDialogResult(
      reason: selectedReason,
      description: descriptionController.text,
    );
    setState(() {
      isSubmitting = true;
      errorText = null;
    });
    try {
      await widget.onSubmit?.call(report);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(report);
      }
    } catch (_) {
      if (mounted) setState(() => errorText = '신고 등록에 실패했어요');
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isSubmitting,
      child: AlertDialog(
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
                onChanged: isSubmitting
                    ? null
                    : (reason) {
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
                enabled: !isSubmitting,
                controller: descriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: '추가 설명',
                  hintText: '선택 입력',
                  alignLabelWithHint: true,
                  errorText: errorText,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: isSubmitting ? null : _submit,
            child: Text(isSubmitting ? '신고 중' : '신고'),
          ),
        ],
      ),
    );
  }
}
