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
}
