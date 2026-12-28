/// ONE SCREEN, NEVER A SCROLL (3.265.0 – his words of 28-12-2026: "home screen mala scroll nahi zali pahije na ubhi na aadwi, konta hi mobile aso, foldable asla tari").
/// The child is laid out at the width there is. Shorter than the height: it is drawn up to [grow] bigger, then the room left goes between its parts (its Column's `spaceBetween`), [spare] at most. Taller: it is laid out a little wider and drawn that much
/// smaller, so that it fills the width and ends exactly at the height – nothing is ever cut, nothing ever scrolls.
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class OneScreen extends SingleChildRenderObjectWidget {
  const OneScreen({super.key, this.spare = 90, this.grow = 1.2, required Widget super.child});
  final double spare;

  /// how much bigger it may be drawn where there is room
  final double grow;
  @override
  RenderObject createRenderObject(BuildContext context) => RenderOneScreen(spare, grow);
  @override
  void updateRenderObject(BuildContext context, RenderOneScreen r) => r
    ..spare = spare
    ..grow = grow;
}

class RenderOneScreen extends RenderBox with RenderObjectWithChildMixin<RenderBox> {
  RenderOneScreen(this._spare, this._grow);
  double _spare, _grow;
  set grow(double v) {
    if (v == _grow) return;
    _grow = v;
    markNeedsLayout();
  }

  set spare(double v) {
    if (v == _spare) return;
    _spare = v;
    markNeedsLayout();
  }

  /// how much smaller it is drawn (1: its own size)
  double scale = 1;

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! BoxParentData) child.parentData = BoxParentData();
  }

  @override
  bool get sizedByParent => true;
  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    final c = child;
    scale = 1;
    if (c == null || size.isEmpty) return;
    final w = size.width, h = size.height;
    c.layout(BoxConstraints.tightFor(width: w), parentUsesSize: true);
    var h0 = c.size.height;
    // much room left (a tall phone, an unfolded one): everything a little bigger first
    if (h0 * 1.04 < h && _grow > 1) {
      scale = math.min(_grow, h / h0);
      c.layout(BoxConstraints.tightFor(width: w / scale), parentUsesSize: true);
      if (c.size.height * scale > h) scale = math.max(1, h / c.size.height); // (narrower: a line more)
      c.layout(BoxConstraints.tightFor(width: w / scale), parentUsesSize: true);
      h0 = c.size.height;
      final more = math.min(h / scale - h0, _spare);
      if (more > 1) c.layout(BoxConstraints(minWidth: w / scale, maxWidth: w / scale, minHeight: h0 + more), parentUsesSize: true); // (never a tight height: the child would grow alone, unseen here)
      if (c.size.height * scale > h + .5) scale = h / c.size.height;
    } else if (h0 <= h) {
      final more = math.min(h - h0, _spare);
      if (more > 1) c.layout(BoxConstraints(minWidth: w, maxWidth: w, minHeight: h0 + more), parentUsesSize: true); // (never a tight height: the child would grow alone, unseen here)
    } else {
      // laid out wider its words take fewer lines: three looks are enough to come close; the last one always fits
      var lo = h / h0, s = lo;
      for (var i = 0; i < 3; i++) {
        c.layout(BoxConstraints.tightFor(width: w / s), parentUsesSize: true);
        final fit = h / c.size.height;
        if (fit < s) {
          s = fit;
        } else {
          lo = s;
          if (fit - s < .012) break;
          s = (s + fit) / 2;
        }
      }
      c.layout(BoxConstraints.tightFor(width: w / s), parentUsesSize: true);
      if (c.size.height * s > h + .5) {
        s = math.min(lo, h / h0);
        c.layout(BoxConstraints.tightFor(width: w / s), parentUsesSize: true);
      }
      scale = math.min(s, h / c.size.height);
    }
    (c.parentData! as BoxParentData).offset = Offset((w - c.size.width * scale) / 2, 0);
  }

  Matrix4 get _m {
    final o = (child!.parentData! as BoxParentData).offset;
    return Matrix4.translationValues(o.dx, o.dy, 0)..multiply(Matrix4.diagonal3Values(scale, scale, 1));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    layer = context.pushTransform(needsCompositing, offset, _m, (c, o) => c.paintChild(child!, o), oldLayer: layer is TransformLayer ? layer as TransformLayer? : null);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => child != null && result.addWithPaintTransform(transform: _m, position: position, hitTest: (r, p) => child!.hitTest(r, position: p));

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) => transform.multiply(_m);
}
