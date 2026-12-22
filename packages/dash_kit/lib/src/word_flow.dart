import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Words laid out like a [Wrap] with [spacing] and [runSpacing], each with a
/// reveal from 0 to 1 that says how much of its room it takes now.
///
/// A [Wrap] cannot do this honestly: it breaks a line by the width a child has at
/// that moment, so a word that is growing starts on the line it will not stay on,
/// drops down part-way through, and a word that is not there still costs its
/// spacing. Here the lines are broken by every word's full width (a word with a
/// reveal above 0 counts as there, a word at 0 does not), so each word is on its
/// final line from its first frame, and the gap between two words is exactly
/// [spacing]. Only what is taken *along the line* and the height of a line follow
/// the reveal: the word after a growing word slides over with it, a line made of
/// growing words grows with them.
///
/// The widget only lays out. A child that should fade or be clipped to its
/// revealed part does so itself, off the same animation. Left to right only: no
/// right-to-left locale is shipped (shortcut: mirror the line when one is).
class WordFlow extends MultiChildRenderObjectWidget {
  const WordFlow({
    super.key,
    required this.spacing,
    required this.runSpacing,
    required this.reveals,
    required super.children,
  });

  final double spacing;
  final double runSpacing;

  /// One animation per child, in the same order, each 0 to 1.
  final List<Animation<double>> reveals;

  @override
  RenderWordFlow createRenderObject(BuildContext context) =>
      RenderWordFlow(spacing, runSpacing, reveals);

  @override
  void updateRenderObject(BuildContext context, RenderWordFlow renderObject) {
    renderObject
      ..spacing = spacing
      ..runSpacing = runSpacing
      ..reveals = reveals;
  }
}

class _FlowParentData extends ContainerBoxParentData<RenderBox> {}

class RenderWordFlow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FlowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FlowParentData> {
  RenderWordFlow(this._spacing, this._runSpacing, this._reveals);

  double _spacing;
  double get spacing => _spacing;
  set spacing(double value) {
    if (value == _spacing) return;
    _spacing = value;
    markNeedsLayout();
  }

  double _runSpacing;
  double get runSpacing => _runSpacing;
  set runSpacing(double value) {
    if (value == _runSpacing) return;
    _runSpacing = value;
    markNeedsLayout();
  }

  List<Animation<double>> _reveals;
  set reveals(List<Animation<double>> value) {
    if (listEquals(value, _reveals)) return;
    if (attached) _unlisten();
    _reveals = value;
    if (attached) _listen();
    markNeedsLayout();
  }

  void _listen() {
    for (final a in _reveals) {
      a.addListener(markNeedsLayout);
    }
  }

  void _unlisten() {
    for (final a in _reveals) {
      a.removeListener(markNeedsLayout);
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _listen();
  }

  @override
  void detach() {
    _unlisten();
    super.detach();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FlowParentData) {
      child.parentData = _FlowParentData();
    }
  }

  double _reveal(int i) =>
      i < _reveals.length ? _reveals[i].value.clamp(0.0, 1.0) : 1.0;

  /// The size, and where each child goes (hidden ones, at zero).
  (Size, List<Offset>) _layout(
    BoxConstraints constraints,
    ChildLayouter layoutChild,
  ) {
    final sizes = <Size>[];
    for (var c = firstChild; c != null; c = childAfter(c)) {
      sizes.add(layoutChild(c, BoxConstraints(maxWidth: constraints.maxWidth)));
    }
    // Lines are broken by full widths: where a word will be, not where it is.
    final lines = <List<int>>[];
    var fullX = 0.0;
    for (var i = 0; i < sizes.length; i++) {
      if (_reveal(i) <= 0) continue;
      final needs =
          (lines.isEmpty || lines.last.isEmpty ? 0 : spacing) + sizes[i].width;
      if (lines.isEmpty || fullX + needs > constraints.maxWidth && fullX > 0) {
        lines.add([]);
        fullX = 0;
      }
      fullX += (lines.last.isEmpty ? 0 : spacing) + sizes[i].width;
      lines.last.add(i);
    }
    final offsets = List<Offset>.filled(sizes.length, Offset.zero);
    var y = 0.0;
    var width = 0.0;
    var earlierLines = 0.0;
    for (final (li, line) in lines.indexed) {
      final lineReveal = line.map(_reveal).reduce(math.max);
      // A gap is there as far as both of its sides are: the word before it may
      // be the one that is leaving, and then the word after it is about to be
      // first on the line, which has none. The same goes for the line above.
      if (li > 0) y += runSpacing * math.min(earlierLines, lineReveal);
      earlierLines = math.max(earlierLines, lineReveal);
      var x = 0.0;
      var lineHeight = 0.0;
      var earlierWords = 0.0;
      for (final (wi, i) in line.indexed) {
        final r = _reveal(i);
        if (wi > 0) x += spacing * math.min(earlierWords, r);
        earlierWords = math.max(earlierWords, r);
        offsets[i] = Offset(x, y);
        x += sizes[i].width * r;
        lineHeight = math.max(lineHeight, sizes[i].height * r);
      }
      width = math.max(width, x);
      y += lineHeight;
    }
    return (
      Size(constraints.constrainWidth(width), constraints.constrainHeight(y)),
      offsets,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, ChildLayoutHelper.dryLayoutChild).$1;

  @override
  void performLayout() {
    final (size, offsets) = _layout(constraints, ChildLayoutHelper.layoutChild);
    this.size = size;
    _partway = [
      for (var i = 0; i < childCount; i++) _reveal(i),
    ].any((r) => r > 0 && r < 1);
    var i = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      (c.parentData! as _FlowParentData).offset = offsets[i++];
    }
  }

  /// Whether any word is part-way: only then does a word paint outside the
  /// room it takes (a line is as tall as its reveal), so only then is it clipped.
  bool _partway = false;

  @override
  double computeMinIntrinsicWidth(double height) {
    var widest = 0.0;
    var i = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      if (_reveal(i++) > 0) {
        widest = math.max(widest, c.getMinIntrinsicWidth(double.infinity));
      }
    }
    return widest;
  }

  @override
  double computeMaxIntrinsicWidth(double height) => _layout(
    const BoxConstraints(),
    ChildLayoutHelper.dryLayoutChild,
  ).$1.width;

  @override
  double computeMinIntrinsicHeight(double width) => _layout(
    BoxConstraints(maxWidth: width),
    ChildLayoutHelper.dryLayoutChild,
  ).$1.height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  // Words that are not there (a reveal of 0) are laid out but sit at the origin:
  // they take no part in the baseline, the paint or a tap.
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    double? best;
    var i = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      if (_reveal(i++) <= 0) continue;
      final d = c.getDistanceToActualBaseline(baseline);
      if (d == null) continue;
      final at = d + (c.parentData! as _FlowParentData).offset.dy;
      best = best == null ? at : math.min(best, at);
    }
    return best;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final offsets = _layout(constraints, ChildLayoutHelper.dryLayoutChild).$2;
    final childConstraints = BoxConstraints(maxWidth: constraints.maxWidth);
    double? best;
    var i = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final at = i++;
      if (_reveal(at) <= 0) continue;
      final d = c.getDryBaseline(childConstraints, baseline);
      if (d == null) continue;
      final y = d + offsets[at].dy;
      best = best == null ? y : math.min(best, y);
    }
    return best;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    var i = childCount - 1;
    for (var c = lastChild; c != null; c = childBefore(c), i--) {
      if (_reveal(i) <= 0) continue;
      final data = c.parentData! as _FlowParentData;
      final hit = result.addWithPaintOffset(
        offset: data.offset,
        position: position,
        hitTest: (result, position) => c!.hitTest(result, position: position),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_partway) {
      context.pushClipRect(
        needsCompositing,
        offset,
        Offset.zero & size,
        _paint,
      );
    } else {
      _paint(context, offset);
    }
  }

  void _paint(PaintingContext context, Offset offset) {
    var i = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      if (_reveal(i++) <= 0) continue;
      context.paintChild(c, (c.parentData! as _FlowParentData).offset + offset);
    }
  }
}
