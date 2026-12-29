import 'source_files.dart';
import 'source_mask.dart';

final _withheld = RegExp(r'\bmounted\s*\?\s*(\w*[mM]essenger)\s*:\s*null');

/// Every place under [root] that keeps an action's outcome from a user who left
/// before the answer: a messenger withheld once the widget is unmounted, or a
/// return before one of the [tellers].
///
/// A refused save nobody is told about reads as a saved one. The messenger is
/// taken before the request and outlives the widget, so it can always say it.
/// [tellers] are the application's own functions that word an outcome.
List<String> silencedRefusals({
  String root = 'lib',
  required List<String> tellers,
}) {
  final leaves = RegExp(
    r'if \(!(?:context\.)?mounted\)\s*(?:return;|\{\s*return;\s*\})\s*'
    '(?:${tellers.map(RegExp.escape).join('|')})'
    r'\(',
  );
  return [
    for (final file in dartFiles(root))
      if (file.readAsStringSync() case final source)
        for (final (pattern, what) in [
          (_withheld, 'withholds the messenger'),
          if (tellers.isNotEmpty) (leaves, 'returns before saying the outcome'),
        ])
          for (final match in pattern.allMatches(
            maskCommentsAndStrings(source),
          ))
            '${file.path}:${lineOf(source, match.start)}  $what',
  ];
}
