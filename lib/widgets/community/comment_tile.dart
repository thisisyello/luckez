import 'package:flutter/material.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/theme/app_colors.dart';

enum _CommentAction { edit, report, delete }

class CommentTile extends StatelessWidget {
  const CommentTile({
    super.key,
    required this.comment,
    required this.canEdit,
    required this.canDelete,
    required this.formattedDate,
    required this.onEdit,
    required this.onDelete,
    required this.onReport,
    this.enabled = true,
  });

  final CommunityComment comment;
  final bool canEdit;
  final bool canDelete;
  final String formattedDate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReport;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xffF1F1F1)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  comment.authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: blackColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                formattedDate,
                style: const TextStyle(
                  color: greyColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              PopupMenuButton<_CommentAction>(
                enabled: enabled,
                tooltip: '댓글 메뉴',
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.more_horiz,
                  size: 20,
                  color: greyColor,
                ),
                onSelected: (action) {
                  switch (action) {
                    case _CommentAction.edit:
                      onEdit();
                      break;
                    case _CommentAction.report:
                      onReport();
                      break;
                    case _CommentAction.delete:
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  if (canEdit)
                    const PopupMenuItem(
                      value: _CommentAction.edit,
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 12),
                          Text('수정'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: _CommentAction.report,
                    child: Row(
                      children: [
                        Icon(Icons.flag_outlined, size: 18),
                        SizedBox(width: 12),
                        Text('신고'),
                      ],
                    ),
                  ),
                  if (canDelete)
                    const PopupMenuItem(
                      value: _CommentAction.delete,
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18),
                          SizedBox(width: 12),
                          Text('삭제'),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            comment.content,
            style: const TextStyle(
              color: Color(0xff333333),
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
