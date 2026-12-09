import 'dart:async';
import 'dart:io';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_news_core/app_news_core.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'news_strings.dart';

/// Shows the video in [file], already on disk and already verified.
typedef NewsVideoSurfaceBuilder =
    Widget Function(BuildContext context, File file);

enum _Phase { downloading, failed, playing }

/// A video of a post on a screen of its own: the file is fetched at the tap,
/// with its progress and a Cancel, checked against the signed feed, kept in
/// [cacheDir] and played from there.
///
/// A screen and not the poster's own place: the poster sits in a page that has
/// no script, so nothing there could draw progress or play.
class NewsVideoPage extends StatefulWidget {
  const NewsVideoPage({
    super.key,
    required this.client,
    required this.post,
    required this.file,
    required this.cacheDir,
    required this.strings,
    this.title,
    this.surface = newsVideoSurface,
  });

  final NewsClient client;
  final NewsPost post;
  final NewsFile file;

  /// Where the verified file is kept, so the next play does not fetch it again.
  final Directory cacheDir;
  final NewsStrings strings;

  /// The words under the video; the post's title.
  final String? title;
  final NewsVideoSurfaceBuilder surface;

  @override
  State<NewsVideoPage> createState() => _NewsVideoPageState();
}

class _NewsVideoPageState extends State<NewsVideoPage> {
  _Phase _phase = _Phase.downloading;
  int _received = 0;
  File? _local;
  NewsCancel? _cancel;
  final _clock = Stopwatch()..start();
  int _paintedAt = -1000;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _cancel?.cancel();
    super.dispose();
  }

  /// The name keeps the extension, which some players read the type from.
  File get _target {
    final name = widget.file.path.split('/').last;
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot);
    return File('${widget.cacheDir.path}/${widget.file.sha256}$ext');
  }

  Future<bool> _cached(File local) async {
    if (!local.existsSync()) return false;
    if (widget.file.matches(await local.readAsBytes())) return true;
    local.deleteSync();
    return false;
  }

  void _progress(int received) {
    _received = received;
    // A chunk is a few KB: a repaint at each would be thousands of frames. The
    // first one paints at once, so the screen is not at 0 % while bytes arrive.
    final now = _clock.elapsedMilliseconds;
    if (now - _paintedAt > 100 && mounted) {
      _paintedAt = now;
      setState(() {});
    }
  }

  void _fail() {
    if (mounted) setState(() => _phase = _Phase.failed);
  }

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.downloading;
      _received = 0;
    });
    final cancel = _cancel = NewsCancel();
    final local = _target;
    try {
      if (!await _cached(local)) {
        final bytes = await widget.client.fetchFile(
          widget.post,
          widget.file,
          onProgress: _progress,
          cancel: cancel,
        );
        await widget.cacheDir.create(recursive: true);
        // Written aside and renamed: a play never meets half a file.
        final part = File('${local.path}.part');
        await part.writeAsBytes(bytes, flush: true);
        await part.rename(local.path);
      }
      if (!mounted) return;
      setState(() {
        _local = local;
        _phase = _Phase.playing;
      });
    } on NewsCancelled {
      if (mounted) unawaited(Navigator.of(context).maybePop());
    } on NewsFileUnavailable {
      _fail();
    } on FileSystemException {
      _fail();
    } catch (_) {
      _fail();
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final strings = widget.strings;
    final total = widget.file.size;
    final shown = switch (_phase) {
      _Phase.playing => widget.surface(context, _local!),
      _Phase.failed => _Overlay(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.amber),
          Text(strings.videoFailed, textAlign: TextAlign.center),
          TextButton(
            onPressed: () => unawaited(_start()),
            child: Text(strings.retry),
          ).tagged('news.video.retry'),
        ],
      ),
      _Phase.downloading => _Overlay(
        children: [
          CircularProgressIndicator(
            value: total > 0 ? (_received / total).clamp(0, 1) : null,
          ),
          Text('${total > 0 ? (_received * 100 ~/ total).clamp(0, 100) : 0}%'),
          Text(strings.downloading(_received, total)),
          TextButton(
            onPressed: () => _cancel?.cancel(),
            child: Text(strings.cancel),
          ).tagged('news.video.cancel'),
        ],
      ),
    };
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: strings.sourceName),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(color: Colors.black, child: shown),
            ),
            if (widget.title != null)
              Padding(
                padding: const EdgeInsets.all(DashSpace.lg),
                child: Text(widget.title!, style: t.titleMd),
              ),
          ],
        ),
      ),
    );
  }
}

/// What the video's place says while there is no video: on black, in white.
class _Overlay extends StatelessWidget {
  const _Overlay({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Colors.white),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DashSpace.sm,
          children: children,
        ),
      ),
    ),
  );
}

/// The real player: [VideoPlayerController] on the file, play and pause, and a
/// bar to scrub along.
Widget newsVideoSurface(BuildContext context, File file) =>
    _NewsVideoSurface(file: file);

class _NewsVideoSurface extends StatefulWidget {
  const _NewsVideoSurface({required this.file});

  final File file;

  @override
  State<_NewsVideoSurface> createState() => _NewsVideoSurfaceState();
}

class _NewsVideoSurfaceState extends State<_NewsVideoSurface> {
  late final VideoPlayerController _controller;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.file)
      ..addListener(() => mounted ? setState(() {}) : null);
    _controller.initialize().then((_) => _controller.play()).catchError((
      Object e,
    ) {
      if (mounted) setState(() => _error = e);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _clock(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final value = _controller.value;
    if (_error != null) {
      return const Center(
        child: Icon(Icons.error_outline, color: Colors.white),
      );
    }
    if (!value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
        ),
        Container(
          color: const Color(0x99000000),
          padding: const EdgeInsets.symmetric(horizontal: DashSpace.sm),
          child: Row(
            children: [
              IconButton(
                icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                color: Colors.white,
                onPressed: () =>
                    value.isPlaying ? _controller.pause() : _controller.play(),
              ).tagged('news.video.play_pause'),
              Expanded(
                child: VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: DashSpace.md),
                ),
              ),
              Text(
                '${_clock(value.position)} / ${_clock(value.duration)}',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
