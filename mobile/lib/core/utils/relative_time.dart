import 'format.dart';

/// How long ago something happened, in Indonesian: "Baru saja", "5 mnt lalu",
/// "2 jam lalu", "Kemarin", "3 hari lalu", and after a week the date.
String relativeTime(DateTime moment, {DateTime? now}) {
  final difference = (now ?? DateTime.now()).difference(moment);

  if (difference.inMinutes < 1) return 'Baru saja';
  if (difference.inMinutes < 60) return '${difference.inMinutes} mnt lalu';
  if (difference.inHours < 24) return '${difference.inHours} jam lalu';
  if (difference.inDays == 1) return 'Kemarin';
  if (difference.inDays < 7) return '${difference.inDays} hari lalu';

  return formatDate(moment);
}
