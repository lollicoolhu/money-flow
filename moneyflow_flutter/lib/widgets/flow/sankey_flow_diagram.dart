import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/flow_theme.dart';
import '../../utils/flow_format.dart';

/// One node in a Sankey column (income source / account / destination).
///
/// Middle (account) nodes also carry [inflow] / [outflow] — this-month money
/// in vs out — so the node can be split into income/expense segments and the
/// tooltip can break down the ratio. They are null for source / dest nodes.
class FlowItem {
  final String name;
  final double value;
  final Color color;
  final double? inflow;
  final double? outflow;
  const FlowItem(this.name, this.value, this.color, {this.inflow, this.outflow});

  bool get hasBreakdown => inflow != null && outflow != null;
}

// viewBox geometry from the design
const double _vbW = 1000, _vbH = 470;
const double _top = 26, _availH = 414, _gap = 14;
// 中间账户节点的最小绘制高度（屏幕像素）：过短时拉到此高度，避免与暗底混淆。
const double _minMidBarPx = 7;

class _Node {
  final FlowItem item;
  final double x, y, w, h;
  const _Node(this.item, this.x, this.y, this.w, this.h);
  double get cy => y + h / 2;
}

/// Laid-out columns in viewBox space, shared by the painter (drawing) and the
/// widget (hit-testing) so geometry never diverges between the two.
class _SankeyLayout {
  final List<_Node> left, mid, right;
  const _SankeyLayout(this.left, this.mid, this.right);
  List<_Node> get all => [...left, ...mid, ...right];
}

List<FlowItem> _cap(List<FlowItem> arr, int maxN, String label, Color color) {
  final a = [...arr]..sort((p, q) => q.value.compareTo(p.value));
  if (a.length <= maxN) return a;
  final keep = a.sublist(0, maxN - 1);
  final tail = a.sublist(maxN - 1);
  final rest = tail.fold<double>(0, (s, o) => s + o.value);
  // 尾部若带收入/支出明细（中间账户列），合并节点也聚合明细，
  // 使「其他账户」同样渲染为绿/红分段，而非易与卡片底色混淆的灰色。
  final hasBreakdown = tail.any((o) => o.hasBreakdown);
  keep.add(FlowItem(
    label,
    rest,
    color,
    inflow: hasBreakdown
        ? tail.fold<double>(0, (s, o) => s + (o.inflow ?? 0))
        : null,
    outflow: hasBreakdown
        ? tail.fold<double>(0, (s, o) => s + (o.outflow ?? 0))
        : null,
  ));
  return keep;
}

List<_Node> _layoutCol(List<FlowItem> arr, double x, double w) {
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

_SankeyLayout _buildLayout(List<FlowItem> sources, List<FlowItem> accounts,
    List<FlowItem> dests, FlowColors colors) {
  final S = _cap(sources, 4, '其他收入', colors.gold);
  final A = _cap(accounts, 5, '其他账户', colors.muted);
  final D = _cap(dests, 6, '其他去向', colors.muted);
  return _SankeyLayout(
    _layoutCol(S, 150, 12),
    _layoutCol(A, 500, 12),
    _layoutCol(D, 838, 12),
  );
}

/// Sankey "资金流向" diagram: income sources → accounts → destinations.
///
/// Ported from the design's `buildFlow`: the long tail of each column is
/// collapsed into a single "其他" node, ribbons tile the middle column's edges
/// by source / destination share, and only nodes tall enough to read are
/// labelled. Nodes too small to fit a label reveal their name + amount in a
/// tooltip on hover (mouse) or tap (touch).
class SankeyFlowDiagram extends StatefulWidget {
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
  State<SankeyFlowDiagram> createState() => _SankeyFlowDiagramState();
}

class _SankeyFlowDiagramState extends State<SankeyFlowDiagram> {
  _Node? _active;

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final layout =
        _buildLayout(widget.sources, widget.accounts, widget.dests, c);

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);

          void update(Offset p) {
            final hit = _hitTest(p, size, layout);
            if (hit != _active) setState(() => _active = hit);
          }

          return MouseRegion(
            onHover: (e) => update(e.localPosition),
            onExit: (_) {
              if (_active != null) setState(() => _active = null);
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => update(d.localPosition),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CustomPaint(
                    size: size,
                    painter: _SankeyPainter(
                      layout: layout,
                      colors: c,
                      hide: widget.hideAmounts,
                      active: _active,
                    ),
                  ),
                  if (_active != null) _tooltip(c, size),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Returns the node under [p] (local coords), with a touch-friendly padding
  /// so tiny nodes are still easy to hit with a finger.
  _Node? _hitTest(Offset p, Size size, _SankeyLayout layout) {
    final kx = size.width / _vbW;
    final ky = size.height / _vbH;
    const pad = 8.0;
    _Node? best;
    double bestDist = double.infinity;
    for (final n in layout.all) {
      final rect = Rect.fromLTRB(
        n.x * kx,
        n.y * ky,
        (n.x + n.w) * kx,
        (n.y + n.h) * ky,
      ).inflate(pad);
      if (rect.contains(p)) {
        final d = (rect.center - p).distanceSquared;
        if (d < bestDist) {
          bestDist = d;
          best = n;
        }
      }
    }
    return best;
  }

  Widget _tooltip(FlowColors c, Size size) {
    final n = _active!;
    final kx = size.width / _vbW;
    final ky = size.height / _vbH;
    final cx = (n.x + n.w / 2) * kx;
    final hide = widget.hideAmounts;
    String fmt(double v) => hide ? '••••' : '¥${FlowFormat.group(v, decimals: 0)}';

    const tw = 168.0;
    double left = (cx - tw / 2).clamp(0.0, math.max(0.0, size.width - tw));
    // 默认在节点上方弹出，空间不足则改到下方。
    final estH = n.item.hasBreakdown ? 86.0 : 56.0;
    double top = n.y * ky - estH - 6;
    if (top < 0) top = (n.y + n.h) * ky + 10;

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          width: tw,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(c.isDark ? 0.45 : 0.16),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: n.item.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      n.item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FlowType.manrope(
                          size: 13, weight: FontWeight.w700, color: c.text),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              if (n.item.hasBreakdown) ...[
                _tipRow(c, '流入', fmt(n.item.inflow!), c.income),
                const SizedBox(height: 3),
                _tipRow(c, '流出', fmt(n.item.outflow!), c.expense),
              ] else
                Text(
                  fmt(n.item.value),
                  style: FlowType.grotesk(
                      size: 15, weight: FontWeight.w700, color: c.text),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipRow(FlowColors c, String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: FlowType.manrope(size: 12, color: c.muted)),
        Text(value,
            style: FlowType.grotesk(
                size: 13.5, weight: FontWeight.w700, color: color)),
      ],
    );
  }
}

class _SankeyPainter extends CustomPainter {
  final _SankeyLayout layout;
  final FlowColors colors;
  final bool hide;
  final _Node? active;

  _SankeyPainter({
    required this.layout,
    required this.colors,
    required this.hide,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sxK = size.width / _vbW;
    final syK = size.height / _vbH;
    double sx(double x) => x * sxK;
    double sy(double y) => y * syK;

    final L = layout.left;
    final M = layout.mid;
    final R = layout.right;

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
    final srcTot = L.fold<double>(0, (s, o) => s + o.item.value);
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
    final dstTot = R.fold<double>(0, (s, o) => s + o.item.value);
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

    // nodes — middle (account) nodes are split into an income (top) and
    // expense (bottom) segment showing this-month in/out ratio.
    for (final n in [...L, ...M, ...R]) {
      final isMid = n.item.hasBreakdown;
      var rect =
          Rect.fromLTRB(sx(n.x), sy(n.y), sx(n.x + n.w), sy(n.y + n.h));
      // 过短的中间账户节点拉到最小可见高度（仍可悬浮看精确值），
      // 避免被压成与暗色卡片底色混淆的细缝。
      if (isMid && rect.height < _minMidBarPx) {
        final cy = rect.center.dy;
        rect = Rect.fromLTRB(
            rect.left, cy - _minMidBarPx / 2, rect.right, cy + _minMidBarPx / 2);
      }
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(4));
      final inf = n.item.inflow, outf = n.item.outflow;
      if (inf != null && outf != null && (inf + outf) > 0) {
        canvas.save();
        canvas.clipRRect(rr);
        final h = rect.height;
        double inH = h * (inf / (inf + outf));
        // 占比过小的一侧至少保留可见厚度，避免被压成看不见的细线。
        const minSeg = 3.0;
        if (inf > 0 && outf > 0 && h >= 2 * minSeg) {
          inH = inH.clamp(minSeg, h - minSeg);
        }
        final splitY = rect.top + inH;
        canvas.drawRect(
          Rect.fromLTRB(rect.left, rect.top, rect.right, splitY),
          Paint()..color = colors.income,
        );
        canvas.drawRect(
          Rect.fromLTRB(rect.left, splitY, rect.right, rect.bottom),
          Paint()..color = colors.expense,
        );
        canvas.restore();
        // 细边，使窄条在暗底上边界清晰。
        canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = colors.text.withOpacity(0.22),
        );
      } else {
        canvas.drawRRect(rr, Paint()..color = n.item.color);
      }
    }

    // active node highlight ring
    if (active != null) {
      final n = active!;
      final rect = Rect.fromLTRB(
        sx(n.x) - 2.5,
        sy(n.y) - 2.5,
        sx(n.x + n.w) + 2.5,
        sy(n.y + n.h) + 2.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colors.text,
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
    return old.layout != layout ||
        old.active != active ||
        old.hide != hide ||
        old.colors.brightness != colors.brightness;
  }
}
