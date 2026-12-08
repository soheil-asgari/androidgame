import 'dart:convert';

import 'package:flutter/services.dart';

/// Difficulty levels a word can have.
const List<int> kPantomimeLevels = [3, 6, 9];

/// The words of one category that share a difficulty level.
class PantomimeLevel {
  const PantomimeLevel({required this.level, required this.words});

  final int level;
  final List<String> words;
}

/// One category of the word book, e.g. movies.
class PantomimeCategory {
  const PantomimeCategory({
    required this.id,
    required this.name,
    required this.levels,
    this.emoji,
  });

  final String id;

  /// Persian name shown in the UI.
  final String name;

  /// Emoji shown next to the name in the picker.
  final String? emoji;

  final List<PantomimeLevel> levels;
}

/// A single word/phrase card, together with its category and difficulty.
class PantomimeWord {
  const PantomimeWord({
    required this.text,
    required this.categoryId,
    required this.categoryName,
    required this.level,
  });

  final String text;
  final String categoryId;
  final String categoryName;
  final int level;
}

/// All categories shipped in `assets/pantomime_words.json`.
class PantomimeWordBook {
  PantomimeWordBook({required List<PantomimeCategory> categories})
    : categories = List.unmodifiable(categories),
      words = List.unmodifiable([
        for (final category in categories)
          for (final level in category.levels)
            for (final text in level.words)
              PantomimeWord(
                text: text,
                categoryId: category.id,
                categoryName: category.name,
                level: level.level,
              ),
      ]);

  /// Categories in file order.
  final List<PantomimeCategory> categories;

  /// Every word of every category and level, in file order.
  final List<PantomimeWord> words;

  static const String assetPath = 'assets/pantomime_words.json';

  static Future<PantomimeWordBook> load() async {
    final raw = await rootBundle.loadString(assetPath);
    return PantomimeWordBook.fromJson(jsonDecode(raw) as List<dynamic>);
  }

  factory PantomimeWordBook.fromJson(List<dynamic> json) {
    final categories = <PantomimeCategory>[];
    for (final entry in json) {
      final category = entry as Map<String, dynamic>;
      categories.add(
        PantomimeCategory(
          id: category['id'] as String,
          name: category['name'] as String,
          emoji: category['emoji'] as String?,
          levels: List.unmodifiable([
            for (final entry in category['levels'] as List<dynamic>)
              PantomimeLevel(
                level: entry['level'] as int,
                words: List.unmodifiable(
                  (entry['words'] as List<dynamic>).cast<String>(),
                ),
              ),
          ]),
        ),
      );
    }
    return PantomimeWordBook(categories: categories);
  }

  /// Every word, narrowed to [categoryId] and/or the given [levels] when given.
  List<PantomimeWord> query({String? categoryId, Set<int>? levels}) {
    return List.unmodifiable([
      for (final word in words)
        if ((categoryId == null || word.categoryId == categoryId) &&
            (levels == null || levels.contains(word.level)))
          word,
    ]);
  }

  /// Random order of the matching words, with the first card different from [notFirst].
  List<PantomimeWord> shuffled({
    PantomimeWord? notFirst,
    String? categoryId,
    Set<int>? levels,
  }) {
    final deck = query(categoryId: categoryId, levels: levels).toList()
      ..shuffle();
    if (deck.length > 1 &&
        notFirst != null &&
        deck.first.text == notFirst.text) {
      deck.add(deck.removeAt(0));
    }
    return deck;
  }
}
