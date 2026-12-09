import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'news_strings.dart';

/// One entry of the inbox. With a picture or a video's still the card of the
/// thumbnail beside the title (C); without one the plain card (A), the same as
/// an entry of the server.
class NewsCard extends StatelessWidget {
  const NewsCard({
    super.key,
    required this.post,
    required this.text,
    required this.dateText,
    required this.strings,
    required this.onTap,
    this.unread = false,
    this.loadThumbnail,
  });

  final NewsPost post;

  /// The post's text in the reader's language.
  final NewsText text;
  final String dateText;
  final NewsStrings strings;
  final VoidCallback onTap;
  final bool unread;

  /// The cover's bytes, verified. Without it a post with a cover is shown as
  /// card A: the card does not wait for a picture to draw its words.
  final Future<Uint8List> Function()? loadThumbnail;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final cover = post.cover;
    final load = loadThumbnail;
    final level = switch (post.level) {
      NewsLevel.important => DashPill(
        label: strings.levelImportant,
        accent: t.warning,
        accentInk: t.warningInk,
        dense: true,
      ),
      NewsLevel.critical => DashPill(
        label: strings.levelCritical,
        accent: t.danger,
        accentInk: t.dangerInk,
        dense: true,
      ),
      NewsLevel.info => null,
    };
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.title,
          style: t.titleMd.copyWith(
            color: unread ? t.textPrimary : t.textSecondary,
          ),
        ),
        const SizedBox(height: DashSpace.xs),
        Text(dateText, style: t.monoMicro.copyWith(color: t.textTertiary)),
      ],
    );
    return TappableCard(
      id: 'news.item',
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NewsSourceLine(
            icon: Icons.rss_feed,
            name: strings.sourceName,
            color: t.accentInk,
            chips: [
              ?level,
              if (unread)
                DashPill(
                  label: strings.newLabel,
                  accent: t.accent,
                  accentInk: t.accentInk,
                  dense: true,
                ),
            ],
          ),
          Divider(height: DashSpace.lg, color: t.hairline),
          if (cover != null && load != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: words),
                const SizedBox(width: DashSpace.md),
                NewsThumbnail(load: load, video: cover.video),
              ],
            )
          else
            words,
        ],
      ),
    );
  }
}

/// Where an entry comes from, with its chips at the end of the same line. When
/// both do not fit, the chips move below and stay at the end.
class NewsSourceLine extends StatelessWidget {
  const NewsSourceLine({
    super.key,
    required this.icon,
    required this.name,
    required this.color,
    required this.chips,
  });

  final IconData icon;
  final String name;
  final Color color;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.end,
      spacing: DashSpace.sm,
      overflowSpacing: DashSpace.xs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: DashIcon.sm, color: color),
            const SizedBox(width: DashSpace.sm),
            Flexible(
              child: Text(name, style: t.bodyBold.copyWith(color: color)),
            ),
          ],
        ),
        Wrap(spacing: DashSpace.sm, runSpacing: DashSpace.xs, children: chips),
      ],
    );
  }
}

/// A post's cover as a small square, loaded once however often the list
/// rebuilds. Until it has come, or when it cannot, a placeholder: a broken
/// picture drawn at row height reads as a broken app.
class NewsThumbnail extends StatefulWidget {
  const NewsThumbnail({super.key, required this.load, required this.video});

  /// The verified bytes of the cover file.
  final Future<Uint8List> Function() load;

  /// The picture is a video's still, which gets a play mark.
  final bool video;

  static const double size = DashSize.d72;

  @override
  State<NewsThumbnail> createState() => _NewsThumbnailState();
}

class _NewsThumbnailState extends State<NewsThumbnail> {
  late final Future<Uint8List> _bytes = widget.load();

  @override
  Widget build(BuildContext context) {
    const size = NewsThumbnail.size;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            final data = snapshot.data;
            final tile = data == null
                ? ThumbnailPlaceholder(
                    size: size,
                    icon: snapshot.hasError
                        ? Icons.broken_image_outlined
                        : Icons.image_outlined,
                  )
                : ClipRRect(
                    borderRadius: thumbnailRadius(size),
                    child: Image.memory(
                      data,
                      width: size,
                      height: size,
                      cacheWidth: pixels,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => const ThumbnailPlaceholder(
                        size: size,
                        icon: Icons.broken_image_outlined,
                      ),
                    ),
                  );
            return Stack(
              alignment: Alignment.center,
              children: [
                tile,
                if (widget.video && data != null) const _PlayMark(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlayMark extends StatelessWidget {
  const _PlayMark();

  @override
  Widget build(BuildContext context) => Container(
    width: DashSize.d24,
    height: DashSize.d24,
    decoration: const BoxDecoration(
      color: Color(0xA6000000),
      shape: BoxShape.circle,
    ),
    child: const Icon(Icons.play_arrow, size: DashIcon.md, color: Colors.white),
  );
}
