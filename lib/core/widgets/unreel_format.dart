/// Number and label formatting from the kit's content rules.
class UnreelFormat {
  UnreelFormat._();

  /// Thousands separators: 1240 → "1,240".
  static String number(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return negative ? '-$buffer' : buffer.toString();
  }

  /// Compact counts on video: 1,240 below 10K, then 12K / 1.2M.
  static String compact(int value) {
    if (value < 10000) return number(value);
    if (value < 1000000) {
      final k = value / 1000;
      return '${k >= 100 ? k.toStringAsFixed(0) : _trim(k.toStringAsFixed(1))}K';
    }
    final m = value / 1000000;
    return '${_trim(m.toStringAsFixed(1))}M';
  }

  /// "1,240 coins" / "1 coin".
  static String coins(int value) =>
      '${number(value)} ${value == 1 ? 'coin' : 'coins'}';

  /// Sentence case for labels that come from data in Title Case or ALL CAPS
  /// ("No Style" → "No style", "BEST DEAL" → "Best deal"). Words with digits
  /// ("3D") and the brand names keep their spelling.
  static String sentence(String input) {
    final words = input.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words.first.isEmpty) return input;
    final out = <String>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (w.contains(RegExp(r'\d')) || w == 'Unreel' || w == 'Unreel+') {
        out.add(w);
      } else if (i == 0) {
        out.add(w[0].toUpperCase() + w.substring(1).toLowerCase());
      } else {
        out.add(w.toLowerCase());
      }
    }
    return out.join(' ');
  }

  static String _trim(String s) =>
      s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}
