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
