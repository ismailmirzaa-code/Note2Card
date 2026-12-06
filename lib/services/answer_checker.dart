/// Tolerant answer comparison for typed and selected answers.
///
/// Ignores letter case, leading/trailing whitespace, repeated inner spaces,
/// surrounding quotes and trailing punctuation. Turkish dotted/dotless `i`
/// variants are folded. Umlauts and `ß` are intentionally kept strict so the
/// learner practises correct German spelling (a helper key bar is provided).
class AnswerChecker {
  AnswerChecker._();

  static final RegExp _whitespace = RegExp(r'\s+');
  static final RegExp _edgePunctuation = RegExp(
    r'''^[\s"'“”„‘’«».,!?;:()\[\]]+|[\s"'“”„‘’«».,!?;:()\[\]]+$''',
  );
  static final RegExp _alternativeSeparator = RegExp(r'\s*(?:\||;|\s/\s)\s*');

  /// Normalizes text for comparison.
  static String normalize(String input) {
    var s = input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .toLowerCase()
        .replaceAll('ı', 'i');
    s = s.replaceAll(_whitespace, ' ').trim();
    s = s.replaceAll(_edgePunctuation, '');
    return s.trim();
  }

  /// Splits answers like "gehen | laufen" or "Auto; Wagen" into alternatives.
  static List<String> splitAlternatives(String value) {
    return value
        .split(_alternativeSeparator)
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Exact (normalized) match, used for multiple choice and article buttons.
  static bool matches(String a, String b) {
    final na = normalize(a);
    return na.isNotEmpty && na == normalize(b);
  }

  /// Tolerant check for typed answers, accepting listed alternatives.
  static bool isCorrect(
    String given,
    String expected, {
    List<String> alternatives = const [],
  }) {
    final normalizedGiven = normalize(given);
    if (normalizedGiven.isEmpty) return false;

    final candidates = <String>{};
    for (final raw in [expected, ...alternatives]) {
      candidates.add(normalize(raw));
      for (final part in splitAlternatives(raw)) {
        candidates.add(normalize(part));
      }
    }
    candidates.remove('');
    return candidates.contains(normalizedGiven);
  }
}
