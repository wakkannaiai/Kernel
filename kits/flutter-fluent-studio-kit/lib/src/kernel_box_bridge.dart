import 'package:flutter/widgets.dart';

import 'kernel_box.dart';
import 'studio_adaptive_layouts.dart';

EdgeInsets _toEdgeInsets(KernelBoxEdges edges) =>
    EdgeInsets.fromLTRB(edges.left, edges.top, edges.right, edges.bottom);

MainAxisAlignment _mapMainAxis(KernelBoxMainAxisAlignment align) => switch (align) {
      KernelBoxMainAxisAlignment.start => MainAxisAlignment.start,
      KernelBoxMainAxisAlignment.center => MainAxisAlignment.center,
      KernelBoxMainAxisAlignment.end => MainAxisAlignment.end,
      KernelBoxMainAxisAlignment.spaceBetween => MainAxisAlignment.spaceBetween,
      KernelBoxMainAxisAlignment.spaceAround => MainAxisAlignment.spaceAround,
      KernelBoxMainAxisAlignment.spaceEvenly => MainAxisAlignment.spaceEvenly,
    };

CrossAxisAlignment _mapCrossAxis(KernelBoxCrossAxisAlignment align) => switch (align) {
      KernelBoxCrossAxisAlignment.start => CrossAxisAlignment.start,
      KernelBoxCrossAxisAlignment.center => CrossAxisAlignment.center,
      KernelBoxCrossAxisAlignment.end => CrossAxisAlignment.end,
      KernelBoxCrossAxisAlignment.stretch => CrossAxisAlignment.stretch,
    };

/// Renders an [IBox] pure spatial layout contract using native Flutter layout primitives.
///
/// Visual surface, material, and contour decoration are injected via [decorateBox]
/// so [KernelBoxBridge] stays strictly decoupled from skin/material/mask implementations.
class KernelBoxBridge extends StatelessWidget {
  const KernelBoxBridge({
    super.key,
    required this.box,
    required this.child,
    this.decorateBox,
  });

  final IBox box;
  final Widget child;
  final Widget Function(Widget paddedChild)? decorateBox;

  Widget _applySizing(Widget content) {
    var current = content;
    final s = box.sizing;
    if ((s.widthPolicy == KernelBoxSizePolicy.fixed && s.preferredWidth != null) ||
        (s.heightPolicy == KernelBoxSizePolicy.fixed && s.preferredHeight != null)) {
      current = SizedBox(
        width: s.widthPolicy == KernelBoxSizePolicy.fixed ? s.preferredWidth : null,
        height: s.heightPolicy == KernelBoxSizePolicy.fixed ? s.preferredHeight : null,
        child: current,
      );
    }
    if ((s.widthPolicy == KernelBoxSizePolicy.ratio || s.heightPolicy == KernelBoxSizePolicy.ratio) &&
        s.aspectRatio != null &&
        s.aspectRatio! > 0) {
      current = AspectRatio(aspectRatio: s.aspectRatio!, child: current);
    }
    if (s.minWidth != null || s.maxWidth != null || s.minHeight != null || s.maxHeight != null) {
      current = ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: s.minWidth ?? 0,
          maxWidth: s.maxWidth ?? double.infinity,
          minHeight: s.minHeight ?? 0,
          maxHeight: s.maxHeight ?? double.infinity,
        ),
        child: current,
      );
    }
    return current;
  }

  @override
  Widget build(BuildContext context) {
    var current = box.padding.isZero
        ? child
        : Padding(padding: _toEdgeInsets(box.padding), child: child);
    if (decorateBox != null) {
      current = decorateBox!(current);
    }
    if (!box.visible) {
      return Visibility(visible: false, maintainState: true, child: current);
    }
    current = _applySizing(current);
    if (!box.margin.isZero) {
      current = Padding(padding: _toEdgeInsets(box.margin), child: current);
    }
    if (box.opacity < 1.0) {
      current = Opacity(opacity: box.opacity, child: current);
    }
    return current;
  }
}

/// Arranges multiple child widgets according to an [IBox]'s declarative layout mode.
class KernelBoxLayout extends StatelessWidget {
  const KernelBoxLayout({
    super.key,
    required this.box,
    required this.children,
  });

  final IBox box;
  final List<Widget> children;

  List<Widget> _withGaps(Axis axis) {
    if (box.gap <= 0 || children.length <= 1) return children;
    final spacer = axis == Axis.horizontal
        ? SizedBox(width: box.gap)
        : SizedBox(height: box.gap);
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i += 1) {
      if (i > 0) spaced.add(spacer);
      spaced.add(children[i]);
    }
    return spaced;
  }

  @override
  Widget build(BuildContext context) {
    switch (box.layout) {
      case KernelBoxLayoutKind.row:
        return Row(
          mainAxisAlignment: _mapMainAxis(box.mainAxisAlignment),
          crossAxisAlignment: _mapCrossAxis(box.crossAxisAlignment),
          children: _withGaps(Axis.horizontal),
        );
      case KernelBoxLayoutKind.wrap:
        return Wrap(
          spacing: box.gap,
          runSpacing: box.gap,
          children: children,
        );
      case KernelBoxLayoutKind.overlay:
      case KernelBoxLayoutKind.hudStage:
        return Stack(children: children);
      case KernelBoxLayoutKind.split:
        if (children.length >= 2) {
          return AdaptiveMasterDetail(
            master: children[0],
            detail: children[1],
            gap: box.gap,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: _mapMainAxis(box.mainAxisAlignment),
          crossAxisAlignment: _mapCrossAxis(box.crossAxisAlignment),
          children: _withGaps(Axis.vertical),
        );
      case KernelBoxLayoutKind.supporting:
        if (children.length >= 2) {
          return AdaptiveSupportingPane(
            primary: children[0],
            supporting: children[1],
            gap: box.gap,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: _mapMainAxis(box.mainAxisAlignment),
          crossAxisAlignment: _mapCrossAxis(box.crossAxisAlignment),
          children: _withGaps(Axis.vertical),
        );
      case KernelBoxLayoutKind.bento:
      case KernelBoxLayoutKind.grid:
        return BentoGridLayout(
          items: <BentoGridItem>[
            for (final c in children) BentoGridItem(child: c),
          ],
          spacing: box.gap,
        );
      case KernelBoxLayoutKind.auto:
      case KernelBoxLayoutKind.stack:
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: _mapMainAxis(box.mainAxisAlignment),
          crossAxisAlignment: _mapCrossAxis(box.crossAxisAlignment),
          children: _withGaps(Axis.vertical),
        );
    }
  }
}
