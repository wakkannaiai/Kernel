import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'kernel_box.dart';
import 'kernel_group.dart';
import 'kernel_toggle_group.dart';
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

/// Inherited scope exposing the nearest [IGroup] and its reactive snapshot version.
class KernelGroupScope extends InheritedWidget {
  const KernelGroupScope({
    super.key,
    required this.group,
    required this.version,
    required super.child,
  });

  final IGroup group;
  final int version;

  static KernelGroupScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelGroupScope>();
  }

  static KernelGroupScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No KernelGroupScope found in BuildContext.');
    return scope!;
  }

  @override
  bool updateShouldNotify(KernelGroupScope oldWidget) =>
      group != oldWidget.group || version != oldWidget.version;
}

/// Bridges an [IGroup] onto Flutter `Visibility`, `IgnorePointer`, `Opacity`, and [KernelGroupScope].
class KernelGroupBridge extends StatefulWidget {
  const KernelGroupBridge({
    super.key,
    required this.group,
    required this.child,
    this.onGroupChanged,
  });

  final IGroup group;
  final Widget child;
  final VoidCallback? onGroupChanged;

  @override
  State<KernelGroupBridge> createState() => _KernelGroupBridgeState();
}

class _KernelGroupBridgeState extends State<KernelGroupBridge> {
  void Function()? _unsubscribe;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant KernelGroupBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group != widget.group) {
      _unsubscribe?.call();
      _subscribe();
    }
  }

  void _scheduleUpdate(VoidCallback? callback) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        callback?.call();
        setState(() {});
      });
    } else {
      callback?.call();
      if (mounted) setState(() {});
    }
  }

  void _subscribe() {
    _unsubscribe = widget.group.subscribe((_) => _scheduleUpdate(widget.onGroupChanged));
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    Widget content = KernelGroupScope(
      group: group,
      version: group.version,
      child: widget.child,
    );
    if (!group.enabled) {
      content = IgnorePointer(ignoring: true, child: content);
    }
    if (group.opacity < 1.0) {
      content = Opacity(opacity: group.opacity, child: content);
    }
    if (!group.visible) {
      content = Visibility(visible: false, maintainState: true, child: content);
    }
    return content;
  }
}

class _ResolvedLayoutItem {
  const _ResolvedLayoutItem({
    required this.widget,
    this.spec,
    required this.originalIndex,
  });

  final Widget widget;
  final KernelLayoutGroupItemSpec? spec;
  final int originalIndex;
}

/// Bridges an [ILayoutGroup] onto native Flutter multi-child layout primitives
/// while enforcing group-level visibility, enabled state, opacity, and [KernelGroupScope].
class KernelLayoutGroupBridge extends StatefulWidget {
  const KernelLayoutGroupBridge({
    super.key,
    required this.layoutGroup,
    this.children,
    this.memberWidgets,
    this.onLayoutChanged,
  });

  final ILayoutGroup layoutGroup;
  final List<Widget>? children;
  final Map<String, Widget>? memberWidgets;
  final VoidCallback? onLayoutChanged;

  @override
  State<KernelLayoutGroupBridge> createState() => _KernelLayoutGroupBridgeState();
}

class _KernelLayoutGroupBridgeState extends State<KernelLayoutGroupBridge> {
  void Function()? _unsubscribe;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant KernelLayoutGroupBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layoutGroup != widget.layoutGroup) {
      _unsubscribe?.call();
      _subscribe();
    }
  }

  void _subscribe() {
    _unsubscribe = widget.layoutGroup.subscribeLayout((_) {
      widget.onLayoutChanged?.call();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    super.dispose();
  }

  List<_ResolvedLayoutItem> _resolveItems(ILayoutGroup group) {
    final items = <_ResolvedLayoutItem>[];
    final map = widget.memberWidgets;
    if (map != null) {
      final ids = group.memberIds;
      for (var i = 0; i < ids.length; i += 1) {
        final id = ids[i];
        final child = map[id];
        if (child == null) continue;
        items.add(_ResolvedLayoutItem(
          widget: child,
          spec: group.getItemSpec(id),
          originalIndex: i,
        ));
      }
    } else {
      final list = widget.children ?? const <Widget>[];
      for (var i = 0; i < list.length; i += 1) {
        items.add(_ResolvedLayoutItem(
          widget: list[i],
          originalIndex: i,
        ));
      }
    }
    if (items.any((it) => it.spec?.order != null)) {
      items.sort((a, b) {
        final oa = a.spec?.order ?? a.originalIndex;
        final ob = b.spec?.order ?? b.originalIndex;
        final cmp = oa.compareTo(ob);
        return cmp != 0 ? cmp : a.originalIndex.compareTo(b.originalIndex);
      });
    }
    return group.reverse ? items.reversed.toList(growable: false) : items;
  }

  List<Widget> _buildFlexChildren(
    List<_ResolvedLayoutItem> items,
    Axis axis,
    double gap,
  ) {
    final widgets = <Widget>[];
    final spacer = axis == Axis.horizontal
        ? SizedBox(width: gap)
        : SizedBox(height: gap);
    for (var i = 0; i < items.length; i += 1) {
      if (i > 0 && gap > 0) widgets.add(spacer);
      final item = items[i];
      final flex = item.spec?.flex;
      if (flex != null && flex > 0) {
        widgets.add(Expanded(flex: flex, child: item.widget));
      } else {
        widgets.add(item.widget);
      }
    }
    return widgets;
  }

  Widget _arrange(ILayoutGroup group, List<_ResolvedLayoutItem> items) {
    final mainAlign = _mapMainAxis(group.mainAxisAlignment);
    final crossAlign = _mapCrossAxis(group.crossAxisAlignment);
    switch (group.layout) {
      case KernelBoxLayoutKind.row:
        return Row(
          mainAxisAlignment: mainAlign,
          crossAxisAlignment: crossAlign,
          children: _buildFlexChildren(items, Axis.horizontal, group.gap),
        );
      case KernelBoxLayoutKind.wrap:
        return Wrap(
          spacing: group.gap,
          runSpacing: group.runGap,
          children: items.map((it) => it.widget).toList(growable: false),
        );
      case KernelBoxLayoutKind.overlay:
      case KernelBoxLayoutKind.hudStage:
        return Stack(
          children: items.map((it) => it.widget).toList(growable: false),
        );
      case KernelBoxLayoutKind.split:
        if (items.length >= 2) {
          return AdaptiveMasterDetail(
            master: items[0].widget,
            detail: items[1].widget,
            gap: group.gap,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: mainAlign,
          crossAxisAlignment: crossAlign,
          children: _buildFlexChildren(items, Axis.vertical, group.gap),
        );
      case KernelBoxLayoutKind.supporting:
        if (items.length >= 2) {
          return AdaptiveSupportingPane(
            primary: items[0].widget,
            supporting: items[1].widget,
            gap: group.gap,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: mainAlign,
          crossAxisAlignment: crossAlign,
          children: _buildFlexChildren(items, Axis.vertical, group.gap),
        );
      case KernelBoxLayoutKind.bento:
      case KernelBoxLayoutKind.grid:
        final cols = group.columns;
        return BentoGridLayout(
          compactColumns: cols ?? 1,
          mediumColumns: cols ?? 2,
          expandedColumns: cols ?? 4,
          spacing: group.gap,
          items: <BentoGridItem>[
            for (final it in items)
              BentoGridItem(
                child: it.widget,
                columnSpan: it.spec?.columnSpan ?? 1,
              ),
          ],
        );
      case KernelBoxLayoutKind.auto:
      case KernelBoxLayoutKind.stack:
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: mainAlign,
          crossAxisAlignment: crossAlign,
          children: _buildFlexChildren(items, Axis.vertical, group.gap),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.layoutGroup;
    final items = _resolveItems(group);
    var content = _arrange(group, items);
    if (!group.padding.isZero) {
      content = Padding(padding: _toEdgeInsets(group.padding), child: content);
    }
    return KernelGroupBridge(
      group: group,
      child: content,
    );
  }
}

/// Inherited scope exposing the nearest [IToggleGroup] and its reactive snapshot version.
class KernelToggleGroupScope extends InheritedWidget {
  const KernelToggleGroupScope({
    super.key,
    required this.toggleGroup,
    required this.version,
    required super.child,
  });

  final IToggleGroup toggleGroup;
  final int version;

  static KernelToggleGroupScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KernelToggleGroupScope>();
  }

  static KernelToggleGroupScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No KernelToggleGroupScope found in BuildContext.');
    return scope!;
  }

  @override
  bool updateShouldNotify(KernelToggleGroupScope oldWidget) =>
      toggleGroup != oldWidget.toggleGroup || version != oldWidget.version;
}

/// Bridges an [IToggleGroup] onto [KernelToggleGroupScope] and [KernelGroupBridge].
class KernelToggleGroupBridge extends StatefulWidget {
  const KernelToggleGroupBridge({
    super.key,
    required this.toggleGroup,
    required this.child,
    this.onToggleGroupChanged,
  });

  final IToggleGroup toggleGroup;
  final Widget child;
  final VoidCallback? onToggleGroupChanged;

  @override
  State<KernelToggleGroupBridge> createState() => _KernelToggleGroupBridgeState();
}

class _KernelToggleGroupBridgeState extends State<KernelToggleGroupBridge> {
  void Function()? _unsubscribe;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant KernelToggleGroupBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.toggleGroup != widget.toggleGroup) {
      _unsubscribe?.call();
      _subscribe();
    }
  }

  void _scheduleUpdate(VoidCallback? callback) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        callback?.call();
        setState(() {});
      });
    } else {
      callback?.call();
      if (mounted) setState(() {});
    }
  }

  void _subscribe() {
    _unsubscribe = widget.toggleGroup
        .subscribeToggle((_) => _scheduleUpdate(widget.onToggleGroupChanged));
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.toggleGroup;
    return KernelToggleGroupScope(
      toggleGroup: group,
      version: group.version,
      child: KernelGroupBridge(
        group: group,
        child: widget.child,
      ),
    );
  }
}
