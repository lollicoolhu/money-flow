import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';

/// One node in a Sankey column (income source / account / destination).
class FlowItem {
  final String name;
  final double value;
  final Color color;
  const FlowItem(this.name, this.value, this.color);
}

/// Sankey "资金流向" diagram: income sources → accounts → destinations.
///
/// Ported from the design's `buildFlow`: the long tail of each column is
/// collapsed into a single "其他" node, ribbons tile the middle column's edges
/// by source / destination share, and only nodes tall enough to read are
/// labelled.
class SankeyFlowDiagram extends StatelessWidget {
  final List<FlowItem> sources;
  final List<FlowItem> accounts;
  final List<FlowItem> dests;
  final bool hideAmounts;
  final double height;

  const SankeyFlowDiagram({
    super.key,
    required this.sources,
    required this.accounts,
    required this.dests,
    required this.hideAmounts,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SankeyPainter(
          sources: sources,
          accounts: accounts,
          dests: dests,
          colors: c,
          hide: hideAmounts,
        ),
      ),
    );
  }
}

class _Node {
  final FlowItem item;
  final double x, y, w, h;
  const _Node(this.item, this.x, this.y, this.w, this.h);
  double get cy => y + h / 2;
}

class _SankeyPainter extends CustomPainter {
  final List<FlowItem> sources;
  final List<FlowItem> accounts;
  final List<FlowItem> dests;
  final FlowColors colors;
  final bool hide;

  // viewBox geometry from the design
  static const double _vbW = 1000, _vbH = 470;
  static const double _top = 26, _availH = 414, _gap = 14;

  _SankeyPainter({
    required this.sources,
    required this.accounts,
    required this.dests,
    required this.colors,
    required this.hide,
  });

  List<FlowItem> _cap(List<FlowItem> arr, int maxN, String label, Color color) {
    final a = [...arr]..sort((p, q) => q.value.compareTo(p.value));
    if (a.length <= maxN) return a;
    final keep = a.sublist(0, maxN - 1);
    final rest = a.sublist(maxN - 1).fold<double>(0, (s, o) => s + o.value);
    keep.add(FlowItem(label, rest, color));
    return keep;
  }

  List<_Node> _layout(List<FlowItem> arr, double x, double w) {
    final n = arr.length;
    if (n == 0) return [];
    final tot = arr.fold<double>(0, (s, o) => s + o.value);
    final unit = (_availH - (n - 1) * _gap) / (tot <= 0 ? 1 : tot);
    double y = _top;
    final out = <_Node>[];
    for (final o in arr) {
      final h = math.max(o.value * unit, 3.0);
      out.add(_Node(o, x, y, w, h));
      y += h + _gap;
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sxK = size.width / _vbW;
    final syK = size.height / _vbH;
    double sx(double x) => x * sxK;
    double sy(double y) => y * syK;

    final S = _cap(sources, 4, '其他收入', colors.gold);
    final A = _cap(accounts, 5, '其他账户', colors.muted);
    final D = _cap(dests, 6, '其他去向', colors.muted);

    final L = _layout(S, 150, 12);
    final M = _layout(A, 500, 12);
    final R = _layout(D, 838, 12);

    if (M.isEmpty) return;

    Path ribbon(double x0, double yt0, double yb0, double x1, double yt1,
        double yb1) {
      final cx = (x0 + x1) / 2;
      final p = Path();
      p.moveTo(sx(x0), sy(yt0));
      p.cubicTo(sx(cx), sy(yt0), sx(cx), sy(yt1), sx(x1), sy(yt1));
      p.lineTo(sx(x1), sy(yb1));
      p.cubicTo(sx(cx), sy(yb1), sx(cx), sy(yb0), sx(x0), sy(yb0));
      p.close();
      return p;
    }

    final midTop = M.first.y;
    final midSpan = (M.last.y + M.last.h) - midTop;

    // left ribbons: sources → middle, tiled by source share
    final srcTot = S.fold<double>(0, (s, o) => s + o.value);
    if (srcTot > 0) {
      double cl = midTop;
      for (final s in L) {
        final sh = s.item.value / srcTot * midSpan;
        final yt = cl, yb = cl + sh;
        cl = yb;
        canvas.drawPath(
          ribbon(s.x + s.w, s.y, s.y + s.h, M.first.x, yt, yb),
          Paint()..color = s.item.color.withOpacity(0.30),
        );
      }
    }

    // right ribbons: middle → destinations, tiled by destination share
    final dstTot = D.fold<double>(0, (s, o) => s + o.value);
    if (dstTot > 0) {
      double cr = midTop;
      for (final r in R) {
        final sh = r.item.value / dstTot * midSpan;
        final yt = cr, yb = cr + sh;
        cr = yb;
        canvas.drawPath(
          ribbon(M.first.x + M.first.w, yt, yb, r.x, r.y, r.y + r.h),
          Paint()..color = r.item.color.withOpacity(0.26),
        );
      }
    }

    // nodes
    for (final n in [...L, ...M, ...R]) {
      final rect = Rect.fromLTRB(sx(n.x), sy(n.y), sx(n.x + n.w), sy(n.y + n.h));
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()..color = n.item.color,
      );
    }

    // labels
    final pad = sx(11);
    String fl(double v) => hide ? '••••' : '¥${FlowFormat.group(v, decimals: 0)}';

    for (final s in L.where((n) => n.h >= 13)) {
      _paintLabel(
        canvas,
        name: s.item.name,
        sub: fl(s.item.value),
        anchorX: sx(s.x) - pad,
        anchorY: sy(s.cy),
        align: TextAlign.right,
        rightAligned: true,
      );
    }
    for (final r in R.where((n) => n.h >= 13)) {
      _paintLabel(
        canvas,
        name: r.item.name,
        sub: fl(r.item.value),
        anchorX: sx(r.x + r.w) + pad,
        anchorY: sy(r.cy),
        align: TextAlign.left,
        rightAligned: false,
      );
    }
    for (final m in M.where((n) => n.h >= 22)) {
      _paintMidLabel(canvas, m.item.name, sx(m.x + m.w / 2), sy(m.cy));
    }
  }

  void _paintLabel(
    Canvas canvas, {
    required String name,
    required String sub,
    required double anchorX,
    required double anchorY,
    required TextAlign align,
    required bool rightAligned,
  }) {
    final namePainter = TextPainter(
      text: TextSpan(
        text: name,
        style: FlowType.manrope(
          size: 14,
          weight: FontWeight.w700,
          color: colors.text,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final subPainter = TextPainter(
      text: TextSpan(
        text: sub,
        style: FlowType.manrope(size: 11.5, color: colors.muted),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();

    final totalH = namePainter.height + subPainter.height;
    final top = anchorY - totalH / 2;
    double nameX = anchorX, subX = anchorX;
    if (rightAligned) {
      nameX = anchorX - namePainter.width;
      subX = anchorX - subPainter.width;
    }
    namePainter.paint(canvas, Offset(nameX, top));
    subPainter.paint(canvas, Offset(subX, top + namePainter.height));
  }

  void _paintMidLabel(Canvas canvas, String text, double cx, double cy) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: FlowType.manrope(
          size: 12,
          weight: FontWeight.w700,
          color: Colors.white,
          shadows: const [
            Shadow(color: Color(0xB3000000), blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(-math.pi / 2);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SankeyPainter old) {
    return old.sources != sources ||
        old.accounts != accounts ||
        old.dests != dests ||
        old.hide != hide ||
        old.colors.brightness != colors.brightness;
  }
}
