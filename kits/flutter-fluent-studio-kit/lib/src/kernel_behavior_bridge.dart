import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'kernel_behaviors.dart';
import 'kernel_flutter_adapters.dart';

/// Typed payload carried between native Flutter `Draggable` and `DragTarget` nodes.
class KernelDragPayload {
  const KernelDragPayload({required this.data, this.type});

  final Object? data;
  final String? type;
}

class _KernelShortcutIntent extends Intent {
  const _KernelShortcutIntent(this.action);

  final String action;
}

const Map<String, LogicalKeyboardKey> _namedKeys = <String, LogicalKeyboardKey>{
  'a': LogicalKeyboardKey.keyA,
  'b': LogicalKeyboardKey.keyB,
  'c': LogicalKeyboardKey.keyC,
  'd': LogicalKeyboardKey.keyD,
  'e': LogicalKeyboardKey.keyE,
  'f': LogicalKeyboardKey.keyF,
  'g': LogicalKeyboardKey.keyG,
  'h': LogicalKeyboardKey.keyH,
  'i': LogicalKeyboardKey.keyI,
  'j': LogicalKeyboardKey.keyJ,
  'k': LogicalKeyboardKey.keyK,
  'l': LogicalKeyboardKey.keyL,
  'm': LogicalKeyboardKey.keyM,
  'n': LogicalKeyboardKey.keyN,
  'o': LogicalKeyboardKey.keyO,
  'p': LogicalKeyboardKey.keyP,
  'q': LogicalKeyboardKey.keyQ,
  'r': LogicalKeyboardKey.keyR,
  's': LogicalKeyboardKey.keyS,
  't': LogicalKeyboardKey.keyT,
  'u': LogicalKeyboardKey.keyU,
  'v': LogicalKeyboardKey.keyV,
  'w': LogicalKeyboardKey.keyW,
  'x': LogicalKeyboardKey.keyX,
  'y': LogicalKeyboardKey.keyY,
  'z': LogicalKeyboardKey.keyZ,
  '0': LogicalKeyboardKey.digit0,
  '1': LogicalKeyboardKey.digit1,
  '2': LogicalKeyboardKey.digit2,
  '3': LogicalKeyboardKey.digit3,
  '4': LogicalKeyboardKey.digit4,
  '5': LogicalKeyboardKey.digit5,
  '6': LogicalKeyboardKey.digit6,
  '7': LogicalKeyboardKey.digit7,
  '8': LogicalKeyboardKey.digit8,
  '9': LogicalKeyboardKey.digit9,
  'enter': LogicalKeyboardKey.enter,
  'return': LogicalKeyboardKey.enter,
  'escape': LogicalKeyboardKey.escape,
  'esc': LogicalKeyboardKey.escape,
  'space': LogicalKeyboardKey.space,
  'tab': LogicalKeyboardKey.tab,
  'backspace': LogicalKeyboardKey.backspace,
  'delete': LogicalKeyboardKey.delete,
  'arrowup': LogicalKeyboardKey.arrowUp,
  'up': LogicalKeyboardKey.arrowUp,
  'arrowdown': LogicalKeyboardKey.arrowDown,
  'down': LogicalKeyboardKey.arrowDown,
  'arrowleft': LogicalKeyboardKey.arrowLeft,
  'left': LogicalKeyboardKey.arrowLeft,
  'arrowright': LogicalKeyboardKey.arrowRight,
  'right': LogicalKeyboardKey.arrowRight,
  'f1': LogicalKeyboardKey.f1,
  'f2': LogicalKeyboardKey.f2,
  'f3': LogicalKeyboardKey.f3,
  'f4': LogicalKeyboardKey.f4,
  'f5': LogicalKeyboardKey.f5,
  'f6': LogicalKeyboardKey.f6,
  'f7': LogicalKeyboardKey.f7,
  'f8': LogicalKeyboardKey.f8,
  'f9': LogicalKeyboardKey.f9,
  'f10': LogicalKeyboardKey.f10,
  'f11': LogicalKeyboardKey.f11,
  'f12': LogicalKeyboardKey.f12,
};

/// Parses a human-readable key combo (e.g. `'Ctrl + K'`, `'Esc'`, `'R'`) into a `SingleActivator`.
SingleActivator? parseKernelShortcutActivator(String keys) {
  final parts = keys
      .split('+')
      .map((part) => part.trim().toLowerCase())
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) return null;

  var control = false;
  var meta = false;
  var shift = false;
  var alt = false;
  LogicalKeyboardKey? trigger;

  for (final token in parts) {
    if (token == 'ctrl' || token == 'control') {
      control = true;
    } else if (token == 'cmd' || token == 'meta' || token == 'super') {
      meta = true;
    } else if (token == 'shift') {
      shift = true;
    } else if (token == 'alt' || token == 'option') {
      alt = true;
    } else {
      final resolved = _namedKeys[token];
      if (resolved == null) return null;
      trigger = resolved;
    }
  }

  if (trigger == null) return null;
  return SingleActivator(
    trigger,
    control: control,
    meta: meta,
    shift: shift,
    alt: alt,
  );
}

/// Automatically assembles minimal native Flutter wrappers for attached `IOperatable` behaviors.
class KernelBehaviorBridge extends StatefulWidget {
  const KernelBehaviorBridge({
    super.key,
    required this.behaviors,
    required this.child,
    this.nodeId,
    this.onBehaviorMutated,
  });

  final List<IOperatable> behaviors;
  final Widget child;
  final String? nodeId;
  final VoidCallback? onBehaviorMutated;

  @override
  State<KernelBehaviorBridge> createState() => _KernelBehaviorBridgeState();
}

class _KernelBehaviorBridgeState extends State<KernelBehaviorBridge> {
  FocusNode? _ownedFocusNode;
  TransformationController? _ownedTransformController;
  IContextMenuable? _attachedContextMenu;
  bool _syncingFocus = false;

  T? _find<T extends IOperatable>() {
    for (final b in widget.behaviors) {
      if (b is T) return b;
    }
    return null;
  }

  void _setContextMenuContext(IContextMenuable? target, BuildContext? ctx) {
    if (target is FlutterContextMenuable) {
      target.attachContext(ctx);
    }
  }

  void _syncContextMenuAttachment() {
    final next = _find<IContextMenuable>();
    if (_attachedContextMenu != next) {
      _setContextMenuContext(_attachedContextMenu, null);
      _attachedContextMenu = next;
    }
    _setContextMenuContext(_attachedContextMenu, context);
  }

  FocusNode _resolveFocusNode(IFocusable? focusable) {
    if (focusable is FlutterFocusable) return focusable.focusNode;
    return _ownedFocusNode ??= FocusNode(debugLabel: 'KernelBehaviorBridge:${widget.nodeId ?? ''}');
  }

  TransformationController _resolveTransformController(IZoomPannable zoom) {
    if (zoom is FlutterZoomPannable) return zoom.controller;
    final ctrl = _ownedTransformController ??= TransformationController(
      Matrix4.identity()
        ..setEntry(0, 0, zoom.scale)
        ..setEntry(1, 1, zoom.scale)
        ..setEntry(0, 3, zoom.panX)
        ..setEntry(1, 3, zoom.panY),
    );
    return ctrl;
  }

  void _notifyMutated() {
    if (mounted) setState(() {});
    widget.onBehaviorMutated?.call();
  }

  @override
  void initState() {
    super.initState();
    _syncContextMenuAttachment();
  }

  @override
  void didUpdateWidget(covariant KernelBehaviorBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncContextMenuAttachment();
    if (_find<IFocusable>() == null && _find<IShortcutable>() == null) {
      _ownedFocusNode?.dispose();
      _ownedFocusNode = null;
    }
    if (_find<IZoomPannable>() == null) {
      _ownedTransformController?.dispose();
      _ownedTransformController = null;
    }
  }

  @override
  void dispose() {
    _setContextMenuContext(_attachedContextMenu, null);
    _attachedContextMenu = null;
    _ownedFocusNode?.dispose();
    _ownedFocusNode = null;
    _ownedTransformController?.dispose();
    _ownedTransformController = null;
    super.dispose();
  }

  Widget _wrapZoom(Widget current, IZoomPannable zoom) {
    final ctrl = _resolveTransformController(zoom);
    return InteractiveViewer(
      transformationController: ctrl,
      minScale: zoom.minScale,
      maxScale: zoom.maxScale,
      panEnabled: zoom.enabled,
      scaleEnabled: zoom.enabled,
      onInteractionEnd: (_) {
        if (zoom is! FlutterZoomPannable) {
          final nextScale = ctrl.value.getMaxScaleOnAxis();
          final nextX = ctrl.value.entry(0, 3);
          final nextY = ctrl.value.entry(1, 3);
          zoom.zoomTo(nextScale);
          zoom.panBy(nextX - zoom.panX, nextY - zoom.panY);
        }
        _notifyMutated();
      },
      child: current,
    );
  }

  Widget _wrapGestures(
    Widget current, {
    IClickable? clickable,
    IToggleable? toggleable,
    IExpandable? expandable,
    ISelectable? selectable,
    IContextMenuable? contextMenuable,
    ISwipeable? swipeable,
    IDraggable? draggable,
  }) {
    final hasTap = clickable != null || toggleable != null || expandable != null || selectable != null;
    final hasDoubleTap = clickable is KernelClickable && clickable.enableDoubleTap;
    final hasLongPress = clickable != null;
    final hasSecondaryTap = contextMenuable != null;
    final canSwipe = swipeable != null && draggable == null;
    final allowHorizontalSwipe = canSwipe &&
        (swipeable.allowedDirections.contains(KernelSwipeDirection.left) ||
            swipeable.allowedDirections.contains(KernelSwipeDirection.right));
    final allowVerticalSwipe = canSwipe &&
        (swipeable.allowedDirections.contains(KernelSwipeDirection.up) ||
            swipeable.allowedDirections.contains(KernelSwipeDirection.down));

    if (!hasTap && !hasDoubleTap && !hasLongPress && !hasSecondaryTap && !canSwipe) {
      return current;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: hasTap
          ? () {
              if (clickable != null) {
                clickable.tap();
              } else if (toggleable != null) {
                toggleable.toggle();
              } else if (expandable != null) {
                expandable.toggleExpand();
              } else if (selectable != null) {
                selectable.select('__self__');
              }
              _notifyMutated();
            }
          : null,
      onDoubleTap: hasDoubleTap
          ? () {
              clickable.doubleTap();
              _notifyMutated();
            }
          : null,
      onLongPress: hasLongPress
          ? () {
              clickable.longPress();
              _notifyMutated();
            }
          : null,
      onSecondaryTapDown: hasSecondaryTap
          ? (TapDownDetails details) {
              contextMenuable.openContextMenu(
                details.localPosition.dx,
                details.localPosition.dy,
              );
              _notifyMutated();
            }
          : null,
      onHorizontalDragEnd: allowHorizontalSwipe
          ? (DragEndDetails details) {
              final velocity = details.primaryVelocity ?? 0;
              if (velocity == 0) return;
              final dir = velocity < 0 ? KernelSwipeDirection.left : KernelSwipeDirection.right;
              if (swipeable.allowedDirections.contains(dir)) {
                swipeable.swipe(dir);
                _notifyMutated();
              }
            }
          : null,
      onVerticalDragEnd: allowVerticalSwipe
          ? (DragEndDetails details) {
              final velocity = details.primaryVelocity ?? 0;
              if (velocity == 0) return;
              final dir = velocity < 0 ? KernelSwipeDirection.up : KernelSwipeDirection.down;
              if (swipeable.allowedDirections.contains(dir)) {
                swipeable.swipe(dir);
                _notifyMutated();
              }
            }
          : null,
      child: current,
    );
  }

  Widget _wrapDraggable(BuildContext context, Widget current, IDraggable draggable) {
    final hasOverlay = Overlay.maybeOf(context) != null;
    if (!hasOverlay) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (DragStartDetails details) {
          draggable.dragStart(details.localPosition.dx, details.localPosition.dy);
          _notifyMutated();
        },
        onPanUpdate: (DragUpdateDetails details) {
          draggable.dragMove(details.delta.dx, details.delta.dy);
        },
        onPanEnd: (_) {
          draggable.dragEnd();
          _notifyMutated();
        },
        child: current,
      );
    }

    final payload = draggable is KernelDraggable
        ? KernelDragPayload(data: draggable.dragPayload ?? widget.nodeId, type: draggable.dragPayloadType)
        : KernelDragPayload(data: widget.nodeId);
    final axis = switch (draggable.axis) {
      KernelOperationAxis.horizontal => Axis.horizontal,
      KernelOperationAxis.vertical => Axis.vertical,
      KernelOperationAxis.both => null,
    };

    return Draggable<KernelDragPayload>(
      data: payload,
      axis: axis,
      hitTestBehavior: HitTestBehavior.opaque,
      maxSimultaneousDrags: draggable.enabled ? 1 : 0,
      feedback: IgnorePointer(child: Opacity(opacity: 0.72, child: current)),
      onDragStarted: () {
        draggable.dragStart(draggable.offsetX, draggable.offsetY);
        _notifyMutated();
      },
      onDragUpdate: (DragUpdateDetails details) {
        draggable.dragMove(details.delta.dx, details.delta.dy);
      },
      onDragEnd: (_) {
        draggable.dragEnd();
        _notifyMutated();
      },
      child: current,
    );
  }

  Widget _wrapDropTarget(Widget current, IDropTarget dropTarget) {
    return DragTarget<KernelDragPayload>(
      onWillAcceptWithDetails: (DragTargetDetails<KernelDragPayload> details) {
        final accepted = dropTarget.canAccept(details.data.type);
        if (accepted) {
          dropTarget.dragEnter(details.data.type);
          _notifyMutated();
        }
        return accepted;
      },
      onMove: (DragTargetDetails<KernelDragPayload> details) {
        dropTarget.dragOverMove(details.data.type);
      },
      onLeave: (_) {
        dropTarget.dragLeave();
        _notifyMutated();
      },
      onAcceptWithDetails: (DragTargetDetails<KernelDragPayload> details) {
        dropTarget.drop(details.data.data, details.data.type);
        _notifyMutated();
      },
      builder: (BuildContext _, List<KernelDragPayload?> _, List<dynamic> _) => current,
    );
  }

  Widget _wrapFocusAndShortcuts(
    Widget current, {
    IFocusable? focusable,
    IShortcutable? shortcutable,
  }) {
    final shortcuts = <ShortcutActivator, Intent>{};
    if (shortcutable != null) {
      for (final binding in shortcutable.bindings) {
        final activator = parseKernelShortcutActivator(binding.keys);
        if (activator != null) {
          shortcuts[activator] = _KernelShortcutIntent(binding.action);
        }
      }
    }

    final actions = shortcutable != null
        ? <Type, Action<Intent>>{
            _KernelShortcutIntent: CallbackAction<_KernelShortcutIntent>(
              onInvoke: (_KernelShortcutIntent intent) {
                shortcutable.triggerShortcut(intent.action);
                _notifyMutated();
                return null;
              },
            ),
          }
        : null;

    final node = _resolveFocusNode(focusable);
    final isEnabled = (focusable?.enabled ?? true) && (shortcutable?.enabled ?? true);

    return FocusableActionDetector(
      focusNode: node,
      enabled: isEnabled,
      shortcuts: shortcuts.isEmpty ? null : shortcuts,
      actions: actions,
      onFocusChange: focusable != null
          ? (bool hasFocus) {
              if (_syncingFocus || focusable is FlutterFocusable) {
                _notifyMutated();
                return;
              }
              _syncingFocus = true;
              if (hasFocus) {
                focusable.focus();
              } else {
                focusable.blur();
              }
              _syncingFocus = false;
              _notifyMutated();
            }
          : null,
      child: current,
    );
  }

  Widget _wrapSemantics(
    Widget current, {
    IClickable? clickable,
    IToggleable? toggleable,
    IExpandable? expandable,
    ISelectable? selectable,
    IRangeAdjustable? rangeAdjustable,
  }) {
    var snap = const KernelOperationStateSnapshot();
    for (final b in widget.behaviors) {
      snap = snap.merge(b.readOperationState());
    }

    final VoidCallback? onTap = (clickable != null || toggleable != null || expandable != null || selectable != null)
        ? () {
            if (clickable != null) {
              clickable.tap();
            } else if (toggleable != null) {
              toggleable.toggle();
            } else if (expandable != null) {
              expandable.toggleExpand();
            } else if (selectable != null) {
              selectable.select('__self__');
            }
            _notifyMutated();
          }
        : null;

    return Semantics(
      enabled: snap.enabled,
      checked: snap.checked,
      selected: snap.selected,
      expanded: snap.expanded,
      focused: snap.focused,
      value: snap.value,
      onTap: onTap,
      onIncrease: rangeAdjustable != null
          ? () {
              rangeAdjustable.increment();
              _notifyMutated();
            }
          : null,
      onDecrease: rangeAdjustable != null
          ? () {
              rangeAdjustable.decrement();
              _notifyMutated();
            }
          : null,
      child: current,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.behaviors.isEmpty) return widget.child;

    final clickable = _find<IClickable>();
    final toggleable = _find<IToggleable>();
    final expandable = _find<IExpandable>();
    final selectable = _find<ISelectable>();
    final rangeAdjustable = _find<IRangeAdjustable>();
    final draggable = _find<IDraggable>();
    final dropTarget = _find<IDropTarget>();
    final focusable = _find<IFocusable>();
    final hoverable = _find<IHoverable>();
    final shortcutable = _find<IShortcutable>();
    final contextMenuable = _find<IContextMenuable>();
    final zoomPannable = _find<IZoomPannable>();
    final swipeable = _find<ISwipeable>();

    var current = widget.child;

    if (zoomPannable != null) {
      current = _wrapZoom(current, zoomPannable);
    }

    current = _wrapGestures(
      current,
      clickable: clickable,
      toggleable: toggleable,
      expandable: expandable,
      selectable: selectable,
      contextMenuable: contextMenuable,
      swipeable: swipeable,
      draggable: draggable,
    );

    if (draggable != null) {
      current = _wrapDraggable(context, current, draggable);
    }

    if (dropTarget != null) {
      current = _wrapDropTarget(current, dropTarget);
    }

    if (hoverable != null) {
      current = MouseRegion(
        onEnter: (_) {
          hoverable.hoverEnter();
          _notifyMutated();
        },
        onExit: (_) {
          hoverable.hoverLeave();
          _notifyMutated();
        },
        child: current,
      );
    }

    if (focusable != null || shortcutable != null) {
      current = _wrapFocusAndShortcuts(
        current,
        focusable: focusable,
        shortcutable: shortcutable,
      );
    }

    return _wrapSemantics(
      current,
      clickable: clickable,
      toggleable: toggleable,
      expandable: expandable,
      selectable: selectable,
      rangeAdjustable: rangeAdjustable,
    );
  }
}
