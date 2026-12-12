import 'package:flutter/material.dart';

class CommentEditDialog extends StatefulWidget {
  const CommentEditDialog(
      {super.key, required this.initialContent, this.onSubmit});

  final String initialContent;
  final Future<void> Function(String content)? onSubmit;

  @override
  State<CommentEditDialog> createState() => _CommentEditDialogState();
}

class _CommentEditDialogState extends State<CommentEditDialog> {
  late final TextEditingController controller;
  bool isSubmitting = false;
  String? errorText;

  Future<void> _submit() async {
    if (isSubmitting) return;
    final content = controller.text.trim();
    setState(() {
      isSubmitting = true;
      errorText = null;
    });
    try {
      await widget.onSubmit?.call(content);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(content);
      }
    } catch (_) {
      if (mounted) setState(() => errorText = '댓글 수정에 실패했어요');
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialContent);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isSubmitting,
      child: AlertDialog(
        title: const Text('댓글 수정'),
        content: TextField(
          enabled: !isSubmitting,
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          textInputAction: TextInputAction.newline,
          decoration: InputDecoration(
            hintText: '댓글을 입력하세요',
            errorText: errorText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: isSubmitting ? null : _submit,
            child: Text(isSubmitting ? '수정 중' : '수정'),
          ),
        ],
      ),
    );
  }
}
