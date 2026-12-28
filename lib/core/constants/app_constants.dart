class AppConstants {
  static const List<String> gradeLevels = [
    'رابع ابتدائي',
    'خامس ابتدائي',
    'سادس ابتدائي',
    'أول إعدادي',
    'ثاني إعدادي',
    'ثالث إعدادي',
  ];

  static const List<String> days = [
    'السبت',
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];

  static const List<String> months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> sessionDurations = ['30', '45', '60', '90', '120'];

  static List<String> get timeSlots {
    final slots = <String>[];
    for (int h = 7; h <= 22; h++) {
      slots.add('${h.toString().padLeft(2, '0')}:00');
      slots.add('${h.toString().padLeft(2, '0')}:30');
    }
    return slots;
  }

  static String normalizeLegacyTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return value;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour < 1 || hour >= 7) return value;
    if (minute != 0 && minute != 30) return value;

    return '${(hour + 12).toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }
}
