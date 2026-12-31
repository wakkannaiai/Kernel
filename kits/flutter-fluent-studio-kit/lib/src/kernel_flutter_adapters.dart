import 'package:flutter/widgets.dart';

import 'kernel_behaviors.dart';

/// Builds a `Matrix4` encoding uniform scale and 2D translation without deprecated helpers.
Matrix4 _composeTransformMatrix(double scale, double panX, double panY) {
  return Matrix4.identity()
    ..setEntry(0, 0, scale)
    ..setEntry(1, 1, scale)
    ..setEntry(0, 3, panX)
    ..setEntry(1, 3, panY);
}

/// Builder invoked by `FlutterContextMenuable` when displaying a native overlay context menu.
typedef FlutterContextMenuBuilder = Widget Function(
  BuildContext context,
  KernelContextMenuAnchor anchor,
  List<KernelContextMenuItemSpec> items,
  void Function(String itemId) onSelect,
);

/// `ITextEditable` implementation backed directly by Flutter's `TextEditingController`.
class FlutterTextEditable extends KernelBaseOperatable implements ITextEditable {
  FlutterTextEditable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    TextEditingController? controller,
    String initialValue = '',
    this.placeholder,
    this.readOnly = false,
    this.maxLength,
    this.obscureText,
    this.onChanged,
    this.onSubmit,
  })  : _ownsController = controller == null,
        controller = controller ?? TextEditingController(text: initialValue);

  final TextEditingController controller;
  final bool _ownsController;
  final void Function(String value)? onChanged;
  final void Function(String value)? onSubmit;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.textEditable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.input,
        KernelUiOperationKind.clear,
        KernelUiOperationKind.submit,
      ];
  @override
  String get value => controller.text;
  @override
  final String? placeholder;
  @override
  final bool readOnly;
  @override
  final int? maxLength;
  @override
  final bool? obscureText;

  @override
  KernelUiOperationResult input(String text) {
    if (!enabled) return reject('Behavior is disabled.');
    if (readOnly) return reject('Text input is read-only.');
    final limit = maxLength;
    final next = (limit != null && text.length > limit) ? text.substring(0, limit) : text;
    controller.text = next;
    onChanged?.call(next);
    return ok(next);
  }

  @override
  KernelUiOperationResult clear() {
    if (!enabled) return reject('Behavior is disabled.');
    if (readOnly) return reject('Text input is read-only.');
    controller.clear();
    onChanged?.call('');
    return ok('');
  }

  @override
  KernelUiOperationResult submit() {
    if (!enabled) return reject('Behavior is disabled.');
    final current = controller.text;
    onSubmit?.call(current);
    return ok(current);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.input) return input((op.value ?? '').toString());
    if (op.kind == KernelUiOperationKind.clear) return clear();
    if (op.kind == KernelUiOperationKind.submit) return submit();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        readOnly: readOnly,
        value: controller.text,
      );

  void dispose() {
    if (_ownsController) controller.dispose();
  }
}

/// `IScrollable` implementation backed directly by Flutter's `ScrollController`.
class FlutterScrollable extends KernelBaseOperatable implements IScrollable {
  FlutterScrollable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    ScrollController? controller,
    this.axis = KernelOperationAxis.vertical,
  })  : _ownsController = controller == null,
        controller = controller ?? ScrollController();

  final ScrollController controller;
  final bool _ownsController;
  double _cachedX = 0;
  double _cachedY = 0;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.scrollable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.scrollTo,
        KernelUiOperationKind.scrollBy,
        KernelUiOperationKind.scrollIntoView,
      ];
  @override
  final KernelOperationAxis axis;

  bool get _isHorizontal => axis == KernelOperationAxis.horizontal;

  @override
  double get scrollX {
    if (!_isHorizontal) return _cachedX;
    return controller.hasClients ? controller.position.pixels : _cachedX;
  }

  @override
  double get scrollY {
    if (_isHorizontal) return _cachedY;
    return controller.hasClients ? controller.position.pixels : _cachedY;
  }

  @override
  double get maxScrollX {
    if (!_isHorizontal) return 0;
    return controller.hasClients ? controller.position.maxScrollExtent : 0;
  }

  @override
  double get maxScrollY {
    if (_isHorizontal) return 0;
    return controller.hasClients ? controller.position.maxScrollExtent : 0;
  }

  @override
  KernelUiOperationResult scrollTo(double x, double y) {
    if (!enabled) return reject('Behavior is disabled.');
    if (_isHorizontal) {
      final maxExtent = maxScrollX;
      final target = controller.hasClients ? x.clamp(0.0, maxExtent).toDouble() : (x < 0 ? 0.0 : x);
      _cachedX = target;
      if (controller.hasClients) controller.jumpTo(target);
    } else {
      final maxExtent = maxScrollY;
      final target = controller.hasClients ? y.clamp(0.0, maxExtent).toDouble() : (y < 0 ? 0.0 : y);
      _cachedY = target;
      if (controller.hasClients) controller.jumpTo(target);
    }
    return ok(<String, double>{'scrollX': scrollX, 'scrollY': scrollY});
  }

  @override
  KernelUiOperationResult scrollBy(double dx, double dy) =>
      scrollTo(scrollX + dx, scrollY + dy);

  @override
  KernelUiOperationResult scrollIntoView() => enabled
      ? ok(<String, double>{'scrollX': scrollX, 'scrollY': scrollY})
      : reject('Behavior is disabled.');

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.scrollTo) {
      return scrollTo(op.x ?? scrollX, op.y ?? scrollY);
    }
    if (op.kind == KernelUiOperationKind.scrollBy) return scrollBy(op.dx ?? 0, op.dy ?? 0);
    if (op.kind == KernelUiOperationKind.scrollIntoView) return scrollIntoView();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        scrollX: scrollX,
        scrollY: scrollY,
        maxScrollX: maxScrollX,
        maxScrollY: maxScrollY,
      );

  void dispose() {
    if (_ownsController) controller.dispose();
  }
}

/// `IFocusable` implementation backed directly by Flutter's `FocusNode`.
class FlutterFocusable extends KernelBaseOperatable implements IFocusable {
  FlutterFocusable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    FocusNode? focusNode,
    this.tabIndex,
  })  : _ownsFocusNode = focusNode == null,
        focusNode = focusNode ?? FocusNode();

  final FocusNode focusNode;
  final bool _ownsFocusNode;
  bool _fallbackFocused = false;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.focusable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.focus,
        KernelUiOperationKind.blur,
      ];
  @override
  bool get focused => focusNode.context != null ? focusNode.hasFocus : _fallbackFocused;
  @override
  final int? tabIndex;

  @override
  KernelUiOperationResult focus() {
    if (!enabled) return reject('Behavior is disabled.');
    _fallbackFocused = true;
    if (focusNode.canRequestFocus) {
      focusNode.requestFocus();
    }
    return ok(true);
  }

  @override
  KernelUiOperationResult blur() {
    if (!enabled) return reject('Behavior is disabled.');
    _fallbackFocused = false;
    focusNode.unfocus();
    return ok(false);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.focus) return focus();
    if (op.kind == KernelUiOperationKind.blur) return blur();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        focused: focused ? true : null,
      );

  void dispose() {
    if (_ownsFocusNode) focusNode.dispose();
  }
}

/// `IExpandable` implementation backed directly by Flutter's `ExpansibleController`.
class FlutterExpandable extends KernelBaseOperatable implements IExpandable {
  FlutterExpandable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    ExpansibleController? controller,
    bool initialExpanded = false,
    this.onChanged,
  })  : _ownsController = controller == null,
        controller = controller ?? ExpansibleController() {
    if (initialExpanded && !this.controller.isExpanded) {
      this.controller.expand();
    }
  }

  final ExpansibleController controller;
  final bool _ownsController;
  final void Function(bool expanded)? onChanged;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.expandable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.expand,
        KernelUiOperationKind.collapse,
        KernelUiOperationKind.toggleExpand,
      ];
  @override
  bool get expanded => controller.isExpanded;

  @override
  KernelUiOperationResult expand() {
    if (!enabled) return reject('Behavior is disabled.');
    controller.expand();
    onChanged?.call(true);
    return ok(true);
  }

  @override
  KernelUiOperationResult collapse() {
    if (!enabled) return reject('Behavior is disabled.');
    controller.collapse();
    onChanged?.call(false);
    return ok(false);
  }

  @override
  KernelUiOperationResult toggleExpand() => controller.isExpanded ? collapse() : expand();

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.expand) return expand();
    if (op.kind == KernelUiOperationKind.collapse) return collapse();
    if (op.kind == KernelUiOperationKind.toggleExpand) return toggleExpand();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        expanded: controller.isExpanded,
      );

  void dispose() {
    if (_ownsController) controller.dispose();
  }
}

/// `IZoomPannable` implementation backed directly by Flutter's `TransformationController`.
class FlutterZoomPannable extends KernelBaseOperatable implements IZoomPannable {
  FlutterZoomPannable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    TransformationController? controller,
    this.minScale = 0.25,
    this.maxScale = 4.0,
    double scale = 1.0,
    double panX = 0.0,
    double panY = 0.0,
    this.onChanged,
  })  : _ownsController = controller == null,
        _initialScale = scale.clamp(minScale, maxScale).toDouble(),
        _initialPanX = panX,
        _initialPanY = panY,
        controller = controller ??
            TransformationController(
              _composeTransformMatrix(scale.clamp(minScale, maxScale).toDouble(), panX, panY),
            );

  final TransformationController controller;
  final bool _ownsController;
  @override
  final double minScale;
  @override
  final double maxScale;
  final void Function(double scale, double panX, double panY)? onChanged;
  final double _initialScale;
  final double _initialPanX;
  final double _initialPanY;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.zoomPannable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.zoomTo,
        KernelUiOperationKind.zoomBy,
        KernelUiOperationKind.panBy,
        KernelUiOperationKind.resetViewport,
      ];
  @override
  double get scale => controller.value.getMaxScaleOnAxis();
  @override
  double get panX => controller.value.entry(0, 3);
  @override
  double get panY => controller.value.entry(1, 3);

  KernelUiOperationResult _apply(double nextScale, double nextPanX, double nextPanY) {
    controller.value = _composeTransformMatrix(nextScale, nextPanX, nextPanY);
    onChanged?.call(nextScale, nextPanX, nextPanY);
    return ok(<String, double>{'scale': nextScale, 'panX': nextPanX, 'panY': nextPanY});
  }

  @override
  KernelUiOperationResult zoomTo(double scale) {
    if (!enabled) return reject('Behavior is disabled.');
    if (!scale.isFinite) return reject('Scale must be finite.');
    final clamped = scale.clamp(minScale, maxScale).toDouble();
    return _apply(clamped, panX, panY);
  }

  @override
  KernelUiOperationResult zoomBy(double delta) {
    if (!delta.isFinite) return reject('Scale delta must be finite.');
    return zoomTo(scale + delta);
  }

  @override
  KernelUiOperationResult panBy(double dx, double dy) {
    if (!enabled) return reject('Behavior is disabled.');
    if (!dx.isFinite || !dy.isFinite) return reject('Pan deltas must be finite.');
    return _apply(scale, panX + dx, panY + dy);
  }

  @override
  KernelUiOperationResult resetViewport() {
    if (!enabled) return reject('Behavior is disabled.');
    return _apply(_initialScale, _initialPanX, _initialPanY);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.zoomTo) {
      final raw = op.scale ?? (op.value is num ? (op.value! as num).toDouble() : double.nan);
      return zoomTo(raw);
    }
    if (op.kind == KernelUiOperationKind.zoomBy) {
      final raw = op.scaleDelta ?? (op.value is num ? (op.value! as num).toDouble() : double.nan);
      return zoomBy(raw);
    }
    if (op.kind == KernelUiOperationKind.panBy) return panBy(op.dx ?? 0, op.dy ?? 0);
    if (op.kind == KernelUiOperationKind.resetViewport) return resetViewport();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        scale: scale,
        panX: panX,
        panY: panY,
      );

  void dispose() {
    if (_ownsController) controller.dispose();
  }
}

/// `IContextMenuable` implementation backed directly by Flutter's `ContextMenuController`.
class FlutterContextMenuable extends KernelBaseOperatable implements IContextMenuable {
  FlutterContextMenuable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    ContextMenuController? controller,
    List<KernelContextMenuItemSpec> items = const <KernelContextMenuItemSpec>[],
    this.onSelect,
    this.menuBuilder,
  })  : items = List<KernelContextMenuItemSpec>.unmodifiable(items),
        controller = controller ?? ContextMenuController();

  final ContextMenuController controller;
  @override
  final List<KernelContextMenuItemSpec> items;
  final void Function(KernelContextMenuItemSpec item)? onSelect;
  final FlutterContextMenuBuilder? menuBuilder;
  BuildContext? _context;
  bool _open = false;
  KernelContextMenuAnchor? _anchor;

  /// Attaches or detaches the live widget `BuildContext` used for overlay presentation.
  void attachContext(BuildContext? context) {
    _context = context;
  }

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.contextMenuable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.openContextMenu,
        KernelUiOperationKind.closeContextMenu,
        KernelUiOperationKind.selectContextItem,
      ];
  @override
  bool get open => controller.isShown || _open;
  @override
  KernelContextMenuAnchor? get anchor => _anchor;

  @override
  KernelUiOperationResult openContextMenu(double x, double y) {
    if (!enabled) return reject('Behavior is disabled.');
    final nextAnchor = KernelContextMenuAnchor(x: x, y: y);
    _open = true;
    _anchor = nextAnchor;
    final ctx = _context;
    final builder = menuBuilder;
    if (ctx != null && ctx.mounted && builder != null) {
      controller.show(
        context: ctx,
        contextMenuBuilder: (BuildContext overlayContext) =>
            builder(overlayContext, nextAnchor, items, selectContextItem),
      );
    }
    return okSilent(<String, double>{'x': x, 'y': y});
  }

  @override
  KernelUiOperationResult closeContextMenu() {
    if (!enabled) return reject('Behavior is disabled.');
    _open = false;
    _anchor = null;
    if (controller.isShown) controller.remove();
    return okSilent(false);
  }

  @override
  KernelUiOperationResult selectContextItem(String itemId) {
    if (!enabled) return reject('Behavior is disabled.');
    KernelContextMenuItemSpec? item;
    for (final entry in items) {
      if (entry.id == itemId) {
        item = entry;
        break;
      }
    }
    if (item == null) return reject('Context menu item not found: $itemId');
    if (item.disabled) return reject('Context menu item is disabled: $itemId');
    _open = false;
    _anchor = null;
    if (controller.isShown) controller.remove();
    onSelect?.call(item);
    return ok(item.id, item.command ?? command);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.openContextMenu) {
      return openContextMenu(op.x ?? 0, op.y ?? 0);
    }
    if (op.kind == KernelUiOperationKind.closeContextMenu) return closeContextMenu();
    if (op.kind == KernelUiOperationKind.selectContextItem) {
      return selectContextItem(op.menuItemId ?? op.value?.toString() ?? '');
    }
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        contextMenuOpen: open ? true : null,
      );
}
