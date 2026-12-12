import 'package:intl/intl.dart';

class DisplayFormat {
  static final _amount = NumberFormat('#,##0.00', 'en_KE');
  static final _compact = NumberFormat('#,##0', 'en_KE');
  static String money(int minor) => 'KSh ${_amount.format(minor / 100)}';
  static String moneyCompact(int minor) => 'KSh ${_compact.format(minor / 100)}';
  static String dateTime(DateTime date) =>
      DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());
  static String headerDate(DateTime date) =>
      DateFormat('EEEE d MMMM · h:mm a').format(date.toLocal());

  static String time(DateTime date) => DateFormat('h:mm a').format(date.toLocal());
  static String day(DateTime date) => DateFormat('EEE d MMM').format(date.toLocal());

  static String duration(Duration value) {
    final days = value.inDays;
    final hours = value.inHours.remainder(24);
    final minutes = value.inMinutes.remainder(60);
    if (days > 0) return hours > 0 ? '$days d $hours h' : '$days d';
    if (hours > 0) return minutes > 0 ? '$hours h $minutes min' : '$hours h';
    return value.inMinutes < 1 ? 'Under 1 min' : '$minutes min';
  }

  static String greeting(DateTime now) => switch (now.hour) {
    < 5 => 'Good night',
    < 12 => 'Good morning',
    < 17 => 'Good afternoon',
    _ => 'Good evening',
  };

  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(word[0]));
    final letters = words.take(2).map((word) => word[0].toUpperCase()).join();
    return letters.isEmpty ? '#' : letters;
  }
}
