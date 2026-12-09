import 'dart:io';

import 'package:app_news_core/app_news_core.dart';

/// [NewsState] in a file of the application's own folder.
///
/// A file and not a preferences key: the state holds the whole feed, and a few
/// hundred kilobytes in SharedPreferences are read into memory at every start.
///
/// Two isolates (the screen and the background monitor) may both refresh. A write
/// goes to a file of its own and lands by rename, so a reader never sees half of
/// one and two writers never share a temp file. A write that would put an older feed
/// over a newer one is dropped, which is what keeps an old signed feed from coming
/// back. The check and the rename are not one step: two writers within the same
/// microseconds can still leave the lower of the two, and the next refresh mends
/// it. A file lock would not close that gap: it does not keep two isolates of one
/// process out of each other (measured), and these two are of one process.
class FileNewsStateStore implements NewsStateStore {
  FileNewsStateStore(this.file);

  final File file;

  /// Tells the temp files of one isolate apart; the pid tells the isolates' apart.
  static int _writes = 0;

  @override
  Future<NewsState> load() async {
    try {
      return NewsState.decode(await file.readAsString());
    } on PathNotFoundException {
      return const NewsState();
    }
  }

  @override
  Future<void> save(NewsState state) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.$pid.${_writes++}.tmp');
    try {
      await temp.writeAsString(state.encode(), flush: true);
      // Checked after the slow part, right before the rename: the window in which
      // another writer can slip in is microseconds, not the time of a write.
      final disk = (await load()).serial, mine = state.serial;
      if (disk != null && (mine == null || mine < disk)) {
        temp.deleteSync();
        return;
      }
      await temp.rename(file.path);
    } catch (_) {
      if (temp.existsSync()) temp.deleteSync();
      rethrow;
    }
  }
}
