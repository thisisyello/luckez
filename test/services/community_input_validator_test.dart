import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/services/community_input_validator.dart';

void main() {
  const validator = CommunityInputValidator();

  for (final blank in ['', ' ', '\n\t', '   \n ']) {
    test('Blank title is rejected before content: "$blank"', () {
      expect(validator.validatePost(title: blank, content: ''),
          CommunityInputError.titleRequired);
    });
    test('Blank post content is rejected: "$blank"', () {
      expect(validator.validatePost(title: 'Title', content: blank),
          CommunityInputError.contentRequired);
    });
    test('Blank comment is rejected: "$blank"', () {
      expect(validator.validateComment(blank),
          CommunityInputError.commentRequired);
    });
  }

  test('Validation preserves existing messages', () {
    expect(CommunityInputError.titleRequired.message, '제목을 입력해주세요');
    expect(CommunityInputError.contentRequired.message, '내용을 입력해주세요');
  });

  test('Korean, multiline content and surrounding whitespace remain valid', () {
    expect(
        validator.validatePost(title: ' 제목 ', content: ' 첫 줄\n다음 줄 '), isNull);
    expect(validator.validateComment(' 댓글\n내용 '), isNull);
  });

  test('No new length restrictions are introduced', () {
    final longText = List.filled(10000, 'a').join();
    expect(validator.validatePost(title: longText, content: longText), isNull);
    expect(validator.validateComment(longText), isNull);
  });
}
