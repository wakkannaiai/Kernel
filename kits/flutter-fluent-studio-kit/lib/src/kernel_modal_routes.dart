import 'package:flutter/foundation.dart';
import 'kernel_activation.dart';

/// Node instance declaration inside a strict-modal `routes.kui` 1.0 graph.
class KernelRouteNodeDef {
  const KernelRouteNodeDef({
    required this.file,
    this.title,
  });

  final String file;
  final String? title;
}

/// Directed control-flow edge connecting a `.kui` exit port to `push` or `pop`.
class KernelRouteEdge {
  const KernelRouteEdge({
    required this.from,
    required this.op,
    this.to,
    this.returnTo,
    this.map,
  });

  final String from;
  final String op;
  final String? to;
  final String? returnTo;
  final Map<String, String>? map;
}

/// Single active or suspended frame in a strict-modal route stack.
class KernelRouteStackFrame {
  KernelRouteStackFrame({
    required this.nodeId,
    required this.file,
    required this.entry,
    required this.depth,
    Map<String, Object?>? params,
  }) : params = Map<String, Object?>.from(params ?? const <String, Object?>{});

  final String nodeId;
  final String file;
  String entry;
  final int depth;
  final Map<String, Object?> params;

  Map<String, Object?> toJson() => <String, Object?>{
        'nodeId': nodeId,
        'file': file,
        'entry': entry,
        'params': Map<String, Object?>.from(params),
        'depth': depth,
      };
}

/// Serializable snapshot returned by `Navigation.getState`.
class KernelNavigationState {
  const KernelNavigationState({
    required this.main,
    required this.exited,
    required this.activeDepth,
    this.activeNode,
    this.activeFile,
    this.activeEntry,
    required this.stack,
  });

  final String main;
  final bool exited;
  final int activeDepth;
  final String? activeNode;
  final String? activeFile;
  final String? activeEntry;
  final List<KernelRouteStackFrame> stack;

  Map<String, Object?> toJson() => <String, Object?>{
        'main': main,
        'exited': exited,
        'activeDepth': activeDepth,
        if (activeNode != null) 'activeNode': activeNode,
        if (activeFile != null) 'activeFile': activeFile,
        if (activeEntry != null) 'activeEntry': activeEntry,
        'stack': stack.map((f) => f.toJson()).toList(growable: false),
      };
}

/// Result returned by `triggerExit` and `pop`.
class KernelNavigationTransitionResult {
  const KernelNavigationTransitionResult({
    required this.op,
    required this.exited,
    this.exitId,
    required this.state,
  });

  final String op;
  final bool exited;
  final String? exitId;
  final KernelNavigationState state;

  Map<String, Object?> toJson() => <String, Object?>{
        'op': op,
        'exited': exited,
        if (exitId != null) 'exitId': exitId,
        'state': state.toJson(),
      };
}

/// Delegate interface consumed by `KernelRuntimeController` for KUIP `Navigation.*` RPCs.
abstract interface class KernelNavigationDelegate {
  KernelNavigationState getState();
  KernelNavigationTransitionResult triggerExit(
    String exitId, [
    Map<String, Object?> payload = const <String, Object?>{},
  ]);
  KernelNavigationTransitionResult pop([
    Map<String, Object?> payload = const <String, Object?>{},
  ]);
  KernelNavigationState reset();
}

(String, String)? _parsePortRef(String ref) {
  final trimmed = ref.trim();
  final dot = trimmed.indexOf('.');
  if (dot <= 0 || dot != trimmed.lastIndexOf('.') || dot == trimmed.length - 1) {
    return null;
  }
  final nodeId = trimmed.substring(0, dot).trim();
  final portId = trimmed.substring(dot + 1).trim();
  if (nodeId.isEmpty || portId.isEmpty) return null;
  return (nodeId, portId);
}

Map<String, Object?> _mapRoutePayload(
  Map<String, Object?> payload,
  Map<String, String>? mapping,
) {
  if (mapping == null) return Map<String, Object?>.from(payload);
  final out = <String, Object?>{};
  for (final entry in mapping.entries) {
    if (payload.containsKey(entry.value)) {
      out[entry.key] = payload[entry.value];
    }
  }
  return out;
}

/// Factory creating an [IActivatable] handle for one strict-modal stack frame.
typedef KernelActivatableFactory = IActivatable Function(String nodeId, int depth);

/// Strict-modal single-stack route engine optionally synced with an injected [IActivationStack].
class KernelModalRouteStack extends ChangeNotifier implements KernelNavigationDelegate {
  KernelModalRouteStack({
    required this.main,
    required this.nodes,
    required this.edges,
    this.onProcessExit,
    IActivationStack? activationStack,
    KernelActivatableFactory? activatableFactory,
  })  : _activationStack = activationStack,
        _activatableFactory = activatableFactory,
        _edgeByFrom = <String, KernelRouteEdge>{
          for (final edge in edges) edge.from: edge,
        } {
    reset();
  }

  final String main;
  final Map<String, KernelRouteNodeDef> nodes;
  final List<KernelRouteEdge> edges;
  final VoidCallback? onProcessExit;
  final IActivationStack? _activationStack;
  final KernelActivatableFactory? _activatableFactory;
  final Map<String, KernelRouteEdge> _edgeByFrom;

  final List<KernelRouteStackFrame> _stack = <KernelRouteStackFrame>[];
  bool _exited = false;

  IActivationStack? get activationStack => _activationStack;
  bool get exited => _exited;
  KernelRouteStackFrame? get activeFrame => _stack.isEmpty ? null : _stack.last;

  void _pushActivation(String nodeId, int depth) {
    final stack = _activationStack;
    final factory = _activatableFactory;
    if (stack == null || factory == null) return;
    stack.push(factory(nodeId, depth));
  }

  void _popActivation() {
    _activationStack?.pop();
  }

  void _clearActivations() {
    final stack = _activationStack;
    if (stack == null) return;
    while (stack.activeNode != null) {
      stack.pop();
    }
  }

  @override
  KernelNavigationState getState() {
    final top = activeFrame;
    return KernelNavigationState(
      main: main,
      exited: _exited,
      activeDepth: _stack.length,
      activeNode: top?.nodeId,
      activeFile: top?.file,
      activeEntry: top?.entry,
      stack: _stack
          .map(
            (f) => KernelRouteStackFrame(
              nodeId: f.nodeId,
              file: f.file,
              entry: f.entry,
              depth: f.depth,
              params: f.params,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  KernelNavigationState reset() {
    final parsed = _parsePortRef(main);
    if (parsed == null || !nodes.containsKey(parsed.$1)) {
      throw ArgumentError('Invalid routes.kui main entry: "$main".');
    }
    _clearActivations();
    _stack
      ..clear()
      ..add(
        KernelRouteStackFrame(
          nodeId: parsed.$1,
          file: nodes[parsed.$1]!.file,
          entry: parsed.$2,
          depth: 1,
        ),
      );
    _pushActivation(parsed.$1, 1);
    _exited = false;
    notifyListeners();
    return getState();
  }

  @override
  KernelNavigationTransitionResult triggerExit(
    String exitId, [
    Map<String, Object?> payload = const <String, Object?>{},
  ]) {
    if (_exited || _stack.isEmpty) {
      throw StateError('Cannot trigger exit "$exitId": process has already exited.');
    }
    final active = _stack.last;
    final fromRef = '${active.nodeId}.$exitId';
    final edge = _edgeByFrom[fromRef];
    if (edge == null) {
      throw ArgumentError('No route edge matches exit "$fromRef".');
    }

    if (edge.op == 'push') {
      final target = edge.to == null ? null : _parsePortRef(edge.to!);
      if (target == null || !nodes.containsKey(target.$1)) {
        throw ArgumentError('Invalid push target "${edge.to}" on edge "$fromRef".');
      }
      final nextDepth = _stack.length + 1;
      _stack.add(
        KernelRouteStackFrame(
          nodeId: target.$1,
          file: nodes[target.$1]!.file,
          entry: target.$2,
          depth: nextDepth,
          params: _mapRoutePayload(payload, edge.map),
        ),
      );
      _pushActivation(target.$1, nextDepth);
      notifyListeners();
      return KernelNavigationTransitionResult(
        op: 'push',
        exited: false,
        exitId: exitId,
        state: getState(),
      );
    }

    if (_stack.length <= 1) {
      _stack.clear();
      _clearActivations();
      _exited = true;
      notifyListeners();
      onProcessExit?.call();
      return KernelNavigationTransitionResult(
        op: 'pop',
        exited: true,
        exitId: exitId,
        state: getState(),
      );
    }

    _stack.removeLast();
    _popActivation();
    if (edge.returnTo != null) {
      final ret = _parsePortRef(edge.returnTo!);
      final revealed = _stack.last;
      if (ret != null && revealed.nodeId == ret.$1) {
        revealed.entry = ret.$2;
        revealed.params.addAll(_mapRoutePayload(payload, edge.map));
      }
    }
    notifyListeners();
    return KernelNavigationTransitionResult(
      op: 'pop',
      exited: false,
      exitId: exitId,
      state: getState(),
    );
  }

  @override
  KernelNavigationTransitionResult pop([
    Map<String, Object?> payload = const <String, Object?>{},
  ]) {
    if (_exited || _stack.isEmpty) {
      throw StateError('Cannot pop route stack: process has already exited.');
    }
    if (_stack.length <= 1) {
      _stack.clear();
      _clearActivations();
      _exited = true;
      notifyListeners();
      onProcessExit?.call();
      return KernelNavigationTransitionResult(
        op: 'pop',
        exited: true,
        state: getState(),
      );
    }
    _stack.removeLast();
    _popActivation();
    if (payload.isNotEmpty) {
      _stack.last.params.addAll(payload);
    }
    notifyListeners();
    return KernelNavigationTransitionResult(
      op: 'pop',
      exited: false,
      state: getState(),
    );
  }
}
