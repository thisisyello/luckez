enum CommunityInputError {
  titleRequired('제목을 입력해주세요'),
  contentRequired('내용을 입력해주세요'),
  commentRequired('댓글을 입력해주세요');

  const CommunityInputError(this.message);

  final String message;
}

class CommunityInputValidator {
  const CommunityInputValidator();

  CommunityInputError? validatePost({
    required String title,
    required String content,
  }) {
    if (title.trim().isEmpty) return CommunityInputError.titleRequired;
    if (content.trim().isEmpty) return CommunityInputError.contentRequired;
    return null;
  }

  CommunityInputError? validateComment(String content) =>
      content.trim().isEmpty ? CommunityInputError.commentRequired : null;
}
