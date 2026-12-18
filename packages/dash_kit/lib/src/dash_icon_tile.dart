import 'package:material_ui/material_ui.dart';

import 'package:dash_ui/dash_ui.dart';

/// Rounded tinted square holding one glyph: the leading mark of a settings
/// row, a drawer entry, a folder tile, a card header.
///
/// The paint is one decision — the accent at α 0.14 under an `accentInk`
/// glyph — and that is what this widget owns. The geometry is not: the tile
/// runs 36 / 40 / 44 px depending on how dense the row around it is, and a
/// call site whose layout reserves room for the square passes the same
/// constant it reserves in the layout around it.
///
/// When [fill] or [ink] change — a printer going from ready to failed — the tile
/// moves from one colour to the other on [DashMotion.tint], and jumps where the
/// system turns animations off.
class DashIconTile extends StatelessWidget {
  const DashIconTile({
    super.key,
    required this.icon,
    required this.size,
    required this.radius,
    this.iconSize,
    this.ink,
    this.fill,
  });

  final IconData icon;
  final double size;
  final double radius;

  /// Left at Material's default (24) where the call site never set one.
  final double? iconSize;

  /// Glyph colour, when the tile marks something the accent would not.
  final Color? ink;

  /// Fill behind the glyph. Pass one only together with [ink]: the pair is what
  /// reads as a single state (offline, a fault, a plate waiting).
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final duration = DashMotion.of(context, DashMotion.tint);
    return AnimatedContainer(
      duration: duration,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill ?? t.accent.withValues(alpha: DashAlpha.wash),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: ink ?? t.accentInk),
        duration: duration,
        builder: (context, color, _) =>
            Icon(icon, size: iconSize, color: color),
      ),
    );
  }
}
