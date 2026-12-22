import 'package:flutter/widgets.dart';

/// The icon sizes: every `Icon(size:)` and `iconSize` is one of these.
///
/// A 4 dp grid like [DashSpace], with no two steps closer than 4 dp. The app
/// had icons at 12, 13, 14, 15, 16, 18, 19, 20, 22, 24 and 26 dp side by side,
/// which no one could tell apart and no rule could hold.
abstract final class DashIcon {
  /// Inside a pill, a counter or a one-line caption.
  static const double xs = 12;

  /// Beside body text.
  static const double sm = 16;

  /// The standard action or row icon.
  static const double md = 20;

  /// A toolbar or a tile's lead icon.
  static const double lg = 24;

  /// A hero glyph in an empty state or a big control.
  static const double xl = 32;

  /// The glyph of a full-screen empty or error state.
  static const double xxl = 48;
}

/// The corner radii of surfaces and controls, on the same 4 dp grid.
abstract final class DashRadius {
  /// A thumb, a bar's end, a tag.
  static const double xs = 4;

  /// A small chip, a swatch, a menu row.
  static const double sm = 8;

  /// A field, a button, a tile.
  static const double md = 12;

  /// A card.
  static const double lg = 16;

  /// A sheet, a banner, a dialog.
  static const double xl = 20;

  /// Fully round, whatever the height: a capsule, a dot.
  static const double pill = 999;
}

/// The alpha an ink or an accent takes when it is a wash, an outline or a scrim:
/// eight steps, named for the job, so two screens that mean the same thing cannot
/// drift to 0.16 and 0.18. A value in between takes the nearest.
abstract final class DashAlpha {
  /// A hover, a splash or a track: barely there.
  static const double faint = 0.08;

  /// The fill of a selected or tinted surface: an accent over the card.
  static const double wash = 0.14;

  /// A disabled ink, a muted outline, a divider on a picture.
  static const double soft = 0.32;

  /// The outline of a washed surface.
  static const double outline = 0.4;

  /// What dims the screen behind a dialog or a floating control.
  static const double scrim = 0.5;

  /// A secondary ink over a picture or over an accent.
  static const double strong = 0.7;

  /// A surface that is almost opaque but lets the ground show.
  static const double heavy = 0.85;

  /// A surface laid over a picture that must still read: a badge on a camera
  /// image, a bar over a canvas.
  static const double cover = 0.95;
}

/// The font sizes of the type scale ([DashTokens]'s text styles are built from
/// these); a `fontSize:` anywhere else is one of these too.
abstract final class DashFontSize {
  static const double micro = 11;
  static const double label = 12;
  static const double body = 13;
  static const double title = 14;
  static const double lead = 16;
  static const double heading = 18;
  static const double display = 20;
  static const double hero = 26;

  /// A reading read across a room: a temperature, a percentage.
  static const double numeral = 40;
}

/// The font weights: every `fontWeight` is one of these four, a step of 100 apart
/// at least. A weight in between (450, 550, 800) takes the nearest.
abstract final class DashWeight {
  /// Running text.
  static const FontWeight regular = FontWeight.w400;

  /// A quieter label, a second line.
  static const FontWeight medium = FontWeight.w500;

  /// A name, a value, a row's title.
  static const FontWeight semibold = FontWeight.w600;

  /// A heading, a number meant to be read across a room.
  static const FontWeight bold = FontWeight.w700;
}

/// The heights of a linear progress bar: a hairline in a list row, a thick bar
/// on a card.
abstract final class DashBar {
  static const double thin = 4;
  static const double thick = 8;
}

/// Line heights (a multiple of the font size) for text that must hold a fixed
/// number of lines.
abstract final class DashLeading {
  /// Two lines of a hint that sit tighter than the font's own spacing.
  static const double snug = 1.25;
}

/// The size of a box: a swatch, a thumbnail, a tile, a chart, a strip. One ladder
/// for every width, height, minimum and maximum, named by what it measures in dp.
///
/// The steps widen as they grow, so no two are close enough to mistake: 4 apart to
/// 24, 8 apart to 80, 16 to 128, then 32 or more. A size between two takes the
/// nearer, the larger on a tie. A touch target is `kMinInteractiveDimension`
/// (48, which is [d48]) and a gap is `DashSpace`, never one of these.
abstract final class DashSize {
  static const double d4 = 4;
  static const double d8 = 8;
  static const double d12 = 12;
  static const double d16 = 16;
  static const double d20 = 20;
  static const double d24 = 24;
  static const double d32 = 32;
  static const double d40 = 40;
  static const double d48 = 48;
  static const double d56 = 56;
  static const double d64 = 64;
  static const double d72 = 72;
  static const double d80 = 80;
  static const double d96 = 96;
  static const double d112 = 112;
  static const double d128 = 128;
  static const double d160 = 160;
  static const double d192 = 192;
  static const double d240 = 240;
  static const double d320 = 320;
}

/// Letter spacing: a heading drawn tight, a label a little open, an upper-case
/// caption wide, a spaced code (a PIN, a serial) wider still.
abstract final class DashTracking {
  static const double tight = -0.4;
  static const double label = 0.4;
  static const double caps = 1.2;
  static const double wide = 4;
}

/// The width of a line: a border or a stroked arc.
abstract final class DashStroke {
  /// A hairline border.
  static const double hairline = 1;

  /// A selected border, a gauge's arc.
  static const double regular = 2;

  /// A heavy ring.
  static const double heavy = 4;
}

/// The blur of a shadow.
abstract final class DashBlur {
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 16;
}

/// The elevation of a surface that floats above the screen: a menu, a sheet, a
/// dialog. A flat surface has none.
abstract final class DashElevation {
  static const double raised = 8;
}

/// From this text scale up a layout stops fitting its design and reflows: a
/// row becomes a column, a pill drops below its title, a list scrolls whole.
const double dashLargeTextScale = 1.3;

/// Whether the system text size is above [dashLargeTextScale].
bool dashLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > dashLargeTextScale;

/// How long things take to move, and how they ease.
///
/// One timing for everything that follows data — a bar, a ring, a digit — so a
/// frame that changes several of them moves them together instead of one after
/// the other. Every animation reads its duration through [of], which is zero
/// when the person turned animations off in the system settings ("Remove
/// animations" on Android): the end state is then painted at once.
abstract final class DashMotion {
  /// A value that follows data: a progress bar, a ring, a rolling digit.
  static const Duration value = Duration(milliseconds: 450);

  /// A surface arriving: a card on first load.
  static const Duration enter = Duration(milliseconds: 500);

  /// A colour changing hands: a tile going from ready to failed.
  static const Duration tint = Duration(milliseconds: 400);

  /// One whole screen replacing another: Material's fade through, 90 ms out and
  /// 210 ms in.
  static const Duration screen = Duration(milliseconds: 300);

  /// A dialog arriving: a fade and a short grow. Shorter than [screen], because
  /// a question that sits in the middle of the screen should not make anyone wait.
  static const Duration dialog = Duration(milliseconds: 200);

  /// The gap between two surfaces arriving one after another.
  static const Duration stagger = Duration(milliseconds: 80);

  /// Fast out, long settle: for a value that has somewhere to be.
  static const Curve curve = Cubic(0.3, 0.7, 0.2, 1);

  /// Softer start: for a surface arriving.
  static const Curve enterCurve = Cubic(0.2, 0.8, 0.2, 1);

  /// Whether the system asks for no animations.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or [Duration.zero] where animations are off.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
