import 'package:material_ui/material_ui.dart';

import 'dash_tokens.dart';

import 'dash_rolling_text.dart';
import 'dash_scale.dart';
import 'dash_space.dart';

/// Full-screen gradient backdrop. Wrap a transparent [Scaffold] in it so the
/// gradient shows through the app bar and the body.
class DashBackground extends StatelessWidget {
  const DashBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: t.backgroundGradient),
      child: child,
    );
  }
}

/// Transparent app bar with the design's bold, tightly tracked title, for use
/// inside a [DashBackground] and a transparent [Scaffold].
///
/// [titleWidget] replaces the text title when given — a wordmark, say.
AppBar dashAppBar(
  BuildContext context, {
  String? title,
  Widget? titleWidget,
  List<Widget>? actions,
  Widget? leading,
  PreferredSizeWidget? bottom,
  bool automaticallyImplyLeading = true,
}) {
  final t = DashTokens.of(context);
  return AppBar(
    elevation: 0,
    scrolledUnderElevation: 0,
    automaticallyImplyLeading: automaticallyImplyLeading,
    leading: leading,
    iconTheme: IconThemeData(color: t.textPrimary),
    title:
        titleWidget ??
        Text(
          title ?? '',
          style: TextStyle(
            fontFamily: DashTokens.fontUi,
            fontSize: DashFontSize.hero,
            fontWeight: DashWeight.bold,
            letterSpacing: DashTracking.tight,
            color: t.textPrimary,
          ),
        ),
    actions: actions,
    bottom: bottom,
  );
}

/// Small rounded status pill, tinted with an accent.
class DashPill extends StatelessWidget {
  const DashPill({
    super.key,
    required this.label,
    required this.accent,
    this.accentInk,
    this.leadingDot = false,
    this.icon,
    this.dense = false,
    this.rolling = false,
  });

  final String label;

  /// The swatch the pill is filled and outlined with, at low alpha.
  final Color accent;

  /// The swatch its label and icon are painted with. Defaults to [accent],
  /// which is wrong for the vivid swatches — pass the matching `…Ink` token.
  final Color? accentInk;

  final bool leadingDot;
  final IconData? icon;

  /// A marker crowded in beside a title or wrapped several to a row, rather
  /// than a badge standing on its own.
  final bool dense;

  /// A label that is a figure which changes while it is on screen (a count): the
  /// characters that change roll in, see [DashRollingText].
  final bool rolling;

  @override
  Widget build(BuildContext context) {
    final ink = accentInk ?? accent;
    final style = TextStyle(
      fontFamily: DashTokens.fontUi,
      fontSize: dense ? DashFontSize.micro : DashFontSize.label,
      fontWeight: dense ? DashWeight.semibold : DashWeight.bold,
      letterSpacing: dense ? 0 : DashTracking.label,
      color: ink,
    );
    final text = rolling
        ? DashRollingText(label, maxLines: null, style: style)
        : Text(label, style: style);
    return Container(
      padding: dense
          ? const EdgeInsets.symmetric(
              horizontal: DashSpace.sm,
              vertical: DashSpace.xs,
            )
          : const EdgeInsets.symmetric(
              horizontal: DashSpace.md,
              vertical: DashSpace.xs,
            ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: DashAlpha.wash),
        borderRadius: BorderRadius.circular(DashRadius.xl),
        border: Border.all(color: accent.withValues(alpha: DashAlpha.outline)),
      ),
      // A label as long as its room (a cause, a profile name at 200 % text)
      // wraps; with no limit above it the pill is as wide as the label.
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingDot) ...[
              Container(
                width: DashSize.d8,
                height: DashSize.d8,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: DashSpace.xs),
            ] else if (icon != null) ...[
              Icon(icon, size: DashIcon.xs, color: ink),
              const SizedBox(width: DashSpace.xs),
            ],
            if (constraints.hasBoundedWidth) Flexible(child: text) else text,
          ],
        ),
      ),
    );
  }
}

/// Field chrome for form screens: a rounded [DashTokens.subCard] fill with a
/// hairline border that turns to the accent on focus.
InputDecoration dashFieldDecoration(
  DashTokens t, {
  String? labelText,
  String? hintText,
  String? helperText,
  String? errorText,
  String? suffixText,
  Widget? suffixIcon,
  Widget? prefixIcon,
}) {
  final radius = BorderRadius.circular(DashRadius.lg);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    // M3's dense inset without `isDense`: only a non-dense decorator draws its
    // border at least 48 dp tall. A dense one with a 48 dp `constraints` grew
    // the layout box and still drew 44, a step next to any field with an icon.
    isDense: false,
    contentPadding: const EdgeInsetsDirectional.fromSTEB(
      DashSpace.md,
      DashSpace.lg,
      DashSpace.md,
      DashSpace.sm,
    ),
    filled: true,
    fillColor: t.subCard,
    labelText: labelText,
    hintText: hintText,
    helperText: helperText,
    errorText: errorText,
    suffixText: suffixText,
    suffixIcon: suffixIcon,
    prefixIcon: prefixIcon,
    labelStyle: TextStyle(
      fontFamily: DashTokens.fontUi,
      fontSize: DashFontSize.body,
      fontWeight: DashWeight.semibold,
      color: t.textSecondary,
    ),
    floatingLabelStyle: TextStyle(
      fontFamily: DashTokens.fontUi,
      fontSize: DashFontSize.body,
      fontWeight: DashWeight.semibold,
      color: t.accentInk,
    ),
    hintStyle: TextStyle(fontFamily: DashTokens.fontUi, color: t.textTertiary),
    helperStyle: TextStyle(
      fontFamily: DashTokens.fontUi,
      fontSize: DashFontSize.micro,
      color: t.textTertiary,
    ),
    suffixStyle: TextStyle(
      fontFamily: DashTokens.fontMono,
      fontSize: DashFontSize.label,
      color: t.textTertiary,
    ),
    border: border(t.subCardBorder),
    enabledBorder: border(t.subCardBorder),
    focusedBorder: border(t.accent, 1.5),
    errorBorder: border(t.danger),
    focusedErrorBorder: border(t.danger, 1.5),
  );
}

/// The primary call to action: a solid accent fill with [DashTokens.onAccent]
/// ink.
ButtonStyle dashPrimaryButtonStyle(DashTokens t) => FilledButton.styleFrom(
  backgroundColor: t.accent,
  foregroundColor: t.onAccent,
  disabledBackgroundColor: t.accent.withValues(alpha: DashAlpha.soft),
  disabledForegroundColor: t.onAccent.withValues(alpha: DashAlpha.scrim),
  textStyle: const TextStyle(
    fontFamily: DashTokens.fontUi,
    fontSize: DashFontSize.title,
    fontWeight: DashWeight.bold,
  ),
  // The horizontal padding is for auto-width buttons such as dialog actions; a
  // full-width button centres its label regardless.
  padding: const EdgeInsets.symmetric(
    horizontal: DashSpace.lg,
    vertical: DashSpace.lg,
  ),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(DashRadius.lg),
  ),
);

/// A call to action that destroys something: [dashPrimaryButtonStyle] in red,
/// with the fill and the label both chosen to read.
/// The answer that backs out: [dashPrimaryButtonStyle]'s shape and padding, so
/// it stands the same height as the button beside it, on a quiet fill of the
/// text colour.
ButtonStyle dashNeutralButtonStyle(DashTokens t) =>
    dashPrimaryButtonStyle(t).copyWith(
      backgroundColor: WidgetStatePropertyAll(
        t.textPrimary.withValues(alpha: DashAlpha.faint),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? t.textTertiary
            : t.textPrimary,
      ),
      overlayColor: WidgetStatePropertyAll(
        t.textPrimary.withValues(alpha: DashAlpha.faint),
      ),
    );

ButtonStyle dashDangerButtonStyle(DashTokens t) =>
    dashPrimaryButtonStyle(t).copyWith(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? t.dangerInk.withValues(alpha: DashAlpha.soft)
            : t.dangerInk,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? t.onDanger.withValues(alpha: DashAlpha.scrim)
            : t.onDanger,
      ),
    );
