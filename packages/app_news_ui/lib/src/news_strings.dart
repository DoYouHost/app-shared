/// The words the screens and cards of this package show. The package carries
/// none of its own: the application passes them, already localized.
class NewsStrings {
  const NewsStrings({
    required this.sourceName,
    required this.newLabel,
    required this.levelImportant,
    required this.levelCritical,
    required this.readMore,
    required this.loadFailed,
    required this.retry,
    required this.cancel,
    required this.videoFailed,
    required this.downloading,
  });

  /// Who the entry comes from, on the source line and as the post screen's title.
  final String sourceName;
  final String newLabel;
  final String levelImportant;
  final String levelCritical;

  /// The link button's label when the post names none.
  final String readMore;

  /// The post screen, when its page could not be put together.
  final String loadFailed;
  final String retry;
  final String cancel;
  final String videoFailed;

  /// "12.4 of 29 MB", from the bytes received and the bytes expected.
  final String Function(int received, int total) downloading;
}
