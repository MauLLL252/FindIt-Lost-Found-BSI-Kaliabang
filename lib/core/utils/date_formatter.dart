import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static String formatFullDate(DateTime dateTime) {
    try {
      return DateFormat('d MMMM yyyy, HH:mm', 'id_ID').format(dateTime.toLocal());
    } catch (_) {
      return DateFormat('d MMMM yyyy, HH:mm').format(dateTime.toLocal());
    }
  }

  static String formatDateOnly(DateTime dateTime) {
    try {
      return DateFormat('d MMM yyyy', 'id_ID').format(dateTime.toLocal());
    } catch (_) {
      return DateFormat('d MMM yyyy').format(dateTime.toLocal());
    }
  }

  static String formatDate(DateTime dateTime) => formatDateOnly(dateTime);

  static String formatTimeOnly(DateTime dateTime) {
    try {
      return DateFormat('HH:mm', 'id_ID').format(dateTime.toLocal());
    } catch (_) {
      return DateFormat('HH:mm').format(dateTime.toLocal());
    }
  }

  static String timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);

    if (diff.inSeconds < 60) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit yang lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam yang lalu';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} hari yang lalu';
    } else {
      return formatDateOnly(dateTime);
    }
  }

  static String formatTimeAgo(DateTime dateTime) => timeAgo(dateTime);
}
