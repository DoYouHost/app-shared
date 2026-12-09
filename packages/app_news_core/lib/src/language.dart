/// The entry for [languageTag], or the English one, or `null` when the map has
/// neither. The order is the web's `announcementText`: the exact tag in any
/// case, then the same base language ("pt" finds "pt-BR" and the other way
/// round), then English. A new language needs no change in the application.
T? pickByLanguage<T>(Map<String, T> byTag, String languageTag) {
  final lower = languageTag.toLowerCase().replaceAll('_', '-');
  final base = lower.split('-').first;
  String? sameBase;
  for (final key in byTag.keys) {
    final k = key.toLowerCase().replaceAll('_', '-');
    if (k == lower) return byTag[key];
    if (sameBase == null && k.split('-').first == base) sameBase = key;
  }
  return sameBase == null ? byTag['en'] : byTag[sameBase];
}
