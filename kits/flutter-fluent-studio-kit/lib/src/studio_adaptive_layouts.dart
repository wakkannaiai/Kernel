import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Material Design 3 adaptive window size classes evaluated from local
/// container constraints (`LayoutBuilder`) rather than global `MediaQuery`.
enum StudioWindowClass {
  compact,
  medium,
  expanded,
  large,
}

/// Classifies a container width (logical pixels/dp) into its window size class.
StudioWindowClass classifyStudioWidth(double width) {
  if (width < 600.0) return StudioWindowClass.compact;
  if (width < 840.0) return StudioWindowClass.medium;
  if (width < 1200.0) return StudioWindowClass.expanded;
  return StudioWindowClass.large;
}

/// Container-driven List-Detail (Master-Detail) layout shell.
///
/// Below [mediumBreakpoint] it displays either [master] or [detail] based on
/// [showDetailOnCompact]; at or above [mediumBreakpoint] it mounts both panes
/// side by side.
class AdaptiveMasterDetail extends StatelessWidget {
  const AdaptiveMasterDetail({
    super.key,
    required this.master,
    required this.detail,
    this.showDetailOnCompact = false,
    this.mediumBreakpoint = 600.0,
    this.masterWidth,
    this.masterFlex = 4,
    this.detailFlex = 7,
    this.gap = 16.0,
    this.divider,
  });

  final Widget master;
  final Widget detail;
  final bool showDetailOnCompact;
  final double mediumBreakpoint;
  final double? masterWidth;
  final int masterFlex;
  final int detailFlex;
  final double gap;
  final Widget? divider;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < mediumBreakpoint) {
          return showDetailOnCompact ? detail : master;
        }
        final Widget separator = divider ?? SizedBox(width: gap);
        final Widget masterPane = masterWidth != null
            ? SizedBox(width: masterWidth, child: master)
            : Expanded(flex: masterFlex, child: master);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            masterPane,
            separator,
            Expanded(flex: detailFlex, child: detail),
          ],
        );
      },
    );
  }
}

/// Container-driven Supporting Pane layout shell pairing a dominant [primary]
/// workspace with a contextual [supporting] inspector/annotation/copilot pane.
class AdaptiveSupportingPane extends StatelessWidget {
  const AdaptiveSupportingPane({
    super.key,
    required this.primary,
    required this.supporting,
    this.expandedBreakpoint = 840.0,
    this.supportingWidth = 320.0,
    this.supportingOnLeading = false,
    this.showSupporting = true,
    this.gap = 16.0,
    this.compactSupportingMaxHeight = 280.0,
    this.divider,
  });

  final Widget primary;
  final Widget supporting;
  final double expandedBreakpoint;
  final double supportingWidth;
  final bool supportingOnLeading;
  final bool showSupporting;
  final double gap;
  final double compactSupportingMaxHeight;
  final Widget? divider;

  @override
  Widget build(BuildContext context) {
    if (!showSupporting) return primary;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < expandedBreakpoint) {
          final Widget primaryChild = constraints.hasBoundedHeight
              ? Expanded(child: primary)
              : Flexible(fit: FlexFit.loose, child: primary);
          return Column(
            mainAxisSize:
                constraints.hasBoundedHeight ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              primaryChild,
              divider ?? SizedBox(height: gap),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: compactSupportingMaxHeight),
                child: supporting,
              ),
            ],
          );
        }

        final Widget side = SizedBox(width: supportingWidth, child: supporting);
        final Widget sep = divider ?? SizedBox(width: gap);
        final Widget main = Expanded(child: primary);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: supportingOnLeading
              ? [side, sep, main]
              : [main, sep, side],
        );
      },
    );
  }
}

/// Descriptor for one tile inside [BentoGridLayout].
class BentoGridItem {
  const BentoGridItem({
    required this.child,
    this.columnSpan = 1,
    this.minHeight,
  });

  final Widget child;
  final int columnSpan;
  final double? minHeight;
}

/// Asymmetric multi-span Bento modular grid adapting column counts to local
/// container constraints (`LayoutBuilder`).
class BentoGridLayout extends StatelessWidget {
  const BentoGridLayout({
    super.key,
    required this.items,
    this.compactColumns = 1,
    this.mediumColumns = 2,
    this.expandedColumns = 4,
    this.mediumBreakpoint = 600.0,
    this.expandedBreakpoint = 840.0,
    this.spacing = 16.0,
  });

  final List<BentoGridItem> items;
  final int compactColumns;
  final int mediumColumns;
  final int expandedColumns;
  final double mediumBreakpoint;
  final double expandedBreakpoint;
  final double spacing;

  int _columnsForWidth(double width) {
    if (width < mediumBreakpoint) return math.max(1, compactColumns);
    if (width < expandedBreakpoint) return math.max(1, mediumColumns);
    return math.max(1, expandedColumns);
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final int activeColumns = _columnsForWidth(constraints.maxWidth);
        final List<List<(BentoGridItem, int)>> rows = [];
        List<(BentoGridItem, int)> current = [];
        int used = 0;

        for (final item in items) {
          final int span = item.columnSpan.clamp(1, activeColumns);
          if (current.isNotEmpty && used + span > activeColumns) {
            rows.add(current);
            current = [];
            used = 0;
          }
          current.add((item, span));
          used += span;
        }
        if (current.isNotEmpty) rows.add(current);

        final List<Widget> rowWidgets = [];
        for (int r = 0; r < rows.length; r += 1) {
          final List<(BentoGridItem, int)> row = rows[r];
          final List<Widget> children = [];
          int rowUsed = 0;
          for (int i = 0; i < row.length; i += 1) {
            final (item, span) = row[i];
            rowUsed += span;
            if (i > 0) children.add(SizedBox(width: spacing));
            final Widget tile = item.minHeight != null
                ? ConstrainedBox(
                    constraints: BoxConstraints(minHeight: item.minHeight!),
                    child: item.child,
                  )
                : item.child;
            children.add(Expanded(flex: span, child: tile));
          }
          final int remaining = activeColumns - rowUsed;
          if (remaining > 0) {
            children.add(SizedBox(width: spacing));
            children.add(Expanded(flex: remaining, child: const SizedBox.shrink()));
          }
          if (r > 0) rowWidgets.add(SizedBox(height: spacing));
          rowWidgets.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rowWidgets,
        );
      },
    );
  }
}
