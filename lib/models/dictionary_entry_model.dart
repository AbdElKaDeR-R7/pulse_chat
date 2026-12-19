class DictionaryMeaning {
  final String partOfSpeech;
  final List<String> definitions;

  const DictionaryMeaning({
    required this.partOfSpeech,
    required this.definitions,
  });

  factory DictionaryMeaning.fromJson(Map<String, dynamic> json) {
    final rawDefs = json['definitions'];
    final defs = <String>[];
    if (rawDefs is List) {
      for (final item in rawDefs) {
        if (item is Map<String, dynamic>) {
          final text = item['definition'] as String?;
          if (text != null && text.trim().isNotEmpty) {
            defs.add(text.trim());
          }
        }
      }
    }
    return DictionaryMeaning(
      partOfSpeech: (json['partOfSpeech'] as String?) ?? 'word',
      definitions: defs,
    );
  }
}

class DictionaryEntry {
  final String word;
  final String phonetic;
  final List<DictionaryMeaning> meanings;

  const DictionaryEntry({
    required this.word,
    required this.phonetic,
    required this.meanings,
  });

  factory DictionaryEntry.fromJson(Map<String, dynamic> json) {
    final rawMeanings = json['meanings'];
    final parsedMeanings = <DictionaryMeaning>[];
    if (rawMeanings is List) {
      for (final item in rawMeanings) {
        if (item is Map<String, dynamic>) {
          parsedMeanings.add(DictionaryMeaning.fromJson(item));
        }
      }
    }

    String phoneticText = (json['phonetic'] as String?) ?? '';
    if (phoneticText.isEmpty && json['phonetics'] is List) {
      for (final p in (json['phonetics'] as List)) {
        if (p is Map<String, dynamic>) {
          final t = p['text'] as String?;
          if (t != null && t.trim().isNotEmpty) {
            phoneticText = t.trim();
            break;
          }
        }
      }
    }

    return DictionaryEntry(
      word: (json['word'] as String?) ?? '',
      phonetic: phoneticText,
      meanings: parsedMeanings,
    );
  }

  String toChatText() {
    final firstMeaning = meanings.isNotEmpty ? meanings.first : null;
    final firstDef =
        (firstMeaning != null && firstMeaning.definitions.isNotEmpty)
            ? firstMeaning.definitions.first
            : 'No definition found.';
    final pos = firstMeaning?.partOfSpeech ?? '';
    return '📖 $word ${phonetic.isNotEmpty ? "($phonetic) " : ""}[$pos]: $firstDef';
  }
}
