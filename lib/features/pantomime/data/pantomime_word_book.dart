import 'dart:convert';

import 'package:flutter/services.dart';

/// A single word/phrase card, together with the label of its category.
class PantomimeWord {
  const PantomimeWord({required this.text, required this.categoryLabel});

  final String text;
  final String categoryLabel;
}

/// All categories shipped in `assets/pantomime_words.json`.
class PantomimeWordBook {
  PantomimeWordBook({required this.categories, required this.words});

  /// Category id -> label, in file order.
  final Map<String, String> categories;

  final List<PantomimeWord> words;

  static const String assetPath = 'assets/pantomime_words.json';

  static Future<PantomimeWordBook> load() async {
    final raw = await rootBundle.loadString(assetPath);
    return PantomimeWordBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  factory PantomimeWordBook.fromJson(Map<String, dynamic> json) {
    final labels = <String, String>{};
    final words = <PantomimeWord>[];
    for (final entry in json.entries) {
      final category = entry.value as Map<String, dynamic>;
      final label = category['label'] as String;
      labels[entry.key] = label;
      for (final word in category['words'] as List<dynamic>) {
        words.add(PantomimeWord(text: word as String, categoryLabel: label));
      }
    }
    return PantomimeWordBook(categories: labels, words: List.unmodifiable(words));
  }

  /// Random order of every word, with the first card different from [notFirst].
  List<PantomimeWord> shuffled([PantomimeWord? notFirst]) {
    final deck = List<PantomimeWord>.of(words)..shuffle();
    if (deck.length > 1 && notFirst != null && deck.first.text == notFirst.text) {
      deck.add(deck.removeAt(0));
    }
    return deck;
  }
}
