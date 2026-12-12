class CommunityPermissionPolicy {
  const CommunityPermissionPolicy();

  // 화면의 동작과 메뉴 표시용 정책이며, 최종 접근 제어는 Firestore 규칙이 담당합니다.
  bool canInteract(String? userId) => userId != null && userId.isNotEmpty;

  bool canEdit({required String? userId, required String authorId}) =>
      canInteract(userId) && userId == authorId;

  bool canDelete({
    required String? userId,
    required String authorId,
    required bool isAdmin,
  }) =>
      canInteract(userId) &&
      (isAdmin || canEdit(userId: userId, authorId: authorId));
}
