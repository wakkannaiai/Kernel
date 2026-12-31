import 'kernel_behaviors.dart';

/// Logical stacking layer occupied by an [IActivatable] page or modal.
enum KernelActivationLayerKind {
  game('game'),
  page('page'),
  menu('menu'),
  modal('modal'),
  overlay('overlay');

  const KernelActivationLayerKind(this.wireValue);
  final String wireValue;
}

/// Serializable snapshot of an [IActivatable] node's lifecycle state.
class KernelActivationSnapshot {
  const KernelActivationSnapshot({
    required this.activationId,
    required this.layer,
    required this.modal,
    required this.active,
    required this.activationCount,
  });

  final String activationId;
  final KernelActivationLayerKind layer;
  final bool modal;
  final bool active;
  final int activationCount;

  Map<String, Object?> toJson() => <String, Object?>{
        'activationId': activationId,
        'layer': layer.wireValue,
        'modal': modal,
        'active': active,
        'activationCount': activationCount,
      };
}

typedef KernelActivationChangeListener = void Function(
  bool active,
  KernelActivationSnapshot snapshot,
);

/// Orthogonal page/modal activation capability modeled after Unreal CommonUI.
abstract interface class IActivatable implements IAttachable {
  String get activationId;
  KernelActivationLayerKind get layer;
  bool get modal;
  bool get active;
  int get activationCount;

  bool activate();
  bool deactivate();
  bool handleBack();
  void Function() subscribe(KernelActivationChangeListener listener);
  KernelActivationSnapshot readActivationState();
}

typedef KernelActivationStackListener = void Function(
  IActivatable? activeNode,
  List<IActivatable> stack,
);

/// Exclusive activation stack managing input focus routing and back navigation.
abstract interface class IActivationStack {
  List<IActivatable> get stack;
  IActivatable? get activeNode;

  void push(IActivatable node);
  IActivatable? pop();
  bool remove(String activationId);
  bool dispatchBack();
  bool isInputBlockedFor(String activationId);
  void Function() subscribe(KernelActivationStackListener listener);
}

/// Default orthogonal [IActivatable] page/modal lifecycle implementation.
class KernelActivatable implements IActivatable {
  KernelActivatable({
    required this.activationId,
    this.layer = KernelActivationLayerKind.page,
    bool? modal,
    this.onActivated,
    this.onDeactivated,
    this.onBack,
  }) : modal = modal ?? (layer == KernelActivationLayerKind.modal);

  @override
  final String activationId;
  @override
  final KernelActivationLayerKind layer;
  @override
  final bool modal;
  final void Function()? onActivated;
  final void Function()? onDeactivated;
  final bool Function()? onBack;

  String? _attachedNodeId;
  bool _active = false;
  int _activationCount = 0;
  final Set<KernelActivationChangeListener> _listeners = <KernelActivationChangeListener>{};

  @override
  String get attachmentKind => 'activation';
  @override
  String? get attachedNodeId => _attachedNodeId;
  @override
  bool get active => _active;
  @override
  int get activationCount => _activationCount;

  @override
  void onAttach(String nodeId) => _attachedNodeId = nodeId;
  @override
  void onDetach(String nodeId) => _attachedNodeId = null;

  void _notifyListeners() {
    final snap = readActivationState();
    for (final listener in List<KernelActivationChangeListener>.of(_listeners)) {
      listener(_active, snap);
    }
  }

  @override
  bool activate() {
    if (_active) return false;
    _active = true;
    _activationCount += 1;
    onActivated?.call();
    _notifyListeners();
    return true;
  }

  @override
  bool deactivate() {
    if (!_active) return false;
    _active = false;
    onDeactivated?.call();
    _notifyListeners();
    return true;
  }

  @override
  bool handleBack() {
    if (!_active) return false;
    if (onBack?.call() == true) return true;
    return deactivate();
  }

  @override
  void Function() subscribe(KernelActivationChangeListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  @override
  KernelActivationSnapshot readActivationState() => KernelActivationSnapshot(
        activationId: activationId,
        layer: layer,
        modal: modal,
        active: _active,
        activationCount: _activationCount,
      );
}

/// Default [IActivationStack] enforcing exclusive modal input blocking and back routing.
class KernelActivationStack implements IActivationStack {
  final List<IActivatable> _stack = <IActivatable>[];
  final Set<KernelActivationStackListener> _listeners = <KernelActivationStackListener>{};

  @override
  List<IActivatable> get stack => List<IActivatable>.unmodifiable(_stack);

  @override
  IActivatable? get activeNode => _stack.isEmpty ? null : _stack.last;

  void _notifyListeners() {
    final top = activeNode;
    final snap = stack;
    for (final listener in List<KernelActivationStackListener>.of(_listeners)) {
      listener(top, snap);
    }
  }

  @override
  void push(IActivatable node) {
    final prevTop = activeNode;
    _stack.removeWhere((item) => item.activationId == node.activationId);
    if (prevTop != null && prevTop != node) {
      prevTop.deactivate();
    }
    _stack.add(node);
    node.activate();
    _notifyListeners();
  }

  @override
  IActivatable? pop() {
    if (_stack.isEmpty) return null;
    final removed = _stack.removeLast();
    removed.deactivate();
    activeNode?.activate();
    _notifyListeners();
    return removed;
  }

  @override
  bool remove(String activationId) {
    final idx = _stack.indexWhere((item) => item.activationId == activationId);
    if (idx < 0) return false;
    final wasTop = idx == _stack.length - 1;
    final removed = _stack.removeAt(idx);
    removed.deactivate();
    if (wasTop) activeNode?.activate();
    _notifyListeners();
    return true;
  }

  @override
  bool dispatchBack() {
    final top = activeNode;
    if (top == null) return false;
    final handled = top.handleBack();
    if (handled && !top.active) {
      pop();
    }
    return handled;
  }

  @override
  bool isInputBlockedFor(String activationId) {
    final idx = _stack.indexWhere((item) => item.activationId == activationId);
    if (idx < 0) return false;
    for (var i = idx + 1; i < _stack.length; i += 1) {
      if (_stack[i].modal) return true;
    }
    return false;
  }

  @override
  void Function() subscribe(KernelActivationStackListener listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }
}
