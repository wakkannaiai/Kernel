import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'kernel_activation.dart';
import 'kernel_behaviors.dart';
import 'kernel_binding.dart';
import 'kernel_box.dart';
import 'kernel_group.dart';
import 'kernel_handler.dart';
import 'kernel_mask.dart';
import 'kernel_material.dart';
import 'kernel_messaging.dart';
import 'kernel_metadata.dart';
import 'kernel_modal_routes.dart';
import 'kernel_runtime_types.dart';
import 'kernel_state.dart';
import 'kernel_style.dart';
import 'kernel_toggle_group.dart';

/// Headless action callback attached to a `KernelNode`.
typedef KernelNodeActionHandler = FutureOr<bool> Function(
  KernelNodeActionKind action,
  Object? value,
);

/// Optional live state reader invoked on demand during `Tree.inspect`.
typedef KernelNodeStateReader = KernelNodeStateSnapshot Function();

/// Live registration record stored for a mounted `KernelNode`.
class KernelNodeRegistration {
  KernelNodeRegistration({
    required this.nodeId,
    required this.instanceId,
    required this.component,
    required this.role,
    required this.key,
    required this.mountOrder,
    required this.depth,
    this.parentInstanceId,
    this.label,
    this.prompt,
    this.sourceRef,
    this.layout,
    this.bindKey,
    this.stateReader,
    this.actionHandler,
    this.behaviors = const <IOperatable>[],
    this.box,
    this.mask,
    this.group,
    this.layoutGroup,
    this.toggleGroup,
    this.stateMachine,
    this.material,
    this.style,
    this.dataSource,
    this.bindings = const <IDataBindable>[],
    this.commandBus,
    this.messageBus,
    this.activatable,
    this.handlers = const <IHandler>[],
    this.metadata,
  });

  String nodeId;
  final String instanceId;
  String component;
  KernelNodeRole role;
  final GlobalKey key;
  final int mountOrder;
  int depth;
  String? parentInstanceId;
  String? label;
  String? prompt;
  String? sourceRef;
  String? layout;
  String? bindKey;
  KernelNodeStateReader? stateReader;
  KernelNodeActionHandler? actionHandler;
  List<IOperatable> behaviors;
  IBox? box;
  IMask? mask;
  IGroup? group;
  ILayoutGroup? layoutGroup;
  IToggleGroup? toggleGroup;
  IStatable? stateMachine;
  IMaterial? material;
  IStylable? style;
  IDataSource? dataSource;
  List<IDataBindable> bindings;
  ICommandable? commandBus;
  IMessageBus? messageBus;
  IActivatable? activatable;
  List<IHandler> handlers;
  IRuntimeMetadata? metadata;
}

/// Push event listener signature for `KernelRuntimeController`.
typedef KernelRuntimeEventListener = void Function(Map<String, Object?> eventEnvelope);

/// Central registry and 4-domain RPC dispatcher hosted by `KernelAppShell`.
class KernelRuntimeController extends ChangeNotifier {
  KernelRuntimeController({
    this.sessionId = 'default',
    bool enabled = false,
    this.platform = kIsWeb ? 'flutter-web' : 'flutter-desktop',
    this.appTitle,
    this.route,
    this.artStyle,
    this.colorStyle,
    this.themePolarity = 'light',
    this.allowOperate = true,
    this.allowOverlay = true,
    this.sourceFile,
    this.navigationDelegate,
    Map<String, Object?>? initialState,
  })  : _enabled = enabled,
        stateStore = Map<String, Object?>.from(initialState ?? const <String, Object?>{});

  String sessionId;
  String platform;
  String? appTitle;
  String? route;
  String? artStyle;
  String? colorStyle;
  String themePolarity;
  bool allowOperate;
  bool allowOverlay;
  String? sourceFile;
  KernelNavigationDelegate? navigationDelegate;
  final Map<String, Object?> stateStore;

  bool _enabled;
  KernelRuntimeMode _mode = KernelRuntimeMode.operate;
  String? _hoveredInstanceId;
  String? _selectedInstanceId;
  int _mountSeq = 0;
  int _treeRevision = 1;
  bool _disposed = false;
  bool _pendingOverlayRefresh = false;
  final Map<String, KernelNodeRegistration> _nodes = <String, KernelNodeRegistration>{};
  final Set<KernelRuntimeEventListener> _eventListeners = <KernelRuntimeEventListener>{};
  GlobalKey? shellKey;

  bool get enabled => _enabled;
  KernelRuntimeMode get mode => _mode;
  int get treeRevision => _treeRevision;
  String? get hoveredInstanceId => _hoveredInstanceId;
  String? get selectedInstanceId => _selectedInstanceId;
  String? get highlightedInstanceId => _hoveredInstanceId ?? _selectedInstanceId;

  /// Triggers listeners after an attached behavior mutates from native widget input.
  void notifyBehaviorStateChanged() => notifyListeners();

  /// Registers a push event listener (`Overlay.nodeSelected`, `Overlay.nodeHovered`, `Tree.invalidated`).
  VoidCallback addEventListener(KernelRuntimeEventListener listener) {
    _eventListeners.add(listener);
    return () => _eventListeners.remove(listener);
  }

  void _emitEvent(String eventName, Map<String, Object?> params) {
    final envelope = <String, Object?>{
      'event': eventName,
      'sessionId': sessionId,
      'params': params,
    };
    for (final listener in List<KernelRuntimeEventListener>.of(_eventListeners)) {
      listener(envelope);
    }
  }

  /// Enables or disables the runtime overlay and hooks.
  void setEnabled(bool next) {
    if (_enabled == next) return;
    _enabled = next;
    if (!next) {
      _mode = KernelRuntimeMode.operate;
      _hoveredInstanceId = null;
      _selectedInstanceId = null;
    }
    notifyListeners();
  }

  void _scheduleOverlayRefresh() {
    if (_disposed || _pendingOverlayRefresh) return;
    _pendingOverlayRefresh = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingOverlayRefresh = false;
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _pendingOverlayRefresh = false;
    super.dispose();
  }

  /// Switches between `operate` (pass-through) and `comment` (pick & highlight).
  void setMode(KernelRuntimeMode next) {
    if (!_enabled) return;
    if (_mode == next) return;
    _mode = next;
    if (next == KernelRuntimeMode.operate) {
      _hoveredInstanceId = null;
      _selectedInstanceId = null;
    }
    notifyListeners();
  }

  /// Programmatically highlights a specific mounted node instance.
  bool highlight(String? instanceId) {
    if (instanceId != null && !_nodes.containsKey(instanceId)) return false;
    _selectedInstanceId = instanceId;
    _hoveredInstanceId = null;
    notifyListeners();
    return true;
  }

  /// Updates the hovered instance during pointer movement in comment mode.
  void setHovered(String? instanceId) {
    if (_hoveredInstanceId == instanceId) return;
    _hoveredInstanceId = instanceId;
    final node = instanceId != null ? _nodes[instanceId] : null;
    _emitEvent('Overlay.nodeHovered', <String, Object?>{
      'sessionId': sessionId,
      'node': node == null ? null : _buildSelectedEvent(node).toJson(),
    });
    notifyListeners();
  }

  /// Selects a node instance and emits a thin Tier-0 `Overlay.nodeSelected` event.
  KernelNodeSelectedEvent? selectInstance(String instanceId) {
    final node = _nodes[instanceId];
    if (node == null) return null;
    _selectedInstanceId = instanceId;
    final event = _buildSelectedEvent(node);
    _emitEvent('Overlay.nodeSelected', event.toJson());
    notifyListeners();
    return event;
  }

  /// Registers a mounted `KernelNode` and allocates a deterministic `<nodeId>#<ordinal>` instance ID.
  KernelNodeRegistration registerNode({
    required String nodeId,
    required String component,
    required KernelNodeRole role,
    required GlobalKey key,
    required int depth,
    String? parentInstanceId,
    String? label,
    String? prompt,
    String? sourceRef,
    String? layout,
    String? bindKey,
    KernelNodeStateReader? stateReader,
    KernelNodeActionHandler? actionHandler,
    List<IOperatable> behaviors = const <IOperatable>[],
    IBox? box,
    IMask? mask,
    IGroup? group,
    ILayoutGroup? layoutGroup,
    IToggleGroup? toggleGroup,
    IStatable? stateMachine,
    IMaterial? material,
    IStylable? style,
    IDataSource? dataSource,
    List<IDataBindable> bindings = const <IDataBindable>[],
    ICommandable? commandBus,
    IMessageBus? messageBus,
    IActivatable? activatable,
    List<IHandler> handlers = const <IHandler>[],
    IRuntimeMetadata? metadata,
  }) {
    final instanceId = _allocateInstanceId(nodeId);
    _mountSeq += 1;
    final reg = KernelNodeRegistration(
      nodeId: nodeId,
      instanceId: instanceId,
      component: component,
      role: role,
      key: key,
      mountOrder: _mountSeq,
      depth: depth,
      parentInstanceId: parentInstanceId,
      label: label,
      prompt: prompt,
      sourceRef: sourceRef,
      layout: layout,
      bindKey: bindKey,
      stateReader: stateReader,
      actionHandler: actionHandler,
      behaviors: behaviors,
      box: box,
      mask: mask,
      group: group,
      layoutGroup: layoutGroup,
      toggleGroup: toggleGroup,
      stateMachine: stateMachine,
      material: material,
      style: style,
      dataSource: dataSource,
      bindings: bindings,
      commandBus: commandBus,
      messageBus: messageBus,
      activatable: activatable,
      handlers: handlers,
      metadata: metadata,
    );
    _nodes[instanceId] = reg;
    _treeRevision += 1;
    _emitEvent('Tree.invalidated', <String, Object?>{
      'sessionId': sessionId,
      'reason': 'mount',
      'treeRevision': _treeRevision,
    });
    return reg;
  }

  String _allocateInstanceId(String nodeId) {
    var index = 0;
    while (_nodes.containsKey('$nodeId#$index')) {
      index += 1;
    }
    return '$nodeId#$index';
  }

  /// Removes a node registration when unmounted.
  void unregisterNode(String instanceId) {
    if (_nodes.remove(instanceId) == null) return;
    var clearedHighlight = false;
    if (_hoveredInstanceId == instanceId) {
      _hoveredInstanceId = null;
      clearedHighlight = true;
    }
    if (_selectedInstanceId == instanceId) {
      _selectedInstanceId = null;
      clearedHighlight = true;
    }
    _treeRevision += 1;
    _emitEvent('Tree.invalidated', <String, Object?>{
      'sessionId': sessionId,
      'reason': 'unmount',
      'treeRevision': _treeRevision,
    });
    if (clearedHighlight) {
      _scheduleOverlayRefresh();
    }
  }

  RenderBox? _shellRenderBox() {
    final obj = shellKey?.currentContext?.findRenderObject();
    if (obj is RenderBox && obj.attached && obj.hasSize) return obj;
    return null;
  }

  /// Measures a node's bounds relative to `KernelAppShell`'s own origin.
  Rect? measureRect(String instanceId) {
    final reg = _nodes[instanceId];
    if (reg == null) return null;
    final obj = reg.key.currentContext?.findRenderObject();
    if (obj is! RenderBox || !obj.attached || !obj.hasSize) return null;
    final shellBox = _shellRenderBox();
    final topLeft = obj.localToGlobal(Offset.zero, ancestor: shellBox);
    return topLeft & obj.size;
  }

  /// Performs exact `RenderBox` hit-testing in shell-local coordinates.
  /// Selects the deepest visible node (ties broken by smallest area, then latest mount order).
  KernelNodeRegistration? hitTest(Offset localPosition) {
    KernelNodeRegistration? best;
    double bestArea = double.infinity;

    for (final reg in _nodes.values) {
      final rect = measureRect(reg.instanceId);
      if (rect == null || rect.width <= 0 || rect.height <= 0) continue;
      final snap = reg.stateReader?.call();
      if (snap?.visible == false ||
          reg.box?.visible == false ||
          reg.group?.visible == false ||
          reg.layoutGroup?.visible == false ||
          reg.toggleGroup?.visible == false) {
        continue;
      }
      if (!rect.contains(localPosition)) continue;

      final area = rect.width * rect.height;
      final isBetter = best == null ||
          reg.depth > best.depth ||
          (reg.depth == best.depth && area < bestArea) ||
          (reg.depth == best.depth && area == bestArea && reg.mountOrder > best.mountOrder);
      if (isBetter) {
        best = reg;
        bestArea = area;
      }
    }
    return best;
  }

  List<String> _collectCapabilities(KernelNodeRegistration reg) {
    final caps = <String>[];
    if (reg.behaviors.isNotEmpty) caps.add('behaviors');
    if (reg.box != null) caps.add('box');
    if (reg.mask != null) caps.add('mask');
    if (reg.group != null) caps.add('group');
    if (reg.layoutGroup != null) caps.add('layout_group');
    if (reg.toggleGroup != null) caps.add('toggle_group');
    if (reg.stateMachine != null) caps.add('state');
    if (reg.material != null) caps.add('material');
    if (reg.style != null) caps.add('style');
    if (reg.dataSource != null) caps.add('dataSource');
    if (reg.bindings.isNotEmpty) caps.add('binding');
    if (reg.commandBus != null) caps.add('command');
    if (reg.messageBus != null) caps.add('message');
    if (reg.activatable != null) caps.add('activation');
    if (reg.handlers.isNotEmpty) caps.add('handler');
    if (reg.metadata != null) caps.add('metadata');
    return caps;
  }

  KernelNodeSelectedEvent _buildSelectedEvent(KernelNodeRegistration node) =>
      KernelNodeSelectedEvent(
        sessionId: sessionId,
        instanceId: node.instanceId,
        nodeId: node.nodeId,
        component: node.component,
        label: node.metadata?.label ?? node.label,
        prompt: node.metadata?.prompt ?? node.prompt,
        sourceRef: node.metadata?.sourceRef ?? node.sourceRef,
        parentPath: _buildAncestorPath(node),
      );

  List<KernelNodeAncestorRef> _buildAncestorPath(KernelNodeRegistration node) {
    final path = <KernelNodeAncestorRef>[];
    final visited = <String>{node.instanceId};
    var parentId = node.parentInstanceId;
    while (parentId != null && !visited.contains(parentId)) {
      visited.add(parentId);
      final parent = _nodes[parentId];
      if (parent == null) break;
      path.insert(
        0,
        KernelNodeAncestorRef(
          instanceId: parent.instanceId,
          nodeId: parent.nodeId,
          component: parent.component,
          label: parent.metadata?.label ?? parent.label,
          prompt: parent.metadata?.prompt ?? parent.prompt,
        ),
      );
      parentId = parent.parentInstanceId;
    }
    return path;
  }

  List<KernelNodeRegistration> _childrenOf(String? parentInstanceId) {
    final kids = _nodes.values
        .where((n) => n.parentInstanceId == parentInstanceId)
        .toList(growable: false);
    kids.sort((a, b) => a.mountOrder.compareTo(b.mountOrder));
    return kids;
  }

  KernelAppContext buildContext() {
    final shellBox = _shellRenderBox();
    final width = shellBox?.size.width ?? 0;
    final height = shellBox?.size.height ?? 0;
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    final dpr = view?.devicePixelRatio ?? 1.0;
    final nav = navigationDelegate?.getState();
    final activeRoute = nav != null && nav.activeNode != null
        ? '${nav.activeNode}.${nav.activeEntry ?? 'default'}'
        : route;
    return KernelAppContext(
      platform: platform,
      route: activeRoute,
      sourceFile: nav?.activeFile ?? sourceFile,
      stackDepth: nav?.activeDepth,
      title: appTitle,
      windowSizeClass: classifyKernelWindowSizeClass(width),
      viewportWidth: width,
      viewportHeight: height,
      devicePixelRatio: dpr,
      themePolarity: themePolarity,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Builds a lazy, depth-bounded Tier-1 semantic snapshot.
  KernelTreeSnapshot buildTreeSnapshot({int depth = 3, String? rootInstanceId}) {
    final ctx = buildContext();
    KernelTreeSnapshotNode? rootNode;
    if (rootInstanceId != null) {
      final root = _nodes[rootInstanceId];
      rootNode = root == null ? null : _buildSnapshotNode(root, depth);
    } else {
      final roots = _childrenOf(null);
      if (roots.length == 1) {
        rootNode = _buildSnapshotNode(roots.first, depth);
      } else if (roots.length > 1) {
        final effectiveDepth = depth < 0 ? 0 : depth;
        rootNode = KernelTreeSnapshotNode(
          instanceId: 'kernel_app_shell#root',
          nodeId: 'kernel_app_shell',
          role: KernelNodeRole.region,
          component: 'KernelAppShell',
          label: appTitle,
          childCount: effectiveDepth == 0 ? roots.length : null,
          children: effectiveDepth > 0
              ? roots
                  .map(
                    (KernelNodeRegistration child) =>
                        _buildSnapshotNode(child, effectiveDepth - 1),
                  )
                  .toList(growable: false)
              : null,
        );
      }
    }
    return KernelTreeSnapshot(
      sessionId: sessionId,
      mode: _mode,
      treeRevision: _treeRevision,
      selectedInstanceId: _selectedInstanceId,
      context: ctx,
      root: rootNode,
    );
  }

  KernelOperationStateSnapshot? _aggregateBehaviors(KernelNodeRegistration reg) {
    if (reg.behaviors.isEmpty) return null;
    var merged = const KernelOperationStateSnapshot();
    for (final b in reg.behaviors) {
      merged = merged.merge(b.readOperationState());
    }
    return merged;
  }

  List<KernelNodeActionKind> _resolveSupportedActions(KernelNodeRegistration reg) {
    if (reg.behaviors.isEmpty) return inferKernelSupportedActions(reg.component);
    final ops = <KernelUiOperationKind>[
      for (final b in reg.behaviors) ...b.supportedOperations,
    ];
    final mapped = mapOperationsToKernelRuntimeActions(ops);
    return mapped.isNotEmpty ? mapped : inferKernelSupportedActions(reg.component);
  }

  KernelTreeSnapshotNode _buildSnapshotNode(KernelNodeRegistration reg, int depthLeft) {
    final kids = _childrenOf(reg.instanceId);
    final snap = reg.stateReader?.call();
    final beh = _aggregateBehaviors(reg);
    final actions = _resolveSupportedActions(reg);
    final flags = <String>[];
    if (snap?.visible == false ||
        reg.box?.visible == false ||
        reg.group?.visible == false ||
        reg.layoutGroup?.visible == false ||
        reg.toggleGroup?.visible == false) {
      flags.add('hidden');
    }
    if ((snap?.enabled ?? beh?.enabled) == false ||
        reg.group?.enabled == false ||
        reg.layoutGroup?.enabled == false ||
        reg.toggleGroup?.enabled == false) {
      flags.add('disabled');
    }
    if ((snap?.checked ?? beh?.checked) == true) flags.add('checked');
    if ((snap?.selected ?? beh?.selected) == true) flags.add('selected');
    if ((snap?.expanded ?? beh?.expanded) == true) flags.add('expanded');
    final sm = reg.stateMachine;
    if (sm != null) {
      if ((sm.isIn('disabled') || sm.hasTag('disabled')) && !flags.contains('disabled')) {
        flags.add('disabled');
      }
      if (sm.isIn('loading') || sm.hasTag('busy')) {
        flags.add('busy');
      }
    }
    if ((snap?.overflowXPx ?? 0) > 0.5 || (snap?.overflowYPx ?? 0) > 0.5) {
      flags.add('overflow');
    }

    return KernelTreeSnapshotNode(
      instanceId: reg.instanceId,
      nodeId: reg.nodeId,
      role: reg.role,
      component: reg.component,
      label: reg.metadata?.label ?? reg.label,
      prompt: reg.metadata?.prompt ?? reg.prompt,
      value: snap?.value ?? beh?.value,
      actions: actions,
      flags: flags.isEmpty ? null : flags,
      childCount: depthLeft <= 0 && kids.isNotEmpty ? kids.length : null,
      children: depthLeft > 0 && kids.isNotEmpty
          ? kids.map((c) => _buildSnapshotNode(c, depthLeft - 1)).toList(growable: false)
          : null,
    );
  }

  /// Builds the complete atomic Tier-2 6-facet inspection payload for one instance.
  KernelNodeInspection? inspectNode(String instanceId, {bool includeForensic = false}) {
    final reg = _nodes[instanceId];
    if (reg == null) return null;
    final ctx = buildContext();
    final obj = reg.key.currentContext?.findRenderObject();
    final box = (obj is RenderBox && obj.attached && obj.hasSize) ? obj : null;
    final shellBox = _shellRenderBox();
    final rect = box != null
        ? (box.localToGlobal(Offset.zero, ancestor: shellBox) & box.size)
        : Rect.zero;
    final constraints = box != null
        ? KernelBoxConstraints(
            minWidth: box.constraints.minWidth,
            maxWidth: box.constraints.maxWidth.isFinite ? box.constraints.maxWidth : null,
            minHeight: box.constraints.minHeight,
            maxHeight: box.constraints.maxHeight.isFinite ? box.constraints.maxHeight : null,
          )
        : null;

    final snap = reg.stateReader?.call();
    final beh = _aggregateBehaviors(reg);
    final actions = _resolveSupportedActions(reg);
    final interactive = actions.any((a) => a != KernelNodeActionKind.scrollIntoView) ||
        reg.actionHandler != null ||
        reg.behaviors.isNotEmpty;
    final activeGroup = reg.group ?? reg.layoutGroup ?? reg.toggleGroup;
    final visible = (snap?.visible ?? reg.box?.visible ?? true) &&
        (reg.group?.visible ?? true) &&
        (reg.layoutGroup?.visible ?? true) &&
        (reg.toggleGroup?.visible ?? true) &&
        rect.width > 0 &&
        rect.height > 0;
    final vp = Rect.fromLTWH(0, 0, ctx.viewportWidth, ctx.viewportHeight);
    final inViewport = _classifyInViewport(rect, vp);
    final occludedBy = visible && inViewport != 'outside' ? _findOccluder(reg, rect) : null;
    final anomalies = _computeAnomalies(
      rect: rect,
      interactive: interactive,
      visible: visible,
      constraints: constraints,
      snap: snap,
      occludedBy: occludedBy,
    );

    final siblings = _childrenOf(reg.parentInstanceId);
    final indexInParent = siblings.indexWhere((s) => s.instanceId == reg.instanceId);
    final maxSX = snap?.maxScrollX ?? beh?.maxScrollX;
    final maxSY = snap?.maxScrollY ?? beh?.maxScrollY;
    final scroll = (maxSX != null || maxSY != null)
        ? KernelScrollMetrics(
            scrollX: snap?.scrollX ?? beh?.scrollX ?? 0,
            scrollY: snap?.scrollY ?? beh?.scrollY ?? 0,
            maxScrollX: maxSX ?? 0,
            maxScrollY: maxSY ?? 0,
          )
        : null;
    final effEnabled = snap?.enabled ?? beh?.enabled;
    final effFocused = snap?.focused ?? beh?.focused;
    final effChecked = snap?.checked ?? beh?.checked;
    final effSelected = snap?.selected ?? beh?.selected;
    final effExpanded = snap?.expanded ?? beh?.expanded;
    final sm = reg.stateMachine;
    final effBusy = snap?.busy ??
        (sm != null && (sm.isIn('loading') || sm.hasTag('busy')) ? true : null);
    final effValue = snap?.value ?? beh?.value;
    final meta = reg.metadata;
    final effLabel = meta?.label ?? reg.label;
    final effPrompt = meta?.prompt ?? reg.prompt;
    final effSourceRef = meta?.sourceRef ?? reg.sourceRef;
    final effBindKey = meta?.bindKey ?? reg.bindKey;
    final caps = _collectCapabilities(reg);
    final metaSnap = meta?.readMetadata();

    return KernelNodeInspection(
      identity: <String, Object?>{
        'instanceId': reg.instanceId,
        'nodeId': reg.nodeId,
        'component': reg.component,
        'role': reg.role.wireValue,
        'label': ?effLabel,
        'prompt': ?effPrompt,
        'sourceRef': ?effSourceRef,
        if (caps.isNotEmpty) 'attachedCapabilities': caps,
        if (metaSnap != null && metaSnap.tags.isNotEmpty) 'tags': metaSnap.tags,
        if (metaSnap != null && metaSnap.annotations.isNotEmpty)
          'annotations': metaSnap.annotations,
        if (metaSnap != null && metaSnap.comments.isNotEmpty)
          'comments': metaSnap.comments.map((c) => c.toJson()).toList(growable: false),
        if (metaSnap != null) 'metadata': metaSnap.toJson(),
        'ancestorPath': _buildAncestorPath(reg).map((a) => a.toJson()).toList(growable: false),
        'indexInParent': indexInParent < 0 ? 0 : indexInParent,
        'siblingCount': siblings.isEmpty ? 1 : siblings.length,
      },
      semantics: <String, Object?>{
        'visible': visible,
        'interactive': interactive,
        'enabled': ?effEnabled,
        'focused': ?effFocused,
        'checked': ?effChecked,
        'selected': ?effSelected,
        'expanded': ?effExpanded,
        'busy': ?effBusy,
        if (sm != null) 'stateMachine': sm.readMachineState().toJson(),
        'value': ?effValue,
        if (snap?.textPreview != null) 'textPreview': snap!.textPreview,
        if (reg.behaviors.isNotEmpty)
          'behaviors': reg.behaviors.map((b) => b.behaviorKind.wireValue).toList(growable: false),
        if (reg.bindings.isNotEmpty)
          'bindings': reg.bindings.map((b) => b.readBindingState().toJson()).toList(growable: false),
        if (reg.commandBus != null) 'commands': reg.commandBus!.readCommandState().toJson(),
        if (reg.activatable != null) 'activation': reg.activatable!.readActivationState().toJson(),
        if (reg.handlers.isNotEmpty)
          'handlers': reg.handlers.map((h) => h.readHandlerState().toJson()).toList(growable: false),
        if (activeGroup != null) 'group': activeGroup.readGroupState().toJson(),
        if (reg.toggleGroup != null)
          'toggleGroup': reg.toggleGroup!.readToggleGroupState().toJson(),
        if (effBindKey != null)
          'boundState': <String, Object?>{
            'key': effBindKey,
            'value': stateStore[effBindKey],
          },
        'supportedActions': actions.map((a) => a.wireValue).toList(growable: false),
      },
      geometry: <String, Object?>{
        'rect': KernelRect(
          x: rect.left,
          y: rect.top,
          width: rect.width,
          height: rect.height,
        ).toJson(),
        'inViewport': inViewport,
        if (constraints != null) 'constraints': constraints.toJson(),
        if (scroll != null) 'scroll': scroll.toJson(),
      },
      anomalies: anomalies,
      visual: <String, Object?>{
        'layout': ?(reg.layout ?? reg.layoutGroup?.layout.wireValue ?? reg.box?.layout.wireValue),
        if (reg.box != null) 'box': reg.box!.readBoxState().toJson(),
        if (reg.mask != null) 'mask': reg.mask!.readMaskState().toJson(),
        if (reg.layoutGroup != null)
          'layoutGroup': reg.layoutGroup!.readLayoutGroupState().toJson(),
        if (reg.material != null) 'material': reg.material!.readMaterialState().toJson(),
        if (reg.style != null) 'style': reg.style!.readStyleState(reg.stateMachine).toJson(),
        if (artStyle != null) 'artStyle': artStyle,
        if (colorStyle != null) 'colorStyle': colorStyle,
        'polarity': themePolarity,
        if (includeForensic && snap?.forensicStyles != null)
          'forensicStyles': snap!.forensicStyles,
      },
      context: ctx,
    );
  }

  String _classifyInViewport(Rect rect, Rect viewport) {
    if (rect.width <= 0 || rect.height <= 0 || viewport.isEmpty) return 'outside';
    if (rect.left >= viewport.left &&
        rect.top >= viewport.top &&
        rect.right <= viewport.right &&
        rect.bottom <= viewport.bottom) {
      return 'full';
    }
    if (rect.overlaps(viewport)) return 'partial';
    return 'outside';
  }

  bool _isDescendantOf(KernelNodeRegistration candidate, String ancestorId) {
    var parentId = candidate.parentInstanceId;
    final seen = <String>{candidate.instanceId};
    while (parentId != null && seen.add(parentId)) {
      if (parentId == ancestorId) return true;
      parentId = _nodes[parentId]?.parentInstanceId;
    }
    return false;
  }

  String? _findOccluder(KernelNodeRegistration target, Rect targetRect) {
    final center = targetRect.center;
    KernelNodeRegistration? occluder;
    for (final other in _nodes.values) {
      if (other.instanceId == target.instanceId) continue;
      if (_isDescendantOf(other, target.instanceId)) continue;
      if (_isDescendantOf(target, other.instanceId)) continue;
      final otherRect = measureRect(other.instanceId);
      if (otherRect == null || !otherRect.contains(center)) continue;
      final otherSnap = other.stateReader?.call();
      if (otherSnap?.visible == false) continue;
      final paintsAbove = other.mountOrder > target.mountOrder && other.depth <= target.depth;
      if (!paintsAbove) continue;
      if (occluder == null || other.mountOrder > occluder.mountOrder) {
        occluder = other;
      }
    }
    return occluder?.instanceId;
  }

  List<KernelLayoutAnomaly> _computeAnomalies({
    required Rect rect,
    required bool interactive,
    required bool visible,
    required KernelBoxConstraints? constraints,
    required KernelNodeStateSnapshot? snap,
    required String? occludedBy,
  }) {
    final anomalies = <KernelLayoutAnomaly>[];
    if (rect.width <= 0 || rect.height <= 0) {
      anomalies.add(
        KernelLayoutAnomaly(
          code: KernelLayoutAnomalyCode.zeroSize,
          severity: 'error',
          message:
              'Rendered box has zero dimension (${roundKernelMetric(rect.width)}x${roundKernelMetric(rect.height)}).',
        ),
      );
    } else if (interactive && visible && (rect.width < 32 || rect.height < 32)) {
      anomalies.add(
        KernelLayoutAnomaly(
          code: KernelLayoutAnomalyCode.tinyHitTarget,
          severity: 'warning',
          message:
              'Interactive target is smaller than 32x32 (${roundKernelMetric(rect.width)}x${roundKernelMetric(rect.height)}).',
        ),
      );
    }

    if ((snap?.overflowXPx ?? 0) > 0.5) {
      anomalies.add(
        KernelLayoutAnomaly(
          code: KernelLayoutAnomalyCode.overflowX,
          severity: 'error',
          overflowPx: snap!.overflowXPx,
          message: 'Content overflows horizontally by ${roundKernelMetric(snap.overflowXPx!)}px.',
        ),
      );
    }
    if ((snap?.overflowYPx ?? 0) > 0.5) {
      anomalies.add(
        KernelLayoutAnomaly(
          code: KernelLayoutAnomalyCode.overflowY,
          severity: 'error',
          overflowPx: snap!.overflowYPx,
          message: 'Content overflows vertically by ${roundKernelMetric(snap.overflowYPx!)}px.',
        ),
      );
    }
    if (snap?.clipped == true) {
      anomalies.add(
        const KernelLayoutAnomaly(
          code: KernelLayoutAnomalyCode.clipped,
          severity: 'warning',
          message: 'Element bounds are clipped by an ancestor container.',
        ),
      );
    }
    if (occludedBy != null) {
      anomalies.add(
        KernelLayoutAnomaly(
          code: KernelLayoutAnomalyCode.occluded,
          severity: 'warning',
          occludedBy: occludedBy,
          message: 'Center point is occluded by "$occludedBy".',
        ),
      );
    }
    if (constraints != null && (constraints.maxWidth == null || constraints.maxHeight == null)) {
      anomalies.add(
        const KernelLayoutAnomaly(
          code: KernelLayoutAnomalyCode.unboundedConstraint,
          severity: 'warning',
          message: 'RenderBox received an unbounded max constraint along at least one axis.',
        ),
      );
    }
    return anomalies;
  }

  /// Executes a declarative headless action without screen coordinates.
  Future<bool> performAction(
    String instanceId,
    KernelNodeActionKind action, {
    Object? value,
  }) async {
    final reg = _nodes[instanceId];
    if (reg == null) return false;
    if (reg.behaviors.isNotEmpty) {
      final opKinds = mapRuntimeActionToOperationKinds(action);
      for (final opKind in opKinds) {
        for (final behavior in reg.behaviors) {
          if (behavior.supportedOperations.contains(opKind)) {
            final res = behavior.operate(KernelUiOperation(kind: opKind, value: value));
            if (res.ok) {
              notifyListeners();
              return true;
            }
          }
        }
      }
    }
    if (action == KernelNodeActionKind.scrollIntoView) {
      final ctx = reg.key.currentContext;
      if (ctx != null) {
        await Scrollable.ensureVisible(ctx);
      }
      return true;
    }
    final handler = reg.actionHandler;
    if (handler == null) return false;
    return await handler(action, value);
  }

  /// Dispatches one 4-domain JSON-RPC request envelope and returns a response map.
  Future<Map<String, Object?>> handleRpcRequest(Map<String, Object?> request) async {
    final id = request['id'] is String ? request['id']! as String : '0';
    final method = request['method'] is String ? request['method']! as String : '';
    final params = request['params'] is Map
        ? Map<String, Object?>.from(request['params']! as Map)
        : const <String, Object?>{};
    if (request['sessionId'] is String) {
      sessionId = request['sessionId']! as String;
    }

    Map<String, Object?> ok(Object? result) => <String, Object?>{
          'id': id,
          'sessionId': sessionId,
          'ok': true,
          'result': result,
        };

    Map<String, Object?> fail(String error) => <String, Object?>{
          'id': id,
          'sessionId': sessionId,
          'ok': false,
          'error': error,
        };

    try {
      switch (method) {
        case 'Protocol.handshake':
          final navState = navigationDelegate?.getState();
          final effectiveSource = navState?.activeFile ?? sourceFile;
          return ok(<String, Object?>{
            'protocol': 'kuip',
            'version': kKuipProtocolVersion,
            'platform': platform,
            if (appTitle != null) 'title': appTitle,
            'treeRevision': _treeRevision,
            'capabilities': <String, Object?>{
              'operate': allowOperate,
              'overlay': allowOverlay,
              'state': true,
              'metadata': true,
              'navigation': navigationDelegate != null,
            },
            'sourceFile': ?effectiveSource,
          });
        case 'Navigation.getState':
          final nav = navigationDelegate;
          if (nav == null) return fail('No navigation delegate attached to this runtime.');
          return ok(nav.getState().toJson());
        case 'Navigation.triggerExit':
          if (!allowOperate) return fail('KUIP operate capability is disabled on this runtime.');
          final nav = navigationDelegate;
          if (nav == null) return fail('No navigation delegate attached to this runtime.');
          final exitId = params['exitId'] as String?;
          if (exitId == null || exitId.isEmpty) return fail('Missing exitId.');
          final payload = params['payload'] is Map
              ? Map<String, Object?>.from(params['payload']! as Map)
              : const <String, Object?>{};
          final transition = nav.triggerExit(exitId, payload);
          _treeRevision += 1;
          _emitEvent(
            transition.exited ? 'Navigation.exited' : 'Navigation.changed',
            transition.state.toJson(),
          );
          notifyListeners();
          return ok(transition.toJson());
        case 'Navigation.pop':
          if (!allowOperate) return fail('KUIP operate capability is disabled on this runtime.');
          final nav = navigationDelegate;
          if (nav == null) return fail('No navigation delegate attached to this runtime.');
          final payload = params['payload'] is Map
              ? Map<String, Object?>.from(params['payload']! as Map)
              : const <String, Object?>{};
          final transition = nav.pop(payload);
          _treeRevision += 1;
          _emitEvent(
            transition.exited ? 'Navigation.exited' : 'Navigation.changed',
            transition.state.toJson(),
          );
          notifyListeners();
          return ok(transition.toJson());
        case 'Navigation.reset':
          if (!allowOperate) return fail('KUIP operate capability is disabled on this runtime.');
          final nav = navigationDelegate;
          if (nav == null) return fail('No navigation delegate attached to this runtime.');
          final resetState = nav.reset();
          _treeRevision += 1;
          _emitEvent('Navigation.changed', resetState.toJson());
          notifyListeners();
          return ok(resetState.toJson());
        case 'Overlay.enable':
          if (!allowOverlay) return fail('KUIP overlay capability is disabled on this runtime.');
          setEnabled(true);
          return ok(<String, Object?>{'enabled': true});
        case 'Overlay.disable':
          if (!allowOverlay) return fail('KUIP overlay capability is disabled on this runtime.');
          setEnabled(false);
          return ok(<String, Object?>{'enabled': false});
        case 'Overlay.setMode':
          if (!allowOverlay) return fail('KUIP overlay capability is disabled on this runtime.');
          if (!_enabled) return fail('Overlay is dormant; call Overlay.enable first.');
          final next = KernelRuntimeMode.fromWire(params['mode']);
          setMode(next);
          return ok(<String, Object?>{'mode': next.wireValue});
        case 'Overlay.highlight':
          if (!allowOverlay) return fail('KUIP overlay capability is disabled on this runtime.');
          final targetId = params['instanceId'] as String?;
          if (targetId == null || !highlight(targetId)) {
            return fail('Instance not found: $targetId');
          }
          return ok(<String, Object?>{'highlightedInstanceId': targetId});
        case 'Overlay.clear':
          if (!allowOverlay) return fail('KUIP overlay capability is disabled on this runtime.');
          highlight(null);
          return ok(<String, Object?>{'cleared': true});
        case 'Tree.snapshot':
          final depth = params['depth'] is num ? (params['depth']! as num).toInt() : 3;
          final rootId = params['rootInstanceId'] as String?;
          return ok(buildTreeSnapshot(depth: depth, rootInstanceId: rootId).toJson());
        case 'Tree.inspect':
          final targetId = params['instanceId'] as String?;
          if (targetId == null) return fail('Missing instanceId.');
          final includeForensic = params['includeForensic'] == true;
          final inspection = inspectNode(targetId, includeForensic: includeForensic);
          if (inspection == null) return fail('Instance not found: $targetId');
          return ok(inspection.toJson());
        case 'Action.perform':
          if (!allowOperate) return fail('KUIP operate capability is disabled on this runtime.');
          final targetId = params['instanceId'] as String?;
          final action = KernelNodeActionKind.fromWire(params['action']);
          if (targetId == null || action == null) {
            return fail('Invalid Action.perform parameters.');
          }
          final handled = await performAction(targetId, action, value: params['value']);
          if (handled) _treeRevision += 1;
          return ok(<String, Object?>{
            'ok': handled,
            'instanceId': targetId,
            'action': action.wireValue,
            'treeRevision': _treeRevision,
          });
        case 'State.get':
          final key = params['key'] as String?;
          if (key != null) {
            return ok(<String, Object?>{key: stateStore[key]});
          }
          return ok(Map<String, Object?>.from(stateStore));
        case 'State.set':
          if (!allowOperate) return fail('KUIP operate capability is disabled on this runtime.');
          final key = params['key'] as String?;
          if (key == null) return fail('Missing state key.');
          stateStore[key] = params['value'];
          _treeRevision += 1;
          notifyListeners();
          return ok(<String, Object?>{'key': key, 'value': params['value'], 'treeRevision': _treeRevision});
        case 'State.transition':
          if (!allowOperate) return fail('KUIP operate capability is disabled on this runtime.');
          final targetId = params['instanceId'] as String?;
          final event = params['event'] as String?;
          if (targetId == null || event == null) {
            return fail('Invalid State.transition parameters.');
          }
          final targetReg = _nodes[targetId];
          final machine = targetReg?.stateMachine;
          if (machine == null) {
            return fail('Node "$targetId" has no attached IStatable machine.');
          }
          final transition = machine.send(event, params['payload']);
          if (transition.changed) {
            _treeRevision += 1;
            notifyListeners();
          }
          return ok(transition.toJson());
        case 'Command.execute':
          if (!allowOperate) return fail('KUIP operate capability is disabled on this runtime.');
          final targetId = params['instanceId'] as String?;
          final command = params['command'] as String?;
          if (targetId == null || command == null) {
            return fail('Invalid Command.execute parameters.');
          }
          final targetReg = _nodes[targetId];
          if (targetReg == null) {
            return fail('Instance not found: $targetId');
          }
          final payload = params['payload'];
          if (targetReg.commandBus != null && targetReg.commandBus!.canExecute(command)) {
            final res = targetReg.commandBus!.execute(command, payload, targetId);
            _treeRevision += 1;
            notifyListeners();
            return ok(res.toJson());
          }
          for (final handler in targetReg.handlers) {
            if (handler.canHandleCommand(command)) {
              final res = handler.handleCommand(command, payload);
              _treeRevision += 1;
              notifyListeners();
              return ok(res.toJson());
            }
          }
          return fail('No command bus or handler handles "$command" on "$targetId".');
        case 'Metadata.update':
          final targetId = params['instanceId'] as String?;
          if (targetId == null) return fail('Missing instanceId.');
          final targetReg = _nodes[targetId];
          if (targetReg == null) return fail('Instance not found: $targetId');
          final meta = targetReg.metadata;
          if (params.containsKey('label')) {
            final label = params['label'] as String?;
            if (meta != null) {
              meta.setLabel(label);
            } else {
              targetReg.label = label;
            }
          }
          if (params.containsKey('prompt')) {
            final prompt = params['prompt'] as String?;
            if (meta != null) {
              meta.setPrompt(prompt);
            } else {
              targetReg.prompt = prompt;
            }
          }
          if (params.containsKey('sourceRef')) {
            final sourceRef = params['sourceRef'] as String?;
            if (meta != null) {
              meta.setSourceRef(sourceRef);
            } else {
              targetReg.sourceRef = sourceRef;
            }
          }
          if (meta != null) {
            if (params['addTag'] is String) meta.addTag(params['addTag']! as String);
            if (params['removeTag'] is String) meta.removeTag(params['removeTag']! as String);
            if (params['annotationKey'] is String) {
              meta.setAnnotation(params['annotationKey']! as String, params['annotationValue']);
            }
            if (params['comment'] is String) {
              meta.addComment(
                params['comment']! as String,
                author: params['author'] as String?,
              );
            }
            if (params['resolveCommentId'] is String) {
              meta.resolveComment(params['resolveCommentId']! as String);
            }
          }
          _treeRevision += 1;
          notifyListeners();
          return ok(meta != null
              ? meta.readMetadata().toJson()
              : <String, Object?>{
                  'nodeId': targetReg.nodeId,
                  'component': targetReg.component,
                  'role': targetReg.role.wireValue,
                  'label': ?targetReg.label,
                  'prompt': ?targetReg.prompt,
                  'sourceRef': ?targetReg.sourceRef,
                });
        default:
          return fail('Unknown method: $method');
      }
    } catch (err) {
      return fail(err.toString());
    }
  }
}
