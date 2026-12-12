import 'package:flutter/material.dart';

class DeleteConfirmationDialog extends StatefulWidget {
  const DeleteConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    this.onConfirm,
    this.failureMessage = '삭제에 실패했어요',
  });

  final String title;
  final String message;
  final Future<void> Function()? onConfirm;
  final String failureMessage;

  @override
  State<DeleteConfirmationDialog> createState() =>
      _DeleteConfirmationDialogState();
}

class _DeleteConfirmationDialogState extends State<DeleteConfirmationDialog> {
  bool isSubmitting = false;
  String? errorText;

  Future<void> _confirm() async {
    if (isSubmitting) return;
    setState(() {
      isSubmitting = true;
      errorText = null;
    });
    try {
      await widget.onConfirm?.call();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) setState(() => errorText = widget.failureMessage);
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isSubmitting,
      child: AlertDialog(
        title: Text(widget.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.message),
            if (errorText != null) ...[
              const SizedBox(height: 12),
              Text(errorText!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed:
                isSubmitting ? null : () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: isSubmitting ? null : _confirm,
            child: Text(isSubmitting ? '삭제 중' : '삭제'),
          ),
        ],
      ),
    );
  }
}
