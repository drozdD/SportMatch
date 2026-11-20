import 'package:intl/intl.dart';

class DateUtils {
  static String formatDateTime(DateTime date) {
    return DateFormat('dd.MM.yyyy HH:mm', 'pl_PL').format(date);
  }

  static String formatDate(DateTime date) {
    return DateFormat('dd.MM.yyyy', 'pl_PL').format(date);
  }

  static String formatTime(DateTime date) {
    return DateFormat('HH:mm', 'pl_PL').format(date);
  }

  static String formatRelativeTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return ' dzisiaj';
    } else if (difference.inDays == 0) {
      return ' dzisiaj';
    } else {
      return '';
    }
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}