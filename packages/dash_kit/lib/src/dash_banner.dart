import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dash_ui/dash_ui.dart';

import 'dash_icon_tile.dart';

/// What a [DashBanner] reports, as the colour of its tile.
enum DashBannerTone { error, warning, info }

/// The one look of a banner: a short statement of what is wrong (or worth
/// knowing) and, when there is something to open, the way to it.
///
/// A tinted tile with a glyph, a bold [title] and an optional quieter
/// [subtitle]. With an [onTap] the whole row is the target (at least 48 dp tall)
/// and ends in a chevron; there is no button in the row, so a long line has the
/// full width at 200 % text instead of competing with one for it (a [trailing]
/// control takes its own width, and that is the caller's choice). Without an
/// [onTap] it is a plain statement.
///
/// [actionLabel] names what the tap does, in the accent ink under the text: for a
/// tap whose verb is not obvious from the title ("Sign in", "Restart"). With no
/// [onTap] (the action is under way, or not offered yet) it is drawn in the
/// quiet ink, as a disabled button would be.
/// [trailing] is a control of its own at the end (a dismiss button): outside the
/// row's target and outside its merged semantics, so it stays a button of its own
/// and a tap on it never reaches [onTap].
///
/// [announce] reads the banner out when it appears: for the answer to the tap
/// just made, as [InlineNote] does.
class DashBanner extends StatelessWidget {
  const DashBanner({
    super.key,
    required this.id,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.trailing,
    this.icon,
    this.tone = DashBannerTone.error,
    this.onTap,
    this.announce = false,
  });

  /// The name the tap records under in the diagnostic log.
  final String id;
  final String title;
  final String? subtitle;
  final String? actionLabel;

  /// A control at the end of the row, a 48 dp one (an `IconButton`): not part of
  /// the target [onTap] opens.
  final Widget? trailing;

  /// Replaces the tone's own glyph.
  final IconData? icon;
  final DashBannerTone tone;

  /// `null` leaves the banner a statement with nothing to open.
  final VoidCallback? onTap;
  final bool announce;

  static const double _tile = 40;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final (fill, ink, glyph) = switch (tone) {
      DashBannerTone.error => (
        t.danger,
        t.dangerInk,
        Icons.warning_amber_rounded,
      ),
      DashBannerTone.warning => (
        t.warning,
        t.warningInk,
        Icons.warning_amber_rounded,
      ),
      DashBannerTone.info => (
        t.accentBlue,
        t.accentBlueInk,
        Icons.info_outline,
      ),
    };
    final body = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        DashSpace.md,
        DashSpace.sm,
        trailing == null ? DashSpace.sm : DashSpace.xs,
        DashSpace.sm,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Row(
          children: [
            DashIconTile(
              icon: icon ?? glyph,
              size: _tile,
              radius: DashRadius.md,
              ink: ink,
              fill: fill.withValues(alpha: DashAlpha.wash),
            ),
            const SizedBox(width: DashSpace.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.bodyStrong),
                  if (subtitle case final subtitle?)
                    Text(subtitle, style: t.bodySoft),
                  if (actionLabel case final action?)
                    Text(
                      action,
                      style: t.bodyStrong.copyWith(
                        color: onTap == null ? t.textTertiary : t.accentInk,
                      ),
                    ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right, color: t.textSecondary),
          ],
        ),
      ),
    );
    final target = onTap == null
        ? body
        : logTag(
            id,
            InkWell(
              // Square on the side that meets [trailing]: a rounded seam in
              // the middle of the card would clip the ripple there.
              borderRadius: trailing == null
                  ? BorderRadius.circular(DashRadius.lg)
                  : const BorderRadiusDirectional.horizontal(
                      start: Radius.circular(DashRadius.lg),
                    ).resolve(Directionality.of(context)),
              onTap: onTap,
              child: body,
            ),
          );
    // Both flags sit inside the merge: MergeSemantics is a semantic boundary,
    // so a live region outside it would be an empty node of its own. InkWell
    // gives the tap but not the button role. [trailing] stays outside it.
    final content = MergeSemantics(
      child: Semantics(
        button: onTap != null,
        liveRegion: announce,
        child: target,
      ),
    );
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: t.subCardBox(DashRadius.lg),
        child: trailing == null
            ? content
            : Row(
                children: [
                  Expanded(child: content),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: DashSpace.xs,
                    ),
                    child: trailing,
                  ),
                ],
              ),
      ),
    );
  }
}
