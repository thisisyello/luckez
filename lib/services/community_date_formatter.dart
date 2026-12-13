class CommunityDateFormatter {
  const CommunityDateFormatter._();

  static String date(DateTime date) =>
      '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
}
