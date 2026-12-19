import 'package:intl/intl.dart';

String formatDate(DateTime date) => DateFormat.yMMMd('es').format(date);

String formatTime(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

String formatReminderSchedule(DateTime date, int hour, int minute) =>
    '${formatDate(date)} · ${formatTime(hour, minute)}';
