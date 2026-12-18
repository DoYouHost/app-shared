import 'package:flutter/widgets.dart';

import 'dash_scale.dart';

/// One character that changed between two texts: its [index] in the new text and
/// the character it replaces ([from], null where the old text was shorter).
class RollCell {
  const RollCell(this.index, this.from);

  final int index;
  final String? from;

  @override
  bool operator ==(Object other) =>
      other is RollCell && other.index == index && other.from == from;

  @override
  int get hashCode => Object.hash(index, from);

  @override
  String toString() => 'RollCell($index, $from)';
}

/// The characters of [next] that differ from the ones in the same place in
/// [previous], compared from the right: a number grows to the left, so "99" to
/// "100" keeps the last digit's neighbour where it was. UTF-16 code units, which
/// is what a text layout addresses; the figures this is for are ASCII.
List<RollCell> rollingDiff(String previous, String next) {
  final cells = <RollCell>[];
  for (var i = next.length - 1; i >= 0; i--) {
    final k = previous.length - (next.length - i);
    final was = k >= 0 ? previous[k] : null;
    if (next[i] != was) cells.add(RollCell(i, was));
  }
  return cells.reversed.toList();
}

/// A short figure — a percentage, a clock, a temperature — whose changed
/// characters roll in: the old one leaves upward as the new one arrives from
/// below, and the characters that did not change stand still. "34%" becoming
/// "35%" moves one digit, not the whole text.
///
/// Every character that changes in one update starts in the same frame and runs
/// on [DashMotion.value], so a row of figures that all tick together moves as one.
///
/// Meant for a short figure, on one line or a few. Between updates it is a plain [Text], so a finder, a
/// screen reader and the layout see exactly what they would see without it; the
/// roll only paints over the changed characters for the length of the animation,
/// and the semantics never carry anything but the current text. Where the system
/// turns animations off the text just changes.
class DashRollingText extends StatefulWidget {
  const DashRollingText(
    this.data, {
    super.key,
    this.style,
    this.maxLines = 1,
    this.overflow,
    this.textAlign,
  });

  final String data;
  final TextStyle? style;

  /// Null lets the text wrap as long as it needs, like [Text]; the default is one line.
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  State<DashRollingText> createState() => _DashRollingTextState();
}

class _DashRollingTextState extends State<DashRollingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: DashMotion.value)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _cells = const []);
          }
        });
  late final Animation<double> _eased = CurvedAnimation(
    parent: _controller,
    curve: DashMotion.curve,
  );

  List<RollCell> _cells = const [];

  @override
  void didUpdateWidget(DashRollingText old) {
    super.didUpdateWidget(old);
    if (old.data == widget.data) return;
    if (DashMotion.reduced(context)) {
      _controller.stop();
      _cells = const [];
      return;
    }
    // Compared with what the last build painted, so an update that lands in the
    // middle of a roll starts the next one from there.
    _cells = rollingDiff(old.data, widget.data);
    if (_cells.isEmpty) {
      _controller.stop();
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cells.isEmpty) {
      return Text(
        widget.data,
        style: widget.style,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        textAlign: widget.textAlign,
      );
    }
    final changed = {for (final c in _cells) c.index};
    final base = Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < widget.data.length; i++)
            TextSpan(
              text: widget.data[i],
              // Keeps its room in the line; the painter draws it moving.
              style: changed.contains(i)
                  ? const TextStyle(color: Color(0x00000000))
                  : null,
            ),
        ],
      ),
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      textAlign: widget.textAlign,
    );
    return CustomPaint(
      foregroundPainter: _RollPainter(
        animation: _eased,
        data: widget.data,
        cells: _cells,
        style: DefaultTextStyle.of(context).style.merge(widget.style),
        direction: Directionality.of(context),
        scaler: MediaQuery.textScalerOf(context),
        maxLines: widget.maxLines,
        ellipsis: widget.overflow == TextOverflow.ellipsis,
      ),
      child: base,
    );
  }
}

class _RollPainter extends CustomPainter {
  _RollPainter({
    required this.animation,
    required this.data,
    required this.cells,
    required this.style,
    required this.direction,
    required this.scaler,
    required this.maxLines,
    required this.ellipsis,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final String data;
  final List<RollCell> cells;
  final TextStyle style;
  final TextDirection direction;
  final TextScaler scaler;
  final int? maxLines;
  final bool ellipsis;

  /// How far, as a share of the line, a character travels in and out.
  static const _travel = 0.7;

  TextPainter _glyph(String char, double opacity) {
    final color = (style.color ?? const Color(0xFF000000));
    return TextPainter(
      text: TextSpan(
        text: char,
        style: style.copyWith(
          color: color.withValues(alpha: color.a * opacity),
        ),
      ),
      textDirection: direction,
      textScaler: scaler,
    )..layout();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    // The same layout the text was given, to find where each character sits.
    final layout = TextPainter(
      text: TextSpan(text: data, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: maxLines,
      ellipsis: ellipsis ? '\u2026' : null,
    )..layout(maxWidth: size.width + 0.5);
    for (final cell in cells) {
      final boxes = layout.getBoxesForSelection(
        TextSelection(baseOffset: cell.index, extentOffset: cell.index + 1),
      );
      if (boxes.isEmpty) continue;
      final rect = boxes.first.toRect();
      // Cut short by the ellipsis, or on a line the limit hides: nothing to roll.
      if (rect.right > size.width + 0.5 || (maxLines == 1 && rect.top > 0.5)) {
        continue;
      }
      canvas
        ..save()
        ..clipRect(rect);
      final incoming = _glyph(data[cell.index], t);
      incoming.paint(
        canvas,
        Offset(rect.left, rect.top + (1 - t) * _travel * rect.height),
      );
      final from = cell.from;
      if (from != null && from.trim().isNotEmpty) {
        final outgoing = _glyph(from, 1 - t);
        outgoing.paint(
          canvas,
          Offset(
            rect.left + (rect.width - outgoing.width) / 2,
            rect.top - t * _travel * rect.height,
          ),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RollPainter old) =>
      old.data != data ||
      old.cells != cells ||
      old.style != style ||
      old.direction != direction ||
      old.scaler != scaler;
}
