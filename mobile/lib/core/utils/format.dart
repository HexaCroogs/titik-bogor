const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String _firstLetter(String text) => String.fromCharCode(text.runes.first);

/// "Muhammad Fauzan" becomes "MF". A single word gives its first two letters.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();

  if (parts.isEmpty) return '?';

  if (parts.length == 1) {
    final word = parts.first;
    final letters = word.runes.take(2).map(String.fromCharCode).join();
    return letters.toUpperCase();
  }

  return '${_firstLetter(parts[0])}${_firstLetter(parts[1])}'.toUpperCase();
}

/// DateTime(2026, 9, 3) becomes "Sep 2026" (Indonesian month abbreviation).
String monthYear(DateTime date) => '${_months[date.month - 1]} ${date.year}';

/// 1284 becomes "1.284" (Indonesian thousands separator).
String formatThousands(int value) {
  return value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
}


/// 450 becomes "450 m", 1260 becomes "1,3 km" (Indonesian decimal comma).
String formatDistance(int meters) {
  if (meters < 1000) return '$meters m';

  return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Turns OpenStreetMap opening hours into Indonesian,
/// e.g. "Mo-Su 08:00-22:00" becomes "Setiap hari 08:00-22:00".
String localizeOpeningHours(String hours) {
  const days = {
    'Mo': 'Sen',
    'Tu': 'Sel',
    'We': 'Rab',
    'Th': 'Kam',
    'Fr': 'Jum',
    'Sa': 'Sab',
    'Su': 'Min',
  };

  return hours
      .replaceAll('Mo-Su', 'Setiap hari')
      .replaceAllMapped(RegExp(r'\b(Mo|Tu|We|Th|Fr|Sa|Su)\b'), (m) => days[m[1]]!)
      .replaceAll(RegExp(r'\boff\b'), 'tutup')
      .replaceAll(RegExp(r'\bPH\b'), 'hari libur');
}


/// 604 seconds becomes "10 mnt", 4500 becomes "1 jam 15 mnt".
String formatDuration(int seconds) {
  final minutes = (seconds / 60).round();

  if (minutes < 1) return '< 1 mnt';
  if (minutes < 60) return '$minutes mnt';

  final hours = minutes ~/ 60;
  final rest = minutes % 60;

  return rest == 0 ? '$hours jam' : '$hours jam $rest mnt';
}

/// "2026-11-10" becomes "Hari ini", "Kemarin" or "29 Okt" (with the year when
/// it is not this year). Days are counted in Jakarta time, like the server does.
String formatCheckInDay(String isoDate, {DateTime? now}) {
  final jakarta = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 7));
  final today = DateTime(jakarta.year, jakarta.month, jakarta.day);
  final parsed = DateTime.parse(isoDate);
  final day = DateTime(parsed.year, parsed.month, parsed.day);
  final daysAgo = today.difference(day).inDays;

  if (daysAgo == 0) return 'Hari ini';
  if (daysAgo == 1) return 'Kemarin';

  final year = day.year == today.year ? '' : ' ${day.year}';

  return '${day.day} ${_months[day.month - 1]}$year';
}

/// A moment as "10 Nov 2026", in Jakarta time.
String formatDate(DateTime moment) {
  final jakarta = moment.toUtc().add(const Duration(hours: 7));

  return '${jakarta.day} ${_months[jakarta.month - 1]} ${jakarta.year}';
}
