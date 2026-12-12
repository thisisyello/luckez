import 'package:flutter/material.dart';
import 'package:luckez/services/community_input_validator.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_button.dart';

class CommentInput extends StatefulWidget {
  const CommentInput({
    super.key,
    required this.controller,
    required this.isLoggedIn,
    required this.isSubmitting,
    required this.onLoginRequired,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isLoggedIn;
  final bool isSubmitting;
  final VoidCallback onLoginRequired;
  final VoidCallback onSubmit;

  @override
  State<CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends State<CommentInput> {
  static const _validator = CommunityInputValidator();
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(CommentInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller == widget.controller) {
      return;
    }

    oldWidget.controller.removeListener(_handleTextChanged);
    widget.controller.addListener(_handleTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleTextChanged);
    super.dispose();
  }

  void _handleTextChanged() {
    if (!mounted) {
      return;
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoggedIn) {
      return AppButton.secondary(
        label: '로그인하고 댓글 쓰기',
        onPressed: widget.onLoginRequired,
        height: 46,
      );
    }

    final canSubmit =
        _validator.validateComment(widget.controller.text) == null &&
            !widget.isSubmitting;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: widget.controller,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: '댓글을 입력하세요',
              hintStyle: const TextStyle(
                color: greyColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              filled: true,
              fillColor: const Color(0xffF7F7F8),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 46,
          child: AppButton.primary(
            label: '등록',
            onPressed: canSubmit ? widget.onSubmit : null,
            isLoading: widget.isSubmitting,
            height: 46,
          ),
        ),
      ],
    );
  }
}
