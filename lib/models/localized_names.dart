class LocalizedNames {
  const LocalizedNames._();

  static List<String> complete({
    String de = '',
    String bg = '',
    String en = '',
    String fallback = '',
  }) {
    final german = de.trim();
    final bulgarian = bg.trim();
    final english = en.trim();
    final common = [
      german,
      bulgarian,
      english,
      fallback.trim(),
    ].firstWhere((value) => value.isNotEmpty, orElse: () => '');
    return [
      german.isEmpty ? common : german,
      bulgarian.isEmpty ? common : bulgarian,
      english.isEmpty ? common : english,
    ];
  }
}
