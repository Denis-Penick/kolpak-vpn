class FormatUtils {
  FormatUtils._();

  static String bytes(int value) {
    if (value < 1024) return '$value Б';
    final kb = value / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} КБ';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} МБ';
    final gb = mb / 1024;
    return '${gb.toStringAsFixed(2)} ГБ';
  }

  static String bytesPerSecond(int value) => '${bytes(value)}/с';

  static String _pad2(int value) => value.toString().padLeft(2, '0');

  static String dateTime(DateTime dt) {
    final local = dt.toLocal();
    final date =
        '${_pad2(local.day)}.${_pad2(local.month)}.${local.year}';
    final time = '${_pad2(local.hour)}:${_pad2(local.minute)}';
    return '$date $time';
  }

  /// e.g. "14.08.2026 21:38 (осталось 14 дней, 8 часов)", or an "истёк"
  /// suffix once [expireAt] is in the past.
  static String expiryLabel(DateTime expireAt) {
    final remaining = expireAt.difference(DateTime.now());
    if (remaining.isNegative) {
      return '${dateTime(expireAt)} (истёк)';
    }

    final days = remaining.inDays;
    final hours = remaining.inHours % 24;
    return '${dateTime(expireAt)} (осталось $days дней, $hours часов)';
  }
}
