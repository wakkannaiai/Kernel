import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// 1-based cell placement descriptor for one child inside [KernelGridCanvas].
class KernelGridArea {
  const KernelGridArea({
    required this.col,
    required this.row,
    this.colSpan = 1,
    this.rowSpan = 1,
    required this.child,
  })  : assert(col >= 1),
        assert(row >= 1),
        assert(colSpan >= 1),
        assert(rowSpan >= 1);

  final int col;
  final int row;
  final int colSpan;
  final int rowSpan;
  final Widget child;
}

/// Zero-pixel proportional 2D grid mirroring CSS `.layout-grid_canvas`.
/// Uses [LayoutId] and a non-const [MultiChildLayoutDelegate]; collapses to a
/// vertical [Column] when local width is at or below [compactBreakpoint].
class KernelGridCanvas extends StatelessWidget {
  const KernelGridCanvas({
    super.key,
    this.columns = 12,
    this.rows = 8,
    this.gap = 12.0,
    this.minRowExtent = 44.0,
    this.compactBreakpoint = 420.0,
    this.header,
    required this.items,
  })  : assert(columns >= 1),
        assert(rows >= 1);

  final int columns;
  final int rows;
  final double gap;
  final double minRowExtent;
  final double compactBreakpoint;
  final Widget? header;
  final List<KernelGridArea> items;

  Widget _buildGrid(double gridWidth, double? maxGridH) {
    final double minGridHeight =
        rows * minRowExtent + math.max(0, rows - 1) * gap;
    final double resolvedHeight = maxGridH ?? minGridHeight;
    return SizedBox(
      width: gridWidth,
      height: resolvedHeight,
      child: CustomMultiChildLayout(
        delegate: _KernelGridCanvasDelegate(
          columns: columns,
          rows: rows,
          gap: gap,
          items: items,
        ),
        children: <Widget>[
          for (int i = 0; i < items.length; i += 1)
            LayoutId(id: i, child: items[i].child),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && header == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final bool boundedH =
            constraints.maxHeight.isFinite && constraints.maxHeight > 0;
        if (!width.isFinite || width <= compactBreakpoint) {
          final Widget col = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (header != null) ...<Widget>[
                header!,
                if (items.isNotEmpty) const SizedBox(height: 6),
              ],
              for (int i = 0; i < items.length; i += 1) ...<Widget>[
                if (i > 0 && gap > 0) SizedBox(height: gap),
                items[i].child,
              ],
            ],
          );
          return boundedH ? SingleChildScrollView(child: col) : col;
        }
        if (header == null) {
          return _buildGrid(width, boundedH ? constraints.maxHeight : null);
        }
        if (boundedH) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              header!,
              if (items.isNotEmpty) const SizedBox(height: 6),
              if (items.isNotEmpty)
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, BoxConstraints inner) => _buildGrid(
                      inner.maxWidth,
                      inner.maxHeight.isFinite && inner.maxHeight > 0
                          ? inner.maxHeight
                          : null,
                    ),
                  ),
                ),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header!,
            if (items.isNotEmpty) const SizedBox(height: 6),
            if (items.isNotEmpty) _buildGrid(width, null),
          ],
        );
      },
    );
  }
}

class _KernelGridCanvasDelegate extends MultiChildLayoutDelegate {
  _KernelGridCanvasDelegate({
    required this.columns,
    required this.rows,
    required this.gap,
    required this.items,
  });

  final int columns;
  final int rows;
  final double gap;
  final List<KernelGridArea> items;

  @override
  void performLayout(Size size) {
    final double gapX =
        columns > 1 ? math.min(gap, (size.width * 0.35) / (columns - 1)) : 0.0;
    final double gapY =
        rows > 1 ? math.min(gap, (size.height * 0.35) / (rows - 1)) : 0.0;
    final double cellW =
        math.max(0.0, (size.width - gapX * (columns - 1)) / columns);
    final double cellH =
        math.max(0.0, (size.height - gapY * (rows - 1)) / rows);
    for (int i = 0; i < items.length; i += 1) {
      if (!hasChild(i)) continue;
      final KernelGridArea item = items[i];
      final int c0 = (item.col - 1).clamp(0, columns - 1);
      final int cSpan = item.colSpan.clamp(1, columns - c0);
      final int r0 = (item.row - 1).clamp(0, rows - 1);
      final int rSpan = item.rowSpan.clamp(1, rows - r0);
      final double left = c0 * (cellW + gapX);
      final double top = r0 * (cellH + gapY);
      final double width = cSpan * cellW + (cSpan - 1) * gapX;
      final double height = rSpan * cellH + (rSpan - 1) * gapY;
      layoutChild(i, BoxConstraints.tightFor(width: width, height: height));
      positionChild(i, Offset(left, top));
    }
  }

  @override
  bool shouldRelayout(covariant _KernelGridCanvasDelegate oldDelegate) =>
      columns != oldDelegate.columns ||
      rows != oldDelegate.rows ||
      gap != oldDelegate.gap ||
      !identical(items, oldDelegate.items);
}
