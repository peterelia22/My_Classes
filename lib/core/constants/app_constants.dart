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
      slots.add(formatTimeForDisplay('${h.toString().padLeft(2, '0')}:00'));
      slots.add(formatTimeForDisplay('${h.toString().padLeft(2, '0')}:30'));
    }
    return slots;
  }

  static String formatTimeForDisplay(String value) {
    final normalized = normalizeLegacyTime(value);
    final parts = normalized.split(':');
    if (parts.length != 2) return value;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 24 ||
        minute > 59) {
      return value;
    }

    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour < 12 || hour == 24 ? 'ص' : 'م';
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  static String formatTimeOfDay(int hour, int minute) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return '';

    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour < 12 ? 'ص' : 'م';
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  static String timeSlotToStorage(String value) {
    final match = RegExp(
      r'^(\d{1,2}):([0-5]\d)\s*([صم])$',
    ).firstMatch(value.trim());
    if (match == null) return normalizeLegacyTime(value);

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!;
    if (hour < 1 || hour > 12) return normalizeLegacyTime(value);

    if (period == 'ص') {
      if (hour == 12) hour = 0;
    } else if (hour != 12) {
      hour += 12;
    }

    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  static int? timeToMinutes(String value) {
    final normalized = timeSlotToStorage(value);
    final match = RegExp(r'^(\d{1,2}):([0-5]\d)$').firstMatch(normalized);
    if (match == null) return null;

    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour < 0 || hour > 23) return null;
    return hour * 60 + minute;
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
