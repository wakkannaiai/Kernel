import 'kernel_behaviors.dart';

String _normalizeShortcutKeys(String keys) => keys
    .split('+')
    .map((part) => part.trim().toLowerCase())
    .join('+');

KernelSwipeDirection? _parseSwipeDirection(Object? raw) {
  if (raw is KernelSwipeDirection) return raw;
  if (raw is String) {
    for (final dir in KernelSwipeDirection.values) {
      if (dir.name == raw) return dir;
    }
  }
  return null;
}

class KernelDropTarget extends KernelBaseOperatable implements IDropTarget {
  KernelDropTarget({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    List<String>? acceptedTypes,
    this.onDrop,
  }) : acceptedTypes = acceptedTypes == null ? null : List<String>.unmodifiable(acceptedTypes);

  @override
  final List<String>? acceptedTypes;
  final void Function(Object? payload, String? payloadType)? onDrop;
  bool _dragOver = false;
  Object? _lastPayload;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.dropTarget;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.dragEnter,
        KernelUiOperationKind.dragOver,
        KernelUiOperationKind.dragLeave,
        KernelUiOperationKind.drop,
      ];
  @override
  bool get dragOver => _dragOver;
  @override
  Object? get lastPayload => _lastPayload;

  @override
  bool canAccept([String? payloadType]) {
    if (!enabled) return false;
    final allowed = acceptedTypes;
    if (allowed == null || allowed.isEmpty) return true;
    return payloadType != null && allowed.contains(payloadType);
  }

  @override
  KernelUiOperationResult dragEnter([String? payloadType]) {
    if (!canAccept(payloadType)) return reject('Rejected payload type: $payloadType');
    _dragOver = true;
    return okSilent(<String, Object?>{'dragOver': true, 'payloadType': payloadType});
  }

  @override
  KernelUiOperationResult dragOverMove([String? payloadType]) {
    if (!canAccept(payloadType)) return reject('Rejected payload type: $payloadType');
    _dragOver = true;
    return okSilent(<String, Object?>{'dragOver': true, 'payloadType': payloadType});
  }

  @override
  KernelUiOperationResult dragLeave() {
    if (!enabled) return reject('Behavior is disabled.');
    _dragOver = false;
    return okSilent(<String, Object?>{'dragOver': false});
  }

  @override
  KernelUiOperationResult drop(Object? payload, [String? payloadType]) {
    if (!canAccept(payloadType)) return reject('Rejected payload type: $payloadType');
    _dragOver = false;
    _lastPayload = payload;
    onDrop?.call(payload, payloadType);
    return ok(payload);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.dragEnter) return dragEnter(op.payloadType);
    if (op.kind == KernelUiOperationKind.dragOver) return dragOverMove(op.payloadType);
    if (op.kind == KernelUiOperationKind.dragLeave) return dragLeave();
    if (op.kind == KernelUiOperationKind.drop) return drop(op.payload ?? op.value, op.payloadType);
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        dragOver: _dragOver ? true : null,
      );
}

class KernelExpandable extends KernelBaseOperatable implements IExpandable {
  KernelExpandable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    bool expanded = false,
    this.onChanged,
  }) : _expanded = expanded;

  final void Function(bool expanded)? onChanged;
  bool _expanded;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.expandable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.expand,
        KernelUiOperationKind.collapse,
        KernelUiOperationKind.toggleExpand,
      ];
  @override
  bool get expanded => _expanded;

  KernelUiOperationResult _setExpanded(bool next) {
    if (!enabled) return reject('Behavior is disabled.');
    _expanded = next;
    onChanged?.call(next);
    return ok(next);
  }

  @override
  KernelUiOperationResult expand() => _setExpanded(true);
  @override
  KernelUiOperationResult collapse() => _setExpanded(false);
  @override
  KernelUiOperationResult toggleExpand() => _setExpanded(!_expanded);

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
        expanded: _expanded,
      );
}

class KernelShortcutable extends KernelBaseOperatable implements IShortcutable {
  KernelShortcutable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    List<KernelShortcutBinding> bindings = const <KernelShortcutBinding>[],
    this.onTriggered,
  }) : bindings = List<KernelShortcutBinding>.unmodifiable(bindings);

  @override
  final List<KernelShortcutBinding> bindings;
  final void Function(KernelShortcutBinding binding)? onTriggered;
  String? _lastTriggeredAction;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.shortcutable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.triggerShortcut,
      ];
  @override
  String? get lastTriggeredAction => _lastTriggeredAction;

  @override
  KernelUiOperationResult triggerShortcut(String keysOrAction) {
    if (!enabled) return reject('Behavior is disabled.');
    final normalized = _normalizeShortcutKeys(keysOrAction);
    KernelShortcutBinding? match;
    for (final entry in bindings) {
      if (entry.action == keysOrAction || _normalizeShortcutKeys(entry.keys) == normalized) {
        match = entry;
        break;
      }
    }
    if (match == null) return reject('Unknown shortcut or action: $keysOrAction');
    _lastTriggeredAction = match.action;
    onTriggered?.call(match);
    return ok(match.action, match.action);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.triggerShortcut) {
      final target = op.shortcut ?? op.value?.toString() ?? '';
      return triggerShortcut(target);
    }
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() =>
      KernelOperationStateSnapshot(enabled: enabled);
}

class KernelContextMenuable extends KernelBaseOperatable implements IContextMenuable {
  KernelContextMenuable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    List<KernelContextMenuItemSpec> items = const <KernelContextMenuItemSpec>[],
    this.onSelect,
  }) : items = List<KernelContextMenuItemSpec>.unmodifiable(items);

  @override
  final List<KernelContextMenuItemSpec> items;
  final void Function(KernelContextMenuItemSpec item)? onSelect;
  bool _open = false;
  KernelContextMenuAnchor? _anchor;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.contextMenuable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.openContextMenu,
        KernelUiOperationKind.closeContextMenu,
        KernelUiOperationKind.selectContextItem,
      ];
  @override
  bool get open => _open;
  @override
  KernelContextMenuAnchor? get anchor => _anchor;

  @override
  KernelUiOperationResult openContextMenu(double x, double y) {
    if (!enabled) return reject('Behavior is disabled.');
    _open = true;
    _anchor = KernelContextMenuAnchor(x: x, y: y);
    return okSilent(<String, double>{'x': x, 'y': y});
  }

  @override
  KernelUiOperationResult closeContextMenu() {
    if (!enabled) return reject('Behavior is disabled.');
    _open = false;
    _anchor = null;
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
        contextMenuOpen: _open ? true : null,
      );
}

class KernelZoomPannable extends KernelBaseOperatable implements IZoomPannable {
  KernelZoomPannable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    this.minScale = 0.25,
    this.maxScale = 4.0,
    double scale = 1.0,
    double panX = 0.0,
    double panY = 0.0,
    this.onChanged,
  })  : _initialScale = scale.clamp(minScale, maxScale).toDouble(),
        _initialPanX = panX,
        _initialPanY = panY,
        _scale = scale.clamp(minScale, maxScale).toDouble(),
        _panX = panX,
        _panY = panY;

  @override
  final double minScale;
  @override
  final double maxScale;
  final void Function(double scale, double panX, double panY)? onChanged;
  final double _initialScale;
  final double _initialPanX;
  final double _initialPanY;
  double _scale;
  double _panX;
  double _panY;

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
  double get scale => _scale;
  @override
  double get panX => _panX;
  @override
  double get panY => _panY;

  KernelUiOperationResult _emitViewport() {
    onChanged?.call(_scale, _panX, _panY);
    return ok(<String, double>{'scale': _scale, 'panX': _panX, 'panY': _panY});
  }

  @override
  KernelUiOperationResult zoomTo(double scale) {
    if (!enabled) return reject('Behavior is disabled.');
    if (!scale.isFinite) return reject('Scale must be finite.');
    _scale = scale.clamp(minScale, maxScale).toDouble();
    return _emitViewport();
  }

  @override
  KernelUiOperationResult zoomBy(double delta) {
    if (!delta.isFinite) return reject('Scale delta must be finite.');
    return zoomTo(_scale + delta);
  }

  @override
  KernelUiOperationResult panBy(double dx, double dy) {
    if (!enabled) return reject('Behavior is disabled.');
    if (!dx.isFinite || !dy.isFinite) return reject('Pan deltas must be finite.');
    _panX += dx;
    _panY += dy;
    return _emitViewport();
  }

  @override
  KernelUiOperationResult resetViewport() {
    if (!enabled) return reject('Behavior is disabled.');
    _scale = _initialScale;
    _panX = _initialPanX;
    _panY = _initialPanY;
    return _emitViewport();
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
        scale: _scale,
        panX: _panX,
        panY: _panY,
      );
}

class KernelSwipeable extends KernelBaseOperatable implements ISwipeable {
  KernelSwipeable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    List<KernelSwipeDirection> allowedDirections = const <KernelSwipeDirection>[
      KernelSwipeDirection.left,
      KernelSwipeDirection.right,
    ],
    this.thresholdPx = 48.0,
    this.onSwipe,
  }) : allowedDirections = List<KernelSwipeDirection>.unmodifiable(allowedDirections);

  @override
  final List<KernelSwipeDirection> allowedDirections;
  @override
  final double thresholdPx;
  final void Function(KernelSwipeDirection direction)? onSwipe;
  KernelSwipeDirection? _lastDirection;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.swipeable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.swipe,
      ];
  @override
  KernelSwipeDirection? get lastDirection => _lastDirection;

  @override
  KernelUiOperationResult swipe(KernelSwipeDirection direction) {
    if (!enabled) return reject('Behavior is disabled.');
    if (!allowedDirections.contains(direction)) {
      return reject('Swipe direction not allowed: ${direction.name}');
    }
    _lastDirection = direction;
    onSwipe?.call(direction);
    return ok(direction.name);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.swipe) {
      final dir = op.direction ?? _parseSwipeDirection(op.value);
      if (dir == null) return reject('Invalid swipe direction: ${op.value}');
      return swipe(dir);
    }
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        lastSwipeDirection: _lastDirection,
      );
}
