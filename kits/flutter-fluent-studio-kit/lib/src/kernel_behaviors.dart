import 'kernel_runtime_types.dart';

/// Base contract for any orthogonal capability attached to a `KernelNode`.
abstract interface class IAttachable {
  String get attachmentKind;
  String? get attachedNodeId;
  void onAttach(String nodeId);
  void onDetach(String nodeId);
}

/// Canonical interactive behavior families composable on a single node.
enum KernelOperationBehaviorKind {
  clickable('clickable'),
  toggleable('toggleable'),
  textEditable('text_editable'),
  selectable('selectable'),
  rangeAdjustable('range_adjustable'),
  draggable('draggable'),
  scrollable('scrollable'),
  focusable('focusable'),
  hoverable('hoverable'),
  dropTarget('drop_target'),
  expandable('expandable'),
  shortcutable('shortcutable'),
  contextMenuable('context_menuable'),
  zoomPannable('zoom_pannable'),
  swipeable('swipeable');

  const KernelOperationBehaviorKind(this.wireValue);
  final String wireValue;
}

/// Atomic UI operation intents dispatched through `IOperatable`.
enum KernelUiOperationKind {
  tap,
  doubleTap,
  longPress,
  toggle,
  setChecked,
  input,
  clear,
  submit,
  select,
  deselect,
  setValue,
  increment,
  decrement,
  dragStart,
  dragMove,
  dragEnd,
  scrollTo,
  scrollBy,
  scrollIntoView,
  focus,
  blur,
  hoverEnter,
  hoverLeave,
  dragEnter,
  dragOver,
  dragLeave,
  drop,
  expand,
  collapse,
  toggleExpand,
  triggerShortcut,
  openContextMenu,
  closeContextMenu,
  selectContextItem,
  zoomTo,
  zoomBy,
  panBy,
  resetViewport,
  swipe,
}

/// Axis constraint shared by draggable and scrollable behaviors.
enum KernelOperationAxis { both, horizontal, vertical }

/// Cardinal swipe direction used by `ISwipeable`.
enum KernelSwipeDirection { left, right, up, down }

/// Declarative shortcut binding mapping key combos to abstract UI actions.
class KernelShortcutBinding {
  const KernelShortcutBinding({
    required this.keys,
    required this.action,
    this.description,
  });

  final String keys;
  final String action;
  final String? description;
}

/// Declarative context-menu item specification used by `IContextMenuable`.
class KernelContextMenuItemSpec {
  const KernelContextMenuItemSpec({
    required this.id,
    required this.label,
    this.command,
    this.disabled = false,
  });

  final String id;
  final String label;
  final String? command;
  final bool disabled;
}

/// Viewport anchor coordinates for an open context menu.
class KernelContextMenuAnchor {
  const KernelContextMenuAnchor({required this.x, required this.y});

  final double x;
  final double y;
}

/// Structured command dispatched to an `IOperatable` or `KernelBehaviorHost`.
class KernelUiOperation {
  const KernelUiOperation({
    required this.kind,
    this.value,
    this.x,
    this.y,
    this.dx,
    this.dy,
    this.step,
    this.optionId,
    this.payload,
    this.payloadType,
    this.shortcut,
    this.menuItemId,
    this.scale,
    this.scaleDelta,
    this.direction,
  });

  final KernelUiOperationKind kind;
  final Object? value;
  final double? x;
  final double? y;
  final double? dx;
  final double? dy;
  final double? step;
  final String? optionId;
  final Object? payload;
  final String? payloadType;
  final String? shortcut;
  final String? menuItemId;
  final double? scale;
  final double? scaleDelta;
  final KernelSwipeDirection? direction;
}

/// Deterministic outcome returned after dispatching a `KernelUiOperation`.
class KernelUiOperationResult {
  const KernelUiOperationResult({
    required this.ok,
    this.handledBy,
    this.commandTriggered,
    this.value,
    this.reason,
  });

  final bool ok;
  final KernelOperationBehaviorKind? handledBy;
  final String? commandTriggered;
  final Object? value;
  final String? reason;
}

/// Sparse live state snapshot aggregated across attached behaviors.
class KernelOperationStateSnapshot {
  const KernelOperationStateSnapshot({
    this.enabled,
    this.pressed,
    this.checked,
    this.indeterminate,
    this.selected,
    this.focused,
    this.hovered,
    this.dragging,
    this.readOnly,
    this.value,
    this.numericValue,
    this.scrollX,
    this.scrollY,
    this.maxScrollX,
    this.maxScrollY,
    this.dragOver,
    this.expanded,
    this.contextMenuOpen,
    this.scale,
    this.panX,
    this.panY,
    this.lastSwipeDirection,
  });

  final bool? enabled;
  final bool? pressed;
  final bool? checked;
  final bool? indeterminate;
  final bool? selected;
  final bool? focused;
  final bool? hovered;
  final bool? dragging;
  final bool? readOnly;
  final String? value;
  final double? numericValue;
  final double? scrollX;
  final double? scrollY;
  final double? maxScrollX;
  final double? maxScrollY;
  final bool? dragOver;
  final bool? expanded;
  final bool? contextMenuOpen;
  final double? scale;
  final double? panX;
  final double? panY;
  final KernelSwipeDirection? lastSwipeDirection;

  KernelOperationStateSnapshot merge(KernelOperationStateSnapshot other) =>
      KernelOperationStateSnapshot(
        enabled: other.enabled ?? enabled,
        pressed: other.pressed ?? pressed,
        checked: other.checked ?? checked,
        indeterminate: other.indeterminate ?? indeterminate,
        selected: other.selected ?? selected,
        focused: other.focused ?? focused,
        hovered: other.hovered ?? hovered,
        dragging: other.dragging ?? dragging,
        readOnly: other.readOnly ?? readOnly,
        value: other.value ?? value,
        numericValue: other.numericValue ?? numericValue,
        scrollX: other.scrollX ?? scrollX,
        scrollY: other.scrollY ?? scrollY,
        maxScrollX: other.maxScrollX ?? maxScrollX,
        maxScrollY: other.maxScrollY ?? maxScrollY,
        dragOver: other.dragOver ?? dragOver,
        expanded: other.expanded ?? expanded,
        contextMenuOpen: other.contextMenuOpen ?? contextMenuOpen,
        scale: other.scale ?? scale,
        panX: other.panX ?? panX,
        panY: other.panY ?? panY,
        lastSwipeDirection: other.lastSwipeDirection ?? lastSwipeDirection,
      );
}

/// Root interface for any attachable interactive UI operation capability.
abstract interface class IOperatable implements IAttachable {
  KernelOperationBehaviorKind get behaviorKind;
  bool get enabled;
  set enabled(bool next);
  String? get command;
  String? get bindKey;
  List<KernelUiOperationKind> get supportedOperations;
  bool canOperate(KernelUiOperation op);
  KernelUiOperationResult operate(KernelUiOperation op);
  KernelOperationStateSnapshot readOperationState();
}

abstract interface class IClickable implements IOperatable {
  bool get pressed;
  int get pressCount;
  KernelUiOperationResult tap();
  KernelUiOperationResult doubleTap();
  KernelUiOperationResult longPress();
}

abstract interface class IToggleable implements IOperatable {
  bool get checked;
  bool? get indeterminate;
  KernelUiOperationResult toggle();
  KernelUiOperationResult setChecked(bool next);
}

abstract interface class ITextEditable implements IOperatable {
  String get value;
  String? get placeholder;
  bool get readOnly;
  int? get maxLength;
  bool? get obscureText;
  KernelUiOperationResult input(String text);
  KernelUiOperationResult clear();
  KernelUiOperationResult submit();
}

abstract interface class ISelectable implements IOperatable {
  bool get selected;
  List<String> get selectedValues;
  bool get multiple;
  KernelUiOperationResult select(String value);
  KernelUiOperationResult deselect([String? value]);
}

abstract interface class IRangeAdjustable implements IOperatable {
  double get value;
  double get min;
  double get max;
  double get step;
  KernelUiOperationResult setValue(double next);
  KernelUiOperationResult increment([double? stepOverride]);
  KernelUiOperationResult decrement([double? stepOverride]);
}

abstract interface class IDraggable implements IOperatable {
  bool get dragging;
  KernelOperationAxis get axis;
  double get offsetX;
  double get offsetY;
  KernelUiOperationResult dragStart(double x, double y);
  KernelUiOperationResult dragMove(double dx, double dy);
  KernelUiOperationResult dragEnd();
}

abstract interface class IScrollable implements IOperatable {
  double get scrollX;
  double get scrollY;
  double get maxScrollX;
  double get maxScrollY;
  KernelOperationAxis get axis;
  KernelUiOperationResult scrollTo(double x, double y);
  KernelUiOperationResult scrollBy(double dx, double dy);
  KernelUiOperationResult scrollIntoView();
}

abstract interface class IFocusable implements IOperatable {
  bool get focused;
  int? get tabIndex;
  KernelUiOperationResult focus();
  KernelUiOperationResult blur();
}

abstract interface class IHoverable implements IOperatable {
  bool get hovered;
  String? get tooltip;
  KernelUiOperationResult hoverEnter();
  KernelUiOperationResult hoverLeave();
}

abstract interface class IDropTarget implements IOperatable {
  bool get dragOver;
  List<String>? get acceptedTypes;
  Object? get lastPayload;
  bool canAccept([String? payloadType]);
  KernelUiOperationResult dragEnter([String? payloadType]);
  KernelUiOperationResult dragOverMove([String? payloadType]);
  KernelUiOperationResult dragLeave();
  KernelUiOperationResult drop(Object? payload, [String? payloadType]);
}

abstract interface class IExpandable implements IOperatable {
  bool get expanded;
  KernelUiOperationResult expand();
  KernelUiOperationResult collapse();
  KernelUiOperationResult toggleExpand();
}

abstract interface class IShortcutable implements IOperatable {
  List<KernelShortcutBinding> get bindings;
  String? get lastTriggeredAction;
  KernelUiOperationResult triggerShortcut(String keysOrAction);
}

abstract interface class IContextMenuable implements IOperatable {
  bool get open;
  List<KernelContextMenuItemSpec> get items;
  KernelContextMenuAnchor? get anchor;
  KernelUiOperationResult openContextMenu(double x, double y);
  KernelUiOperationResult closeContextMenu();
  KernelUiOperationResult selectContextItem(String itemId);
}

abstract interface class IZoomPannable implements IOperatable {
  double get scale;
  double get minScale;
  double get maxScale;
  double get panX;
  double get panY;
  KernelUiOperationResult zoomTo(double scale);
  KernelUiOperationResult zoomBy(double delta);
  KernelUiOperationResult panBy(double dx, double dy);
  KernelUiOperationResult resetViewport();
}

abstract interface class ISwipeable implements IOperatable {
  List<KernelSwipeDirection> get allowedDirections;
  double get thresholdPx;
  KernelSwipeDirection? get lastDirection;
  KernelUiOperationResult swipe(KernelSwipeDirection direction);
}

/// Callback invoked when a behavior emits a semantic command intent.
typedef KernelBehaviorCommandCallback = void Function(String command, Object? payload);

abstract class KernelBaseOperatable implements IOperatable {
  KernelBaseOperatable({
    bool enabled = true,
    this.command,
    this.bindKey,
    this.onCommand,
  }) : _enabled = enabled;

  bool _enabled;
  String? _attachedNodeId;
  @override
  final String? command;
  @override
  final String? bindKey;
  final KernelBehaviorCommandCallback? onCommand;

  @override
  String get attachmentKind => 'operation';
  @override
  String? get attachedNodeId => _attachedNodeId;
  @override
  bool get enabled => _enabled;
  @override
  set enabled(bool next) => _enabled = next;

  @override
  void onAttach(String nodeId) => _attachedNodeId = nodeId;
  @override
  void onDetach(String nodeId) => _attachedNodeId = null;

  @override
  bool canOperate(KernelUiOperation op) =>
      _enabled && supportedOperations.contains(op.kind);

  KernelUiOperationResult ok([
    Object? value,
    String? commandTriggered,
    bool emitCommand = true,
  ]) {
    final cmd = emitCommand ? (commandTriggered ?? command) : null;
    if (cmd != null && onCommand != null) onCommand!(cmd, value);
    return KernelUiOperationResult(
      ok: true,
      handledBy: behaviorKind,
      commandTriggered: cmd,
      value: value,
    );
  }

  KernelUiOperationResult okSilent([Object? value]) => ok(value, null, false);

  KernelUiOperationResult reject(String reason) => KernelUiOperationResult(
        ok: false,
        handledBy: behaviorKind,
        reason: reason,
      );
}

class KernelClickable extends KernelBaseOperatable implements IClickable {
  KernelClickable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    this.enableDoubleTap = false,
    this.onTap,
  });

  final bool enableDoubleTap;
  final void Function(KernelUiOperationKind kind)? onTap;
  bool _pressed = false;
  int _pressCount = 0;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.clickable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.tap,
        KernelUiOperationKind.doubleTap,
        KernelUiOperationKind.longPress,
      ];
  @override
  bool get pressed => _pressed;
  @override
  int get pressCount => _pressCount;

  KernelUiOperationResult _trigger(KernelUiOperationKind kind) {
    if (!enabled) return reject('Behavior is disabled.');
    _pressed = true;
    _pressCount += 1;
    onTap?.call(kind);
    final res = ok(_pressCount);
    _pressed = false;
    return res;
  }

  @override
  KernelUiOperationResult tap() => _trigger(KernelUiOperationKind.tap);
  @override
  KernelUiOperationResult doubleTap() => _trigger(KernelUiOperationKind.doubleTap);
  @override
  KernelUiOperationResult longPress() => _trigger(KernelUiOperationKind.longPress);

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.tap ||
        op.kind == KernelUiOperationKind.doubleTap ||
        op.kind == KernelUiOperationKind.longPress) {
      return _trigger(op.kind);
    }
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() =>
      KernelOperationStateSnapshot(enabled: enabled, pressed: _pressed ? true : null);
}

class KernelToggleable extends KernelBaseOperatable implements IToggleable {
  KernelToggleable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    bool checked = false,
    bool? indeterminate,
    this.onChanged,
  })  : _checked = checked,
        _indeterminate = indeterminate;

  final void Function(bool checked)? onChanged;
  bool _checked;
  bool? _indeterminate;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.toggleable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.toggle,
        KernelUiOperationKind.setChecked,
      ];
  @override
  bool get checked => _checked;
  @override
  bool? get indeterminate => _indeterminate;

  @override
  KernelUiOperationResult setChecked(bool next) {
    if (!enabled) return reject('Behavior is disabled.');
    _checked = next;
    _indeterminate = false;
    onChanged?.call(next);
    return ok(next);
  }

  @override
  KernelUiOperationResult toggle() => setChecked(!_checked);

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.toggle) return toggle();
    if (op.kind == KernelUiOperationKind.setChecked) return setChecked(op.value == true);
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        checked: _checked,
        indeterminate: _indeterminate == true ? true : null,
      );
}

class KernelTextEditable extends KernelBaseOperatable implements ITextEditable {
  KernelTextEditable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    String value = '',
    this.placeholder,
    this.readOnly = false,
    this.maxLength,
    this.obscureText,
    this.onChanged,
    this.onSubmit,
  }) : _value = value;

  final void Function(String value)? onChanged;
  final void Function(String value)? onSubmit;
  String _value;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.textEditable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.input,
        KernelUiOperationKind.clear,
        KernelUiOperationKind.submit,
      ];
  @override
  String get value => _value;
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
    _value = (limit != null && text.length > limit) ? text.substring(0, limit) : text;
    onChanged?.call(_value);
    return ok(_value);
  }

  @override
  KernelUiOperationResult clear() => input('');
  @override
  KernelUiOperationResult submit() {
    if (!enabled) return reject('Behavior is disabled.');
    onSubmit?.call(_value);
    return ok(_value);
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
        value: _value,
      );
}

class KernelSelectable extends KernelBaseOperatable implements ISelectable {
  KernelSelectable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    this.multiple = false,
    List<String> selectedValues = const <String>[],
    this.onSelectionChanged,
  }) : _values = Set<String>.of(selectedValues);

  final void Function(List<String> values)? onSelectionChanged;
  final Set<String> _values;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.selectable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.select,
        KernelUiOperationKind.deselect,
      ];
  @override
  bool get selected => _values.isNotEmpty;
  @override
  List<String> get selectedValues => _values.toList(growable: false);
  @override
  final bool multiple;

  @override
  KernelUiOperationResult select(String value) {
    if (!enabled) return reject('Behavior is disabled.');
    if (!multiple) _values.clear();
    _values.add(value);
    final snap = selectedValues;
    onSelectionChanged?.call(snap);
    return ok(snap);
  }

  @override
  KernelUiOperationResult deselect([String? value]) {
    if (!enabled) return reject('Behavior is disabled.');
    if (value == null) {
      _values.clear();
    } else {
      _values.remove(value);
    }
    final snap = selectedValues;
    onSelectionChanged?.call(snap);
    return ok(snap);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.select) {
      return select(op.optionId ?? (op.value ?? '__self__').toString());
    }
    if (op.kind == KernelUiOperationKind.deselect) {
      return deselect(op.optionId ?? op.value?.toString());
    }
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        selected: selected,
        value: _values.isEmpty ? null : _values.join(','),
      );
}

class KernelRangeAdjustable extends KernelBaseOperatable implements IRangeAdjustable {
  KernelRangeAdjustable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    double? value,
    this.onChanged,
  }) : _value = (value ?? min).clamp(min, max).toDouble();

  final void Function(double value)? onChanged;
  double _value;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.rangeAdjustable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.setValue,
        KernelUiOperationKind.increment,
        KernelUiOperationKind.decrement,
      ];
  @override
  double get value => _value;
  @override
  final double min;
  @override
  final double max;
  @override
  final double step;

  @override
  KernelUiOperationResult setValue(double next) {
    if (!enabled) return reject('Behavior is disabled.');
    if (!next.isFinite) return reject('Numeric value must be finite.');
    _value = next.clamp(min, max).toDouble();
    onChanged?.call(_value);
    return ok(_value);
  }

  @override
  KernelUiOperationResult increment([double? stepOverride]) => setValue(_value + (stepOverride ?? step));
  @override
  KernelUiOperationResult decrement([double? stepOverride]) => setValue(_value - (stepOverride ?? step));

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.setValue && op.value is num) {
      return setValue((op.value! as num).toDouble());
    }
    if (op.kind == KernelUiOperationKind.increment) return increment(op.step);
    if (op.kind == KernelUiOperationKind.decrement) return decrement(op.step);
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        numericValue: _value,
        value: _value.toString(),
      );
}

class KernelDraggable extends KernelBaseOperatable implements IDraggable {
  KernelDraggable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    this.axis = KernelOperationAxis.both,
    this.dragPayload,
    this.dragPayloadType,
  });

  final Object? dragPayload;
  final String? dragPayloadType;
  bool _dragging = false;
  double _offsetX = 0;
  double _offsetY = 0;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.draggable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.dragStart,
        KernelUiOperationKind.dragMove,
        KernelUiOperationKind.dragEnd,
      ];
  @override
  bool get dragging => _dragging;
  @override
  final KernelOperationAxis axis;
  @override
  double get offsetX => _offsetX;
  @override
  double get offsetY => _offsetY;

  @override
  KernelUiOperationResult dragStart(double x, double y) {
    if (!enabled) return reject('Behavior is disabled.');
    _dragging = true;
    _offsetX = x;
    _offsetY = y;
    return ok(<String, double>{'x': _offsetX, 'y': _offsetY});
  }

  @override
  KernelUiOperationResult dragMove(double dx, double dy) {
    if (!enabled || !_dragging) return reject('Drag session is not active.');
    if (axis != KernelOperationAxis.vertical) _offsetX += dx;
    if (axis != KernelOperationAxis.horizontal) _offsetY += dy;
    return ok(<String, double>{'x': _offsetX, 'y': _offsetY});
  }

  @override
  KernelUiOperationResult dragEnd() {
    if (!enabled || !_dragging) return reject('Drag session is not active.');
    _dragging = false;
    return ok(<String, double>{'x': _offsetX, 'y': _offsetY});
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.dragStart) return dragStart(op.x ?? 0, op.y ?? 0);
    if (op.kind == KernelUiOperationKind.dragMove) return dragMove(op.dx ?? 0, op.dy ?? 0);
    if (op.kind == KernelUiOperationKind.dragEnd) return dragEnd();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() =>
      KernelOperationStateSnapshot(enabled: enabled, dragging: _dragging ? true : null);
}

class KernelScrollable extends KernelBaseOperatable implements IScrollable {
  KernelScrollable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    this.axis = KernelOperationAxis.vertical,
    double maxScrollX = 0,
    double maxScrollY = 0,
    double scrollX = 0,
    double scrollY = 0,
  })  : maxScrollX = maxScrollX < 0 ? 0 : maxScrollX,
        maxScrollY = maxScrollY < 0 ? 0 : maxScrollY,
        _scrollX = scrollX.clamp(0, maxScrollX < 0 ? 0 : maxScrollX).toDouble(),
        _scrollY = scrollY.clamp(0, maxScrollY < 0 ? 0 : maxScrollY).toDouble();

  double _scrollX;
  double _scrollY;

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
  @override
  final double maxScrollX;
  @override
  final double maxScrollY;
  @override
  double get scrollX => _scrollX;
  @override
  double get scrollY => _scrollY;

  @override
  KernelUiOperationResult scrollTo(double x, double y) {
    if (!enabled) return reject('Behavior is disabled.');
    if (axis != KernelOperationAxis.vertical) _scrollX = x.clamp(0, maxScrollX).toDouble();
    if (axis != KernelOperationAxis.horizontal) _scrollY = y.clamp(0, maxScrollY).toDouble();
    return ok(<String, double>{'scrollX': _scrollX, 'scrollY': _scrollY});
  }

  @override
  KernelUiOperationResult scrollBy(double dx, double dy) => scrollTo(_scrollX + dx, _scrollY + dy);
  @override
  KernelUiOperationResult scrollIntoView() =>
      enabled ? ok(<String, double>{'scrollX': _scrollX, 'scrollY': _scrollY}) : reject('Behavior is disabled.');

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.scrollTo) return scrollTo(op.x ?? _scrollX, op.y ?? _scrollY);
    if (op.kind == KernelUiOperationKind.scrollBy) return scrollBy(op.dx ?? 0, op.dy ?? 0);
    if (op.kind == KernelUiOperationKind.scrollIntoView) return scrollIntoView();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() => KernelOperationStateSnapshot(
        enabled: enabled,
        scrollX: _scrollX,
        scrollY: _scrollY,
        maxScrollX: maxScrollX,
        maxScrollY: maxScrollY,
      );
}

class KernelFocusable extends KernelBaseOperatable implements IFocusable {
  KernelFocusable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    bool focused = false,
    this.tabIndex,
  }) : _focused = focused;

  bool _focused;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.focusable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.focus,
        KernelUiOperationKind.blur,
      ];
  @override
  bool get focused => _focused;
  @override
  final int? tabIndex;

  @override
  KernelUiOperationResult focus() {
    if (!enabled) return reject('Behavior is disabled.');
    _focused = true;
    return ok(true);
  }

  @override
  KernelUiOperationResult blur() {
    if (!enabled) return reject('Behavior is disabled.');
    _focused = false;
    return ok(false);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.focus) return focus();
    if (op.kind == KernelUiOperationKind.blur) return blur();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() =>
      KernelOperationStateSnapshot(enabled: enabled, focused: _focused ? true : null);
}

class KernelHoverable extends KernelBaseOperatable implements IHoverable {
  KernelHoverable({
    super.enabled,
    super.command,
    super.bindKey,
    super.onCommand,
    bool hovered = false,
    this.tooltip,
  }) : _hovered = hovered;

  bool _hovered;

  @override
  KernelOperationBehaviorKind get behaviorKind => KernelOperationBehaviorKind.hoverable;
  @override
  List<KernelUiOperationKind> get supportedOperations => const <KernelUiOperationKind>[
        KernelUiOperationKind.hoverEnter,
        KernelUiOperationKind.hoverLeave,
      ];
  @override
  bool get hovered => _hovered;
  @override
  final String? tooltip;

  @override
  KernelUiOperationResult hoverEnter() {
    if (!enabled) return reject('Behavior is disabled.');
    _hovered = true;
    return ok(true);
  }

  @override
  KernelUiOperationResult hoverLeave() {
    if (!enabled) return reject('Behavior is disabled.');
    _hovered = false;
    return ok(false);
  }

  @override
  KernelUiOperationResult operate(KernelUiOperation op) {
    if (op.kind == KernelUiOperationKind.hoverEnter) return hoverEnter();
    if (op.kind == KernelUiOperationKind.hoverLeave) return hoverLeave();
    return reject('Unsupported operation: ${op.kind.name}');
  }

  @override
  KernelOperationStateSnapshot readOperationState() =>
      KernelOperationStateSnapshot(enabled: enabled, hovered: _hovered ? true : null);
}

/// Maps fine-grained `KernelUiOperationKind` entries to `KernelNodeActionKind`.
List<KernelNodeActionKind> mapOperationsToKernelRuntimeActions(
  Iterable<KernelUiOperationKind> ops,
) {
  final out = <KernelNodeActionKind>{};
  for (final op in ops) {
    switch (op) {
      case KernelUiOperationKind.tap:
        out.add(KernelNodeActionKind.tap);
      case KernelUiOperationKind.input:
        out.add(KernelNodeActionKind.input);
      case KernelUiOperationKind.toggle:
      case KernelUiOperationKind.toggleExpand:
        out.add(KernelNodeActionKind.toggle);
      case KernelUiOperationKind.select:
        out.add(KernelNodeActionKind.select);
      case KernelUiOperationKind.scrollIntoView:
        out.add(KernelNodeActionKind.scrollIntoView);
      default:
        break;
    }
  }
  return out.toList(growable: false);
}

/// Maps a `KernelNodeActionKind` back to its corresponding `KernelUiOperationKind`.
KernelUiOperationKind mapRuntimeActionToOperationKind(KernelNodeActionKind action) {
  return switch (action) {
    KernelNodeActionKind.tap => KernelUiOperationKind.tap,
    KernelNodeActionKind.input => KernelUiOperationKind.input,
    KernelNodeActionKind.toggle => KernelUiOperationKind.toggle,
    KernelNodeActionKind.select => KernelUiOperationKind.select,
    KernelNodeActionKind.scrollIntoView => KernelUiOperationKind.scrollIntoView,
  };
}

/// Maps a `KernelNodeActionKind` to all candidate `KernelUiOperationKind` intents.
List<KernelUiOperationKind> mapRuntimeActionToOperationKinds(KernelNodeActionKind action) {
  return switch (action) {
    KernelNodeActionKind.toggle => const <KernelUiOperationKind>[
        KernelUiOperationKind.toggle,
        KernelUiOperationKind.toggleExpand,
      ],
    _ => <KernelUiOperationKind>[mapRuntimeActionToOperationKind(action)],
  };
}

/// Composable attachment host managing orthogonal `IOperatable` behaviors on one node.
class KernelBehaviorHost {
  KernelBehaviorHost(this.nodeId, [Iterable<IOperatable> initial = const <IOperatable>[]]) {
    for (final b in initial) {
      attach(b);
    }
  }

  final String nodeId;
  final Map<KernelOperationBehaviorKind, IOperatable> _behaviors =
      <KernelOperationBehaviorKind, IOperatable>{};

  void attach(IOperatable behavior) {
    final prev = _behaviors[behavior.behaviorKind];
    if (prev != null && prev != behavior) prev.onDetach(nodeId);
    _behaviors[behavior.behaviorKind] = behavior;
    behavior.onAttach(nodeId);
  }

  bool detach(KernelOperationBehaviorKind kind) {
    final prev = _behaviors.remove(kind);
    if (prev == null) return false;
    prev.onDetach(nodeId);
    return true;
  }

  List<IOperatable> listBehaviors() => _behaviors.values.toList(growable: false);

  KernelOperationStateSnapshot aggregateState() {
    var merged = const KernelOperationStateSnapshot();
    for (final b in _behaviors.values) {
      merged = merged.merge(b.readOperationState());
    }
    return merged;
  }

  KernelUiOperationResult dispatch(KernelUiOperation op) {
    for (final b in _behaviors.values) {
      if (b.supportedOperations.contains(op.kind)) return b.operate(op);
    }
    return KernelUiOperationResult(
      ok: false,
      reason: 'No attached behavior handles operation "${op.kind.name}".',
    );
  }

  void detachAll() {
    for (final b in _behaviors.values) {
      b.onDetach(nodeId);
    }
    _behaviors.clear();
  }
}
